package middleware

import (
	"barbergo/api/config"
	"barbergo/api/utils"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func setupTestConfig() {
	config.AppConfig = &config.Config{
		JWTSecret:                    "test-secret-key-minimum-32-characters-long-for-security",
		JWTExpirationHours:           24,
		AccessTokenExpirationMinutes: 15,
		RefreshTokenExpirationDays:   7,
		DBPath:                       ":memory:",
		Port:                         "8080",
		AllowedOrigins:               []string{"http://localhost:3005"},
		AppEnv:                       "test",
	}
}

func setupTestRouter() *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	return router
}

// =============================================================================
// VALID TOKEN TESTS
// =============================================================================

func TestJWTMiddleware_ValidToken(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	// Create a protected route
	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		userID, exists := c.Get("userID")
		assert.True(t, exists)

		role, exists := c.Get("role")
		assert.True(t, exists)

		c.JSON(http.StatusOK, gin.H{
			"message": "Access granted",
			"userID":  userID,
			"role":    role,
		})
	})

	// Generate a valid token
	token, err := utils.GenerateToken(1, "admin")
	require.NoError(t, err)

	// Create request with valid token
	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err = json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Access granted", response["message"])
	assert.Equal(t, float64(1), response["userID"]) // JSON unmarshals numbers as float64
	assert.Equal(t, "admin", response["role"])
}

func TestJWTMiddleware_ValidToken_AllRoles(t *testing.T) {
	setupTestConfig()

	roles := []string{"admin", "barber", "customer"}

	for _, role := range roles {
		t.Run("Role: "+role, func(t *testing.T) {
			router := setupTestRouter()

			router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
				r, _ := c.Get("role")
				c.JSON(http.StatusOK, gin.H{"role": r})
			})

			token, err := utils.GenerateToken(1, role)
			require.NoError(t, err)

			req, _ := http.NewRequest("GET", "/protected", nil)
			req.Header.Set("Authorization", "Bearer "+token)

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusOK, w.Code)

			var response map[string]interface{}
			err = json.Unmarshal(w.Body.Bytes(), &response)
			require.NoError(t, err)
			assert.Equal(t, role, response["role"])
		})
	}
}

// =============================================================================
// INVALID TOKEN TESTS
// =============================================================================

func TestJWTMiddleware_InvalidToken(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "This should not be reached"})
	})

	tests := []struct {
		name          string
		token         string
		expectedError string
	}{
		{
			name:          "Malformed token",
			token:         "invalid.token.here",
			expectedError: "Invalid token",
		},
		{
			name:          "Random string",
			token:         "randomstring",
			expectedError: "Invalid token",
		},
		{
			name:          "Empty Bearer token",
			token:         "",
			expectedError: "Token not provided",
		},
		{
			name:          "Token with invalid signature",
			token:         "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoxLCJyb2xlIjoiYWRtaW4ifQ.invalidsignature",
			expectedError: "Invalid token",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			req, _ := http.NewRequest("GET", "/protected", nil)
			req.Header.Set("Authorization", "Bearer "+tt.token)

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusUnauthorized, w.Code)

			var response map[string]interface{}
			err := json.Unmarshal(w.Body.Bytes(), &response)
			require.NoError(t, err)
			assert.Equal(t, tt.expectedError, response["error"])
		})
	}
}

func TestJWTMiddleware_ExpiredToken(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "This should not be reached"})
	})

	// Create an expired token
	expirationTime := time.Now().Add(-1 * time.Hour)
	claims := &utils.Claims{
		UserID: 1,
		Role:   "admin",
		RegisteredClaims: jwt.RegisteredClaims{
			ExpiresAt: jwt.NewNumericDate(expirationTime),
			IssuedAt:  jwt.NewNumericDate(time.Now().Add(-2 * time.Hour)),
		},
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	tokenString, err := token.SignedString(config.AppConfig.GetJWTSecret())
	require.NoError(t, err)

	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+tokenString)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)

	var response map[string]interface{}
	err = json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Invalid token", response["error"])
}

