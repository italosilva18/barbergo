package middleware

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
	"github.com/stretchr/testify/assert"
)

func TestRequireRole_Admin(t *testing.T) {
	tests := []struct {
		name           string
		role           string
		expectedStatus int
		shouldSucceed  bool
	}{
		{
			name:           "Admin role should succeed",
			role:           "admin",
			expectedStatus: http.StatusOK,
			shouldSucceed:  true,
		},
		{
			name:           "Barber role should be forbidden",
			role:           "barber",
			expectedStatus: http.StatusForbidden,
			shouldSucceed:  false,
		},
		{
			name:           "Customer role should be forbidden",
			role:           "customer",
			expectedStatus: http.StatusForbidden,
			shouldSucceed:  false,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			// Create fresh router for each test
			freshRouter := setupTestRouter()
			freshRouter.Use(func(c *gin.Context) {
				c.Set("role", tt.role)
				c.Next()
			})
			freshRouter.GET("/admin-only", RequireRole("admin"), func(c *gin.Context) {
				c.JSON(http.StatusOK, gin.H{"message": "Admin access granted"})
			})

			req, _ := http.NewRequest("GET", "/admin-only", nil)
			w := httptest.NewRecorder()
			freshRouter.ServeHTTP(w, req)

			assert.Equal(t, tt.expectedStatus, w.Code)

			var response map[string]interface{}
			err := json.Unmarshal(w.Body.Bytes(), &response)
			assert.NoError(t, err)

			if tt.shouldSucceed {
				assert.Equal(t, "Admin access granted", response["message"])
			} else {
				assert.Equal(t, "Access forbidden", response["error"])
				assert.Equal(t, "You do not have permission to access this resource", response["message"])
			}
		})
	}
}

func TestRequireRole_Barber(t *testing.T) {
	router := setupTestRouter()

	router.GET("/barber-only", RequireRole("barber"), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Barber access granted"})
	})

	tests := []struct {
		name           string
		role           string
		expectedStatus int
		shouldSucceed  bool
	}{
		{
			name:           "Barber role should succeed",
			role:           "barber",
			expectedStatus: http.StatusOK,
			shouldSucceed:  true,
		},
		{
			name:           "Admin role should be forbidden",
			role:           "admin",
			expectedStatus: http.StatusForbidden,
			shouldSucceed:  false,
		},
		{
			name:           "Customer role should be forbidden",
			role:           "customer",
			expectedStatus: http.StatusForbidden,
			shouldSucceed:  false,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			// Create a fresh router for each test
			freshRouter := setupTestRouter()
			freshRouter.Use(func(c *gin.Context) {
				c.Set("role", tt.role)
				c.Next()
			})
			freshRouter.GET("/barber-only", RequireRole("barber"), func(c *gin.Context) {
				c.JSON(http.StatusOK, gin.H{"message": "Barber access granted"})
			})

			req, _ := http.NewRequest("GET", "/barber-only", nil)
			w := httptest.NewRecorder()
			freshRouter.ServeHTTP(w, req)

			assert.Equal(t, tt.expectedStatus, w.Code)

			var response map[string]interface{}
			err := json.Unmarshal(w.Body.Bytes(), &response)
			assert.NoError(t, err)

			if tt.shouldSucceed {
				assert.Equal(t, "Barber access granted", response["message"])
			} else {
				assert.Equal(t, "Access forbidden", response["error"])
			}
		})
	}
}

