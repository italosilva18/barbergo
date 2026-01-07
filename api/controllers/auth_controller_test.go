package controllers

import (
	"barbergo/api/config"
	"barbergo/api/models"
	"barbergo/api/utils"
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
	"golang.org/x/crypto/bcrypt"
	"gorm.io/gorm"
)

// Test setup helpers
func setupAuthTestEnvironment(t *testing.T) *gorm.DB {
	db := utils.SetupTestEnvironment()
	t.Cleanup(func() {
		utils.CleanupTestDB(db)
	})
	return db
}

func setupAuthTestRouter() *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	return router
}

// =============================================================================
// LOGIN TESTS
// =============================================================================

func TestLogin_Success(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/login", Login)

	// Create a test user
	hashedPassword, _ := bcrypt.GenerateFromPassword([]byte("password123"), bcrypt.DefaultCost)
	testUser := models.User{
		Name:     "Test User",
		Email:    "test@example.com",
		Password: string(hashedPassword),
		Role:     "customer",
	}
	db.Create(&testUser)

	// Test successful login
	loginData := LoginInput{
		Email:    "test@example.com",
		Password: "password123",
	}

	jsonData, _ := json.Marshal(loginData)
	req, _ := http.NewRequest("POST", "/login", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Login successful", response["message"])
	assert.NotEmpty(t, response["access_token"])
	assert.NotEmpty(t, response["refresh_token"])
	assert.Equal(t, "Bearer", response["token_type"])
	assert.NotNil(t, response["user"])

	user := response["user"].(map[string]interface{})
	assert.Equal(t, "test@example.com", user["email"])
	assert.Equal(t, "customer", user["role"])
}

func TestLogin_InvalidCredentials(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/login", Login)

	// Create a test user
	hashedPassword, _ := bcrypt.GenerateFromPassword([]byte("correctpassword"), bcrypt.DefaultCost)
	testUser := models.User{
		Name:     "Test User",
		Email:    "test@example.com",
		Password: string(hashedPassword),
		Role:     "customer",
	}
	db.Create(&testUser)

	tests := []struct {
		name     string
		email    string
		password string
	}{
		{
			name:     "Wrong password",
			email:    "test@example.com",
			password: "wrongpassword",
		},
		{
			name:     "Non-existent email",
			email:    "nonexistent@example.com",
			password: "anypassword",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			loginData := LoginInput{
				Email:    tt.email,
				Password: tt.password,
			}

			jsonData, _ := json.Marshal(loginData)
			req, _ := http.NewRequest("POST", "/login", bytes.NewBuffer(jsonData))
			req.Header.Set("Content-Type", "application/json")

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusBadRequest, w.Code)

			var response map[string]interface{}
			err := json.Unmarshal(w.Body.Bytes(), &response)
			require.NoError(t, err)
			assert.Equal(t, "Invalid email or password", response["error"])
		})
	}
}

func TestLogin_MissingFields(t *testing.T) {
	setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/login", Login)

	tests := []struct {
		name        string
		requestBody map[string]interface{}
	}{
		{
			name: "Missing email",
			requestBody: map[string]interface{}{
				"password": "password123",
			},
		},
		{
			name: "Missing password",
			requestBody: map[string]interface{}{
				"email": "test@example.com",
			},
		},
		{
			name: "Empty email",
			requestBody: map[string]interface{}{
				"email":    "",
				"password": "password123",
			},
		},
		{
			name: "Empty password",
			requestBody: map[string]interface{}{
				"email":    "test@example.com",
				"password": "",
			},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			jsonData, _ := json.Marshal(tt.requestBody)
			req, _ := http.NewRequest("POST", "/login", bytes.NewBuffer(jsonData))
			req.Header.Set("Content-Type", "application/json")

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusBadRequest, w.Code)

			var response map[string]interface{}
			err := json.Unmarshal(w.Body.Bytes(), &response)
			require.NoError(t, err)
			assert.NotEmpty(t, response["error"])
		})
	}
}

func TestLogin_DifferentRoles(t *testing.T) {
	router := setupAuthTestRouter()
	router.POST("/login", Login)

	roles := []string{"admin", "barber", "customer"}

	for _, role := range roles {
		t.Run("Login as "+role, func(t *testing.T) {
			db := setupAuthTestEnvironment(t)

			// Create user with specific role
			hashedPassword, _ := bcrypt.GenerateFromPassword([]byte("password123"), bcrypt.DefaultCost)
			testUser := models.User{
				Name:     "Test " + role,
				Email:    role + "@example.com",
				Password: string(hashedPassword),
				Role:     role,
			}
			db.Create(&testUser)

			loginData := LoginInput{
				Email:    role + "@example.com",
				Password: "password123",
			}

			jsonData, _ := json.Marshal(loginData)
			req, _ := http.NewRequest("POST", "/login", bytes.NewBuffer(jsonData))
			req.Header.Set("Content-Type", "application/json")

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusOK, w.Code)

			var response map[string]interface{}
			err := json.Unmarshal(w.Body.Bytes(), &response)
			require.NoError(t, err)

			user := response["user"].(map[string]interface{})
			assert.Equal(t, role, user["role"])
		})
	}
}