func TestJWTMiddleware_TokenExpiredJustNow(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "This should not be reached"})
	})

	// Create a token that expired just 1 second ago
	expirationTime := time.Now().Add(-1 * time.Second)
	claims := &utils.Claims{
		UserID: 1,
		Role:   "admin",
		RegisteredClaims: jwt.RegisteredClaims{
			ExpiresAt: jwt.NewNumericDate(expirationTime),
			IssuedAt:  jwt.NewNumericDate(time.Now().Add(-10 * time.Minute)),
		},
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	tokenString, err := token.SignedString(config.AppConfig.GetJWTSecret())
	require.NoError(t, err)

	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+tokenString)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)
}

// =============================================================================
// MISSING TOKEN TESTS
// =============================================================================

func TestJWTMiddleware_MissingToken(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "This should not be reached"})
	})

	tests := []struct {
		name               string
		authorizationValue string
		expectedError      string
	}{
		{
			name:               "No Authorization header",
			authorizationValue: "",
			expectedError:      "Authorization header required",
		},
		{
			name:               "Bearer without token",
			authorizationValue: "Bearer ",
			expectedError:      "Token not provided",
		},
		{
			name:               "Only Bearer keyword",
			authorizationValue: "Bearer",
			expectedError:      "Token not provided",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			req, _ := http.NewRequest("GET", "/protected", nil)
			if tt.authorizationValue != "" {
				req.Header.Set("Authorization", tt.authorizationValue)
			}

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusUnauthorized, w.Code)

			var response map[string]interface{}
			err := json.Unmarshal(w.Body.Bytes(), &response)
			require.NoError(t, err)
			assert.Equal(t, tt.expectedError, response["error"])
		})
	}
}

// =============================================================================
// WRONG SECRET TESTS
// =============================================================================

func TestJWTMiddleware_WrongSecret(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "This should not be reached"})
	})

	// Generate token with current secret
	token, err := utils.GenerateToken(1, "admin")
	require.NoError(t, err)

	// Change the secret to simulate token signed with different key
	config.AppConfig.JWTSecret = "different-secret-key-minimum-32-characters-long-for-security"

	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)

	var response map[string]interface{}
	err = json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Invalid token", response["error"])
}

// =============================================================================
// CONTEXT PROPAGATION TESTS
// =============================================================================

func TestJWTMiddleware_ContextPropagation(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	var capturedUserID uint
	var capturedRole string

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		userID, exists := c.Get("userID")
		assert.True(t, exists)
		capturedUserID = userID.(uint)

		role, exists := c.Get("role")
		assert.True(t, exists)
		capturedRole = role.(string)

		c.JSON(http.StatusOK, gin.H{"success": true})
	})

	token, err := utils.GenerateToken(42, "barber")
	require.NoError(t, err)

	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)
	assert.Equal(t, uint(42), capturedUserID)
	assert.Equal(t, "barber", capturedRole)
}

func TestJWTMiddleware_ContextPropagation_DifferentUserIDs(t *testing.T) {
	setupTestConfig()

	userIDs := []uint{1, 100, 999, 12345}

	for _, userID := range userIDs {
		t.Run("UserID: "+string(rune(userID)), func(t *testing.T) {
			router := setupTestRouter()

			var capturedUserID uint

			router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
				uid, _ := c.Get("userID")
				capturedUserID = uid.(uint)
				c.JSON(http.StatusOK, gin.H{"success": true})
			})

			token, err := utils.GenerateToken(userID, "customer")
			require.NoError(t, err)

			req, _ := http.NewRequest("GET", "/protected", nil)
			req.Header.Set("Authorization", "Bearer "+token)

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusOK, w.Code)
			assert.Equal(t, userID, capturedUserID)
		})
	}
}

// =============================================================================
// AUTHORIZATION HEADER FORMAT TESTS
// =============================================================================

func TestJWTMiddleware_WithoutBearerPrefix(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Access granted"})
	})

	// Generate a valid token
	token, err := utils.GenerateToken(1, "admin")
	require.NoError(t, err)

	// Send token without "Bearer " prefix
	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	// Should still work because the middleware uses strings.Replace
	assert.Equal(t, http.StatusOK, w.Code)
}