func TestRequireRole_Customer(t *testing.T) {
	router := setupTestRouter()

	router.GET("/customer-only", RequireRole("customer"), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Customer access granted"})
	})

	tests := []struct {
		name           string
		role           string
		expectedStatus int
		shouldSucceed  bool
	}{
		{
			name:           "Customer role should succeed",
			role:           "customer",
			expectedStatus: http.StatusOK,
			shouldSucceed:  true,
		},
		{
			name:           "Admin role should be forbidden",
			role:           "admin",
			expectedStatus: http.StatusForbidden,
			shouldSucceed:  false,
		},
		{
			name:           "Barber role should be forbidden",
			role:           "barber",
			expectedStatus: http.StatusForbidden,
			shouldSucceed:  false,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			freshRouter := setupTestRouter()
			freshRouter.Use(func(c *gin.Context) {
				c.Set("role", tt.role)
				c.Next()
			})
			freshRouter.GET("/customer-only", RequireRole("customer"), func(c *gin.Context) {
				c.JSON(http.StatusOK, gin.H{"message": "Customer access granted"})
			})

			req, _ := http.NewRequest("GET", "/customer-only", nil)
			w := httptest.NewRecorder()
			freshRouter.ServeHTTP(w, req)

			assert.Equal(t, tt.expectedStatus, w.Code)

			var response map[string]interface{}
			err := json.Unmarshal(w.Body.Bytes(), &response)
			assert.NoError(t, err)

			if tt.shouldSucceed {
				assert.Equal(t, "Customer access granted", response["message"])
			} else {
				assert.Equal(t, "Access forbidden", response["error"])
			}
		})
	}
}

func TestRequireRole_Unauthorized(t *testing.T) {
	tests := []struct {
		name           string
		setupContext   func(*gin.Context)
		expectedStatus int
		expectedError  string
	}{
		{
			name: "No role in context",
			setupContext: func(c *gin.Context) {
				// Don't set any role
			},
			expectedStatus: http.StatusUnauthorized,
			expectedError:  "User role not found in context",
		},
		{
			name: "Invalid role type",
			setupContext: func(c *gin.Context) {
				c.Set("role", 123) // Set role as int instead of string
			},
			expectedStatus: http.StatusInternalServerError,
			expectedError:  "Invalid role type",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			router := setupTestRouter()

			router.Use(func(c *gin.Context) {
				tt.setupContext(c)
				c.Next()
			})

			router.GET("/protected", RequireRole("admin"), func(c *gin.Context) {
				c.JSON(http.StatusOK, gin.H{"message": "This should not be reached"})
			})

			req, _ := http.NewRequest("GET", "/protected", nil)
			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, tt.expectedStatus, w.Code)

			var response map[string]interface{}
			err := json.Unmarshal(w.Body.Bytes(), &response)
			assert.NoError(t, err)
			assert.Equal(t, tt.expectedError, response["error"])
		})
	}
}

func TestRequireRole_MultipleRoles(t *testing.T) {
	router := setupTestRouter()

	// Route that allows both admin and barber
	router.GET("/admin-or-barber", RequireRole("admin", "barber"), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Access granted"})
	})

	tests := []struct {
		name           string
		role           string
		expectedStatus int
		shouldSucceed  bool
	}{
		{
			name:           "Admin should succeed",
			role:           "admin",
			expectedStatus: http.StatusOK,
			shouldSucceed:  true,
		},
		{
			name:           "Barber should succeed",
			role:           "barber",
			expectedStatus: http.StatusOK,
			shouldSucceed:  true,
		},
		{
			name:           "Customer should be forbidden",
			role:           "customer",
			expectedStatus: http.StatusForbidden,
			shouldSucceed:  false,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			freshRouter := setupTestRouter()
			freshRouter.Use(func(c *gin.Context) {
				c.Set("role", tt.role)
				c.Next()
			})
			freshRouter.GET("/admin-or-barber", RequireRole("admin", "barber"), func(c *gin.Context) {
				c.JSON(http.StatusOK, gin.H{"message": "Access granted"})
			})

			req, _ := http.NewRequest("GET", "/admin-or-barber", nil)
			w := httptest.NewRecorder()
			freshRouter.ServeHTTP(w, req)

			assert.Equal(t, tt.expectedStatus, w.Code)

			var response map[string]interface{}
			err := json.Unmarshal(w.Body.Bytes(), &response)
			assert.NoError(t, err)

			if tt.shouldSucceed {
				assert.Equal(t, "Access granted", response["message"])
			} else {
				assert.Equal(t, "Access forbidden", response["error"])
			}
		})
	}
}

