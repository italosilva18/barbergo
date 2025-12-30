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
)

func setupTestConfig() {
	config.AppConfig = &config.Config{
		JWTSecret:          "test-secret-key-minimum-32-characters-long-for-security",
		JWTExpirationHours: 24,
	}
}

func setupTestRouter() *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	return router
}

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
	assert.NoError(t, err)

	// Create request with valid token
	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err = json.Unmarshal(w.Body.Bytes(), &response)
	assert.NoError(t, err)
	assert.Equal(t, "Access granted", response["message"])
	assert.Equal(t, float64(1), response["userID"]) // JSON unmarshals numbers as float64
	assert.Equal(t, "admin", response["role"])
}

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
			assert.NoError(t, err)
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
	assert.NoError(t, err)

	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+tokenString)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)

	var response map[string]interface{}
	err = json.Unmarshal(w.Body.Bytes(), &response)
	assert.NoError(t, err)
	assert.Equal(t, "Invalid token", response["error"])
}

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
			assert.NoError(t, err)
			assert.Equal(t, tt.expectedError, response["error"])
		})
	}
}

func TestJWTMiddleware_WrongSecret(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "This should not be reached"})
	})

	// Generate token with current secret
	token, err := utils.GenerateToken(1, "admin")
	assert.NoError(t, err)

	// Change the secret to simulate token signed with different key
	config.AppConfig.JWTSecret = "different-secret-key-minimum-32-characters-long-for-security"

	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)

	var response map[string]interface{}
	err = json.Unmarshal(w.Body.Bytes(), &response)
	assert.NoError(t, err)
	assert.Equal(t, "Invalid token", response["error"])
}

func TestJWTMiddleware_MultipleRoles(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		role, _ := c.Get("role")
		c.JSON(http.StatusOK, gin.H{"role": role})
	})

	roles := []string{"admin", "barber", "customer"}

	for _, role := range roles {
		t.Run("Role: "+role, func(t *testing.T) {
			token, err := utils.GenerateToken(1, role)
			assert.NoError(t, err)

			req, _ := http.NewRequest("GET", "/protected", nil)
			req.Header.Set("Authorization", "Bearer "+token)

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusOK, w.Code)

			var response map[string]interface{}
			err = json.Unmarshal(w.Body.Bytes(), &response)
			assert.NoError(t, err)
			assert.Equal(t, role, response["role"])
		})
	}
}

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
	assert.NoError(t, err)

	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", "Bearer "+token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)
	assert.Equal(t, uint(42), capturedUserID)
	assert.Equal(t, "barber", capturedRole)
}

func TestJWTMiddleware_WithoutBearerPrefix(t *testing.T) {
	setupTestConfig()
	router := setupTestRouter()

	router.GET("/protected", AuthMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Access granted"})
	})

	// Generate a valid token
	token, err := utils.GenerateToken(1, "admin")
	assert.NoError(t, err)

	// Send token without "Bearer " prefix
	req, _ := http.NewRequest("GET", "/protected", nil)
	req.Header.Set("Authorization", token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	// Should still work because the middleware uses strings.Replace
	assert.Equal(t, http.StatusOK, w.Code)
}