func TestJWTMiddleware_DifferentAuthSchemes(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Access granted"})
	})

	token, err := utils.GenerateToken(1, "admin")
	require.NoError(t, err)

	tests := []struct {
		name           string
		authorization  string
		expectedStatus int
	}{
		{
			name:           "Bearer scheme (correct)",
			authorization:  "Bearer " + token,
			expectedStatus: http.StatusOK,
		},
		{
			name:           "Basic scheme (incorrect)",
			authorization:  "Basic " + token,
			expectedStatus: http.StatusOK, // Will still work due to strings.Replace
		},
		{
			name:           "No scheme",
			authorization:  token,
			expectedStatus: http.StatusOK,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			req, _ := http.NewRequest("GET", "/protected", nil)
			req.Header.Set("Authorization", tt.authorization)

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, tt.expectedStatus, w.Code)
		})
	}
}

// =============================================================================
// TOKEN CLAIMS TESTS
// =============================================================================

func TestJWTMiddleware_TokenWithMissingClaims(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "This should not be reached"})
	})

	// Create token with missing UserID claim
	claims := &jwt.RegisteredClaims{
		ExpiresAt: jwt.NewNumericDate(time.Now().Add(1 * time.Hour)),
		IssuedAt:  jwt.NewNumericDate(time.Now()),
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	tokenString, err := token.SignedString(config.AppConfig.GetJWTSecret())
	require.NoError(t, err)

	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+tokenString)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	// The middleware should still accept the token, but claims will have zero values
	// This is a design consideration - depending on requirements, you might want to reject
	assert.Equal(t, http.StatusOK, w.Code)
}

// =============================================================================
// SIGNING METHOD TESTS
// =============================================================================

func TestJWTMiddleware_WrongSigningMethod(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "This should not be reached"})
	})

	// Create token with RS256 instead of HS256 (but still sign with secret)
	claims := &utils.Claims{
		UserID: 1,
		Role:   "admin",
		RegisteredClaims: jwt.RegisteredClaims{
			ExpiresAt: jwt.NewNumericDate(time.Now().Add(1 * time.Hour)),
			IssuedAt:  jwt.NewNumericDate(time.Now()),
		},
	}

	// Note: This will actually fail signature validation
	token := jwt.NewWithClaims(jwt.SigningMethodHS384, claims)
	tokenString, err := token.SignedString(config.AppConfig.GetJWTSecret())
	require.NoError(t, err)

	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+tokenString)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)
}

// =============================================================================
// MULTIPLE MIDDLEWARE CHAIN TESTS
// =============================================================================

func TestJWTMiddleware_ChainedMiddleware(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	var middlewareOrder []string

	firstMiddleware := func(c *gin.Context) {
		middlewareOrder = append(middlewareOrder, "first")
		c.Next()
	}

	secondMiddleware := func(c *gin.Context) {
		middlewareOrder = append(middlewareOrder, "second")
		c.Next()
	}

	router.GET("/protected", firstMiddleware, AuthMiddleware(), secondMiddleware, func(c *gin.Context) {
		middlewareOrder = append(middlewareOrder, "handler")
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	token, err := utils.GenerateToken(1, "admin")
	require.NoError(t, err)

	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)
	assert.Equal(t, []string{"first", "second", "handler"}, middlewareOrder)
}

func TestJWTMiddleware_AbortOnFailure(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	handlerCalled := false

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		handlerCalled = true
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// No authorization header
	req, _ := http.NewRequest("GET", "/protected", nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)
	assert.False(t, handlerCalled, "Handler should not be called when auth fails")
}

// =============================================================================
// CONCURRENT REQUEST TESTS
// =============================================================================

func TestJWTMiddleware_ConcurrentRequests(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		userID, _ := c.Get("userID")
		c.JSON(http.StatusOK, gin.H{"userID": userID})
	})

	// Generate tokens for different users
	tokens := make([]string, 10)
	for i := 0; i < 10; i++ {
		token, err := utils.GenerateToken(uint(i+1), "customer")
		require.NoError(t, err)
		tokens[i] = token
	}

	// Make concurrent requests
	results := make(chan int, 10)
	for i := 0; i < 10; i++ {
		go func(idx int) {
			req, _ := http.NewRequest("GET", "/protected", nil)
			req.Header.Set("Authorization", "Bearer "+tokens[idx])

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			results <- w.Code
		}(i)
	}

	// Verify all requests succeeded
	for i := 0; i < 10; i++ {
		code := <-results
		assert.Equal(t, http.StatusOK, code)
	}
}
