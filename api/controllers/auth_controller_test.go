package controllers

import (
	"barbergo/api/config"
	"barbergo/api/models"
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
	"github.com/stretchr/testify/assert"
	"golang.org/x/crypto/bcrypt"
	"gorm.io/driver/sqlite"
	"gorm.io/gorm"
)

func setupTestDB() *gorm.DB {
	// Use file-based database for better compatibility
	db, err := gorm.Open(sqlite.Open("file::memory:?cache=shared"), &gorm.Config{})
	if err != nil {
		// Fallback to a temporary file if memory doesn't work
		db, err = gorm.Open(sqlite.Open("test.db"), &gorm.Config{})
		if err != nil {
			panic("failed to connect database: " + err.Error())
		}
	}

	// Auto-migrate models
	err = db.AutoMigrate(&models.User{})
	if err != nil {
		panic("failed to migrate database: " + err.Error())
	}

	return db
}

func setupTestConfigForAuth() {
	config.AppConfig = &config.Config{
		JWTSecret:          "test-secret-key-minimum-32-characters-long-for-security",
		JWTExpirationHours: 24,
	}
}

func setupTestRouterForAuth() *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	return router
}

func TestLogin_Success(t *testing.T) {
	setupTestConfigForAuth()
	config.DB = setupTestDB()
	router := setupTestRouterForAuth()

	router.POST("/login", Login)

	// Create a test user
	hashedPassword, _ := bcrypt.GenerateFromPassword([]byte("password123"), bcrypt.DefaultCost)
	testUser := models.User{
		Name:     "Test User",
		Email:    "test@example.com",
		Password: string(hashedPassword),
		Role:     "customer",
	}
	config.DB.Create(&testUser)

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
	assert.NoError(t, err)
	assert.Equal(t, "Login successful", response["message"])
	assert.NotEmpty(t, response["token"])
	assert.NotNil(t, response["user"])

	user := response["user"].(map[string]interface{})
	assert.Equal(t, "test@example.com", user["email"])
	assert.Equal(t, "customer", user["role"])
}

func TestLogin_InvalidCredentials(t *testing.T) {
	setupTestConfigForAuth()
	config.DB = setupTestDB()
	router := setupTestRouterForAuth()

	router.POST("/login", Login)

	// Create a test user
	hashedPassword, _ := bcrypt.GenerateFromPassword([]byte("correctpassword"), bcrypt.DefaultCost)
	testUser := models.User{
		Name:     "Test User",
		Email:    "test@example.com",
		Password: string(hashedPassword),
		Role:     "customer",
	}
	config.DB.Create(&testUser)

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
			assert.NoError(t, err)
			assert.Equal(t, "Invalid email or password", response["error"])
		})
	}
}

func TestLogin_InvalidEmail(t *testing.T) {
	setupTestConfigForAuth()
	config.DB = setupTestDB()
	router := setupTestRouterForAuth()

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
			assert.NoError(t, err)
			assert.NotEmpty(t, response["error"])
		})
	}
}

func TestSignup_Success(t *testing.T) {
	setupTestConfigForAuth()
	config.DB = setupTestDB()
	router := setupTestRouterForAuth()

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
	assert.NoError(t, err)
	assert.Equal(t, "User registered successfully", response["message"])
	assert.NotEmpty(t, response["token"])
	assert.NotNil(t, response["user"])

	user := response["user"].(map[string]interface{})
	assert.Equal(t, "newuser@example.com", user["email"])
	assert.Equal(t, "New User", user["name"])
	assert.Equal(t, "customer", user["role"]) // Default role

	// Verify user was created in database
	var dbUser models.User
	config.DB.Where("email = ?", "newuser@example.com").First(&dbUser)
	assert.Equal(t, "newuser@example.com", dbUser.Email)
	assert.Equal(t, "New User", dbUser.Name)

	// Verify password was hashed
	err = bcrypt.CompareHashAndPassword([]byte(dbUser.Password), []byte("password123"))
	assert.NoError(t, err)
}

func TestSignup_DuplicateEmail(t *testing.T) {
	setupTestConfigForAuth()
	config.DB = setupTestDB()
	router := setupTestRouterForAuth()

	router.POST("/signup", Signup)

	// Create an existing user
	hashedPassword, _ := bcrypt.GenerateFromPassword([]byte("existingpass"), bcrypt.DefaultCost)
	existingUser := models.User{
		Name:     "Existing User",
		Email:    "existing@example.com",
		Password: string(hashedPassword),
		Role:     "customer",
	}
	config.DB.Create(&existingUser)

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
	assert.NoError(t, err)
	assert.Equal(t, "Failed to create user", response["error"])
}

func TestSignup_WeakPassword(t *testing.T) {
	setupTestConfigForAuth()
	config.DB = setupTestDB()
	router := setupTestRouterForAuth()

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
			assert.NoError(t, err)
			assert.NotEmpty(t, response["error"])
		})
	}
}

func TestSignup_ValidationErrors(t *testing.T) {
	setupTestConfigForAuth()
	config.DB = setupTestDB()
	router := setupTestRouterForAuth()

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
			assert.NoError(t, err)
			assert.NotEmpty(t, response["error"])
		})
	}
}

func TestSignup_MalformedJSON(t *testing.T) {
	setupTestConfigForAuth()
	config.DB = setupTestDB()
	router := setupTestRouterForAuth()

	router.POST("/signup", Signup)

	req, _ := http.NewRequest("POST", "/signup", bytes.NewBuffer([]byte("invalid json")))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusBadRequest, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	assert.NoError(t, err)
	assert.NotEmpty(t, response["error"])
}

func TestSignup_DefaultRole(t *testing.T) {
	setupTestConfigForAuth()
	config.DB = setupTestDB()
	router := setupTestRouterForAuth()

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
	config.DB.Where("email = ?", "customer@example.com").First(&dbUser)
	assert.Equal(t, "customer", dbUser.Role)
}

func TestLogin_DifferentRoles(t *testing.T) {
	setupTestConfigForAuth()
	config.DB = setupTestDB()
	router := setupTestRouterForAuth()

	router.POST("/login", Login)

	roles := []string{"admin", "barber", "customer"}

	for _, role := range roles {
		t.Run("Login as "+role, func(t *testing.T) {
			// Clear database
			config.DB.Exec("DELETE FROM users")

			// Create user with specific role
			hashedPassword, _ := bcrypt.GenerateFromPassword([]byte("password123"), bcrypt.DefaultCost)
			testUser := models.User{
				Name:     "Test " + role,
				Email:    role + "@example.com",
				Password: string(hashedPassword),
				Role:     role,
			}
			config.DB.Create(&testUser)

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
			assert.NoError(t, err)

			user := response["user"].(map[string]interface{})
			assert.Equal(t, role, user["role"])
		})
	}
}

func TestForgotPassword(t *testing.T) {
	setupTestConfigForAuth()
	config.DB = setupTestDB()
	router := setupTestRouterForAuth()

	router.POST("/forgot-password", ForgotPassword)

	loginData := LoginInput{
		Email: "test@example.com",
	}

	jsonData, _ := json.Marshal(loginData)
	req, _ := http.NewRequest("POST", "/forgot-password", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	assert.NoError(t, err)
	assert.Contains(t, response["message"], "password reset link")
}