func TestRequireAdmin(t *testing.T) {
	router := setupTestRouter()

	router.GET("/admin", RequireAdmin(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Admin access"})
	})

	tests := []struct {
		name           string
		role           string
		expectedStatus int
	}{
		{
			name:           "Admin should succeed",
			role:           "admin",
			expectedStatus: http.StatusOK,
		},
		{
			name:           "Barber should be forbidden",
			role:           "barber",
			expectedStatus: http.StatusForbidden,
		},
		{
			name:           "Customer should be forbidden",
			role:           "customer",
			expectedStatus: http.StatusForbidden,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			freshRouter := setupTestRouter()
			freshRouter.Use(func(c *gin.Context) {
				c.Set("role", tt.role)
				c.Next()
			})
			freshRouter.GET("/admin", RequireAdmin(), func(c *gin.Context) {
				c.JSON(http.StatusOK, gin.H{"message": "Admin access"})
			})

			req, _ := http.NewRequest("GET", "/admin", nil)
			w := httptest.NewRecorder()
			freshRouter.ServeHTTP(w, req)

			assert.Equal(t, tt.expectedStatus, w.Code)
		})
	}
}

func TestRequireAdminOrBarber(t *testing.T) {
	router := setupTestRouter()

	router.GET("/staff", RequireAdminOrBarber(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Staff access"})
	})

	tests := []struct {
		name           string
		role           string
		expectedStatus int
	}{
		{
			name:           "Admin should succeed",
			role:           "admin",
			expectedStatus: http.StatusOK,
		},
		{
			name:           "Barber should succeed",
			role:           "barber",
			expectedStatus: http.StatusOK,
		},
		{
			name:           "Customer should be forbidden",
			role:           "customer",
			expectedStatus: http.StatusForbidden,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			freshRouter := setupTestRouter()
			freshRouter.Use(func(c *gin.Context) {
				c.Set("role", tt.role)
				c.Next()
			})
			freshRouter.GET("/staff", RequireAdminOrBarber(), func(c *gin.Context) {
				c.JSON(http.StatusOK, gin.H{"message": "Staff access"})
			})

			req, _ := http.NewRequest("GET", "/staff", nil)
			w := httptest.NewRecorder()
			freshRouter.ServeHTTP(w, req)

			assert.Equal(t, tt.expectedStatus, w.Code)
		})
	}
}

func TestRequireRole_CaseSensitivity(t *testing.T) {
	router := setupTestRouter()

	router.GET("/protected", RequireRole("admin"), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Access granted"})
	})

	tests := []struct {
		name           string
		role           string
		expectedStatus int
	}{
		{
			name:           "Lowercase admin",
			role:           "admin",
			expectedStatus: http.StatusOK,
		},
		{
			name:           "Uppercase ADMIN should be forbidden",
			role:           "ADMIN",
			expectedStatus: http.StatusForbidden,
		},
		{
			name:           "Mixed case Admin should be forbidden",
			role:           "Admin",
			expectedStatus: http.StatusForbidden,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			freshRouter := setupTestRouter()
			freshRouter.Use(func(c *gin.Context) {
				c.Set("role", tt.role)
				c.Next()
			})
			freshRouter.GET("/protected", RequireRole("admin"), func(c *gin.Context) {
				c.JSON(http.StatusOK, gin.H{"message": "Access granted"})
			})

			req, _ := http.NewRequest("GET", "/protected", nil)
			w := httptest.NewRecorder()
			freshRouter.ServeHTTP(w, req)

			assert.Equal(t, tt.expectedStatus, w.Code)
		})
	}
}

func TestRequireRole_EmptyRole(t *testing.T) {
	router := setupTestRouter()

	router.Use(func(c *gin.Context) {
		c.Set("role", "")
		c.Next()
	})

	router.GET("/protected", RequireRole("admin"), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "This should not be reached"})
	})

	req, _ := http.NewRequest("GET", "/protected", nil)
	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusForbidden, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	assert.NoError(t, err)
	assert.Equal(t, "Access forbidden", response["error"])
}