func TestLogin_CreatesRefreshToken(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/login", Login)

	// Create a test user
	user := utils.CreateTestUserWithDetails(db, "customer", "Test User", "test@example.com", "password123")

	// Verify no refresh tokens exist
	var countBefore int64
	db.Model(&models.RefreshToken{}).Count(&countBefore)
	assert.Equal(t, int64(0), countBefore)

	loginData := LoginInput{
		Email:    "test@example.com",
		Password: "password123",
	}

	jsonData, _ := json.Marshal(loginData)
	req, _ := http.NewRequest("POST", "/login", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	// Verify refresh token was created
	var countAfter int64
	db.Model(&models.RefreshToken{}).Count(&countAfter)
	assert.Equal(t, int64(1), countAfter)

	// Verify token is associated with correct user
	var refreshToken models.RefreshToken
	db.First(&refreshToken)
	assert.Equal(t, user.ID, refreshToken.UserID)
	assert.False(t, refreshToken.Used)
	assert.True(t, refreshToken.ExpiresAt.After(time.Now()))
}

// =============================================================================
// SIGNUP TESTS
// =============================================================================

func TestSignup_Success(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/signup", Signup)

	signupData := RegisterInput{
		Name:     "New User",
		Email:    "newuser@example.com",
		Password: "password123",
	}

	jsonData, _ := json.Marshal(signupData)
	req, _ := http.NewRequest("POST", "/signup", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusCreated, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "User registered successfully", response["message"])
	assert.NotEmpty(t, response["access_token"])
	assert.NotEmpty(t, response["refresh_token"])
	assert.Equal(t, "Bearer", response["token_type"])
	assert.NotNil(t, response["user"])

	user := response["user"].(map[string]interface{})
	assert.Equal(t, "newuser@example.com", user["email"])
	assert.Equal(t, "New User", user["name"])
	assert.Equal(t, "customer", user["role"]) // Default role

	// Verify user was created in database
	var dbUser models.User
	db.Where("email = ?", "newuser@example.com").First(&dbUser)
	assert.Equal(t, "newuser@example.com", dbUser.Email)
	assert.Equal(t, "New User", dbUser.Name)

	// Verify password was hashed
	err = bcrypt.CompareHashAndPassword([]byte(dbUser.Password), []byte("password123"))
	assert.NoError(t, err)
}

func TestSignup_DuplicateEmail(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/signup", Signup)

	// Create an existing user
	utils.CreateTestUserWithDetails(db, "customer", "Existing User", "existing@example.com", "existingpass")

	// Try to create a user with the same email
	signupData := RegisterInput{
		Name:     "New User",
		Email:    "existing@example.com",
		Password: "password123",
	}

	jsonData, _ := json.Marshal(signupData)
	req, _ := http.NewRequest("POST", "/signup", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusInternalServerError, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Failed to create user", response["error"])
}

func TestSignup_WeakPassword(t *testing.T) {
	setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/signup", Signup)

	tests := []struct {
		name        string
		requestBody RegisterInput
	}{
		{
			name: "Password too short (less than 6 characters)",
			requestBody: RegisterInput{
				Name:     "Test User",
				Email:    "test@example.com",
				Password: "12345",
			},
		},
		{
			name: "Empty password",
			requestBody: RegisterInput{
				Name:     "Test User",
				Email:    "test@example.com",
				Password: "",
			},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			jsonData, _ := json.Marshal(tt.requestBody)
			req, _ := http.NewRequest("POST", "/signup", bytes.NewBuffer(jsonData))
			req.Header.Set("Content-Type", "application/json")

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusBadRequest, w.Code)

			var response map[string]interface{}
			err := json.Unmarshal(w.Body.Bytes(), &response)
			require.NoError(t, err)
			assert.NotEmpty(t, response["error"])
		})
	}
}

func TestSignup_ValidationErrors(t *testing.T) {
	setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/signup", Signup)

	tests := []struct {
		name        string
		requestBody map[string]interface{}
	}{
		{
			name: "Missing name",
			requestBody: map[string]interface{}{
				"email":    "test@example.com",
				"password": "password123",
			},
		},
		{
			name: "Missing email",
			requestBody: map[string]interface{}{
				"name":     "Test User",
				"password": "password123",
			},
		},
		{
			name: "Invalid email format",
			requestBody: map[string]interface{}{
				"name":     "Test User",
				"email":    "invalid-email",
				"password": "password123",
			},
		},
		{
			name: "Empty name",
			requestBody: map[string]interface{}{
				"name":     "",
				"email":    "test@example.com",
				"password": "password123",
			},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			jsonData, _ := json.Marshal(tt.requestBody)
			req, _ := http.NewRequest("POST", "/signup", bytes.NewBuffer(jsonData))
			req.Header.Set("Content-Type", "application/json")

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusBadRequest, w.Code)

			var response map[string]interface{}
			err := json.Unmarshal(w.Body.Bytes(), &response)
			require.NoError(t, err)
			assert.NotEmpty(t, response["error"])
		})
	}
}

func TestSignup_MalformedJSON(t *testing.T) {
	setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/signup", Signup)

	req, _ := http.NewRequest("POST", "/signup", bytes.NewBuffer([]byte("invalid json")))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusBadRequest, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.NotEmpty(t, response["error"])
}

func TestSignup_DefaultRole(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/signup", Signup)

	signupData := RegisterInput{
		Name:     "Customer User",
		Email:    "customer@example.com",
		Password: "password123",
	}

	jsonData, _ := json.Marshal(signupData)
	req, _ := http.NewRequest("POST", "/signup", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusCreated, w.Code)

	// Verify default role is 'customer'
	var dbUser models.User
	db.Where("email = ?", "customer@example.com").First(&dbUser)
	assert.Equal(t, "customer", dbUser.Role)
}

func TestSignup_CreatesRefreshToken(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/signup", Signup)

	// Verify no refresh tokens exist
	var countBefore int64
	db.Model(&models.RefreshToken{}).Count(&countBefore)
	assert.Equal(t, int64(0), countBefore)

	signupData := RegisterInput{
		Name:     "New User",
		Email:    "newuser@example.com",
		Password: "password123",
	}

	jsonData, _ := json.Marshal(signupData)
	req, _ := http.NewRequest("POST", "/signup", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusCreated, w.Code)

	// Verify refresh token was created
	var countAfter int64
	db.Model(&models.RefreshToken{}).Count(&countAfter)
	assert.Equal(t, int64(1), countAfter)
}

// =============================================================================
// REFRESH TOKEN TESTS
// =============================================================================

func TestRefreshToken_Success(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/refresh", RefreshToken)

	// Create a test user and refresh token
	user := utils.CreateTestCustomer(db)
	refreshToken := utils.CreateTestRefreshToken(db, user)

	input := RefreshTokenInput{
		RefreshToken: refreshToken.Token,
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/refresh", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.NotEmpty(t, response["access_token"])
	assert.NotEmpty(t, response["refresh_token"])
	assert.Equal(t, "Bearer", response["token_type"])

	// Verify old refresh token is marked as used
	var oldToken models.RefreshToken
	db.First(&oldToken, refreshToken.ID)
	assert.True(t, oldToken.Used)

	// Verify new refresh token was created
	var tokenCount int64
	db.Model(&models.RefreshToken{}).Where("user_id = ? AND used = ?", user.ID, false).Count(&tokenCount)
	assert.Equal(t, int64(1), tokenCount)
}

func TestRefreshToken_Expired(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/refresh", RefreshToken)

	// Create a test user and expired refresh token
	user := utils.CreateTestCustomer(db)
	expiredToken := utils.CreateExpiredRefreshToken(db, user)

	input := RefreshTokenInput{
		RefreshToken: expiredToken.Token,
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/refresh", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Refresh token expired or already used", response["error"])
}

func TestRefreshToken_AlreadyUsed(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/refresh", RefreshToken)

	// Create a test user and used refresh token
	user := utils.CreateTestCustomer(db)
	usedToken := utils.CreateUsedRefreshToken(db, user)

	input := RefreshTokenInput{
		RefreshToken: usedToken.Token,
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/refresh", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Refresh token expired or already used", response["error"])
}

func TestRefreshToken_InvalidToken(t *testing.T) {
	setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/refresh", RefreshToken)

	input := RefreshTokenInput{
		RefreshToken: "invalid-token-that-does-not-exist",
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/refresh", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Invalid refresh token", response["error"])
}

func TestRefreshToken_MissingToken(t *testing.T) {
	setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/refresh", RefreshToken)

	input := map[string]interface{}{}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/refresh", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusBadRequest, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.NotEmpty(t, response["error"])
}

// =============================================================================
// FORGOT PASSWORD TESTS
// =============================================================================

func TestForgotPassword_ExistingEmail(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/forgot-password", ForgotPassword)

	// Create a test user
	utils.CreateTestUserWithDetails(db, "customer", "Test User", "test@example.com", "password123")

	input := ForgotPasswordInput{
		Email: "test@example.com",
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/forgot-password", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Contains(t, response["message"], "password reset link")

	// Verify reset token was created
	var tokenCount int64
	db.Model(&models.PasswordResetToken{}).Count(&tokenCount)
	assert.Equal(t, int64(1), tokenCount)
}

func TestForgotPassword_NonExistentEmail(t *testing.T) {
	setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/forgot-password", ForgotPassword)

	input := ForgotPasswordInput{
		Email: "nonexistent@example.com",
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/forgot-password", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	// Should return OK to prevent email enumeration
	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Contains(t, response["message"], "password reset link")
}

func TestForgotPassword_InvalidEmail(t *testing.T) {
	setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/forgot-password", ForgotPassword)

	input := map[string]interface{}{
		"email": "invalid-email",
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/forgot-password", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusBadRequest, w.Code)
}

func TestForgotPassword_InvalidatesPreviousTokens(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/forgot-password", ForgotPassword)

	// Create a test user
	user := utils.CreateTestUserWithDetails(db, "customer", "Test User", "test@example.com", "password123")

	// Create an existing reset token
	utils.CreateTestPasswordResetToken(db, user)

	// Verify token exists and is not used
	var existingToken models.PasswordResetToken
	db.Where("user_id = ?", user.ID).First(&existingToken)
	assert.False(t, existingToken.Used)

	// Request new reset token
	input := ForgotPasswordInput{
		Email: "test@example.com",
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/forgot-password", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	// Verify old token is marked as used
	db.First(&existingToken, existingToken.ID)
	assert.True(t, existingToken.Used)
}

// =============================================================================
// RESET PASSWORD TESTS
// =============================================================================

func TestResetPassword_Success(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/reset-password", ResetPassword)

	// Create a test user and reset token
	user := utils.CreateTestUserWithDetails(db, "customer", "Test User", "test@example.com", "oldpassword")
	resetToken := utils.CreateTestPasswordResetToken(db, user)

	input := ResetPasswordInput{
		Token:       resetToken.Token,
		NewPassword: "newpassword123",
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/reset-password", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Contains(t, response["message"], "successfully reset")

	// Verify password was changed
	assert.True(t, utils.AssertUserPassword(db, user.ID, "newpassword123"))
	assert.False(t, utils.AssertUserPassword(db, user.ID, "oldpassword"))

	// Verify reset token is marked as used
	var usedToken models.PasswordResetToken
	db.First(&usedToken, resetToken.ID)
	assert.True(t, usedToken.Used)
}

func TestResetPassword_ExpiredToken(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/reset-password", ResetPassword)

	// Create a test user and expired reset token
	user := utils.CreateTestUserWithDetails(db, "customer", "Test User", "test@example.com", "oldpassword")
	expiredToken := utils.CreateExpiredPasswordResetToken(db, user)

	input := ResetPasswordInput{
		Token:       expiredToken.Token,
		NewPassword: "newpassword123",
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/reset-password", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusBadRequest, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Invalid or expired reset token", response["error"])

	// Verify password was NOT changed
	assert.True(t, utils.AssertUserPassword(db, user.ID, "oldpassword"))
}

func TestResetPassword_InvalidToken(t *testing.T) {
	setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/reset-password", ResetPassword)

	input := ResetPasswordInput{
		Token:       "invalid-token",
		NewPassword: "newpassword123",
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/reset-password", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusBadRequest, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Invalid or expired reset token", response["error"])
}

func TestResetPassword_WeakPassword(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/reset-password", ResetPassword)

	// Create a test user and reset token
	user := utils.CreateTestUserWithDetails(db, "customer", "Test User", "test@example.com", "oldpassword")
	resetToken := utils.CreateTestPasswordResetToken(db, user)

	input := ResetPasswordInput{
		Token:       resetToken.Token,
		NewPassword: "12345", // Too short
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/reset-password", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusBadRequest, w.Code)
}

func TestResetPassword_InvalidatesRefreshTokens(t *testing.T) {
	db := setupAuthTestEnvironment(t)
	router := setupAuthTestRouter()
	router.POST("/reset-password", ResetPassword)

	// Create a test user with refresh tokens
	user := utils.CreateTestUserWithDetails(db, "customer", "Test User", "test@example.com", "oldpassword")
	utils.CreateTestRefreshToken(db, user)
	utils.CreateTestRefreshToken(db, user)
	resetToken := utils.CreateTestPasswordResetToken(db, user)

	// Verify refresh tokens exist and are not used
	var validTokens int64
	db.Model(&models.RefreshToken{}).Where("user_id = ? AND used = ?", user.ID, false).Count(&validTokens)
	assert.Equal(t, int64(2), validTokens)

	input := ResetPasswordInput{
		Token:       resetToken.Token,
		NewPassword: "newpassword123",
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/reset-password", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	// Verify all refresh tokens are now marked as used
	db.Model(&models.RefreshToken{}).Where("user_id = ? AND used = ?", user.ID, false).Count(&validTokens)
	assert.Equal(t, int64(0), validTokens)
}
