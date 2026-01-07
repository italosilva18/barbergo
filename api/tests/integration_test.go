package tests

import (
	"barbergo/api/config"
	"barbergo/api/controllers"
	"barbergo/api/middleware"
	"barbergo/api/models"
	"barbergo/api/utils"
	"bytes"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
	"gorm.io/gorm"
)

// setupIntegrationTest initializes a complete test environment
func setupIntegrationTest(t *testing.T) (*gin.Engine, *gorm.DB) {
	db := utils.SetupTestEnvironment()

	t.Cleanup(func() {
		utils.CleanupTestDB(db)
	})

	gin.SetMode(gin.TestMode)
	router := gin.New()

	// Setup routes similar to main.go
	setupRoutes(router)

	return router, db
}

// setupRoutes configures all API routes for integration testing
func setupRoutes(router *gin.Engine) {
	// Auth routes (public)
	auth := router.Group("/api/auth")
	{
		auth.POST("/login", controllers.Login)
		auth.POST("/signup", controllers.Signup)
		auth.POST("/refresh", controllers.RefreshToken)
		auth.POST("/forgot-password", controllers.ForgotPassword)
		auth.POST("/reset-password", controllers.ResetPassword)
	}

	// Services routes (public read, admin write)
	services := router.Group("/api/services")
	{
		services.GET("", controllers.GetServices)
		services.GET("/:id", controllers.GetService)
		services.POST("", middleware.AuthMiddleware(), middleware.RequireAdmin(), controllers.CreateService)
		services.PUT("/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), controllers.UpdateService)
		services.DELETE("/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), controllers.DeleteService)
	}

	// Appointments routes (authenticated)
	appointments := router.Group("/api/appointments")
	appointments.Use(middleware.AuthMiddleware())
	{
		appointments.GET("", controllers.GetAppointments)
		appointments.POST("", controllers.CreateAppointment)
		appointments.PUT("/:id", controllers.UpdateAppointment)
		appointments.DELETE("/:id", controllers.DeleteAppointment)
	}
}

// =============================================================================
// COMPLETE USER FLOW TESTS
// =============================================================================

func TestIntegration_CompleteUserRegistrationAndLogin(t *testing.T) {
	router, db := setupIntegrationTest(t)

	// Step 1: Register new user
	signupData := map[string]string{
		"name":     "Integration Test User",
		"email":    "integration@test.com",
		"password": "testpassword123",
	}
	jsonData, _ := json.Marshal(signupData)
	req, _ := http.NewRequest("POST", "/api/auth/signup", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusCreated, w.Code)

	var signupResponse map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &signupResponse)
	require.NoError(t, err)
	assert.NotEmpty(t, signupResponse["access_token"])
	assert.NotEmpty(t, signupResponse["refresh_token"])

	// Step 2: Verify user exists in database
	var user models.User
	err = db.Where("email = ?", "integration@test.com").First(&user).Error
	require.NoError(t, err)
	assert.Equal(t, "Integration Test User", user.Name)
	assert.Equal(t, "customer", user.Role)

	// Step 3: Login with registered credentials
	loginData := map[string]string{
		"email":    "integration@test.com",
		"password": "testpassword123",
	}
	jsonData, _ = json.Marshal(loginData)
	req, _ = http.NewRequest("POST", "/api/auth/login", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w = httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var loginResponse map[string]interface{}
	err = json.Unmarshal(w.Body.Bytes(), &loginResponse)
	require.NoError(t, err)
	assert.Equal(t, "Login successful", loginResponse["message"])
	assert.NotEmpty(t, loginResponse["access_token"])
}

func TestIntegration_TokenRefreshFlow(t *testing.T) {
	router, db := setupIntegrationTest(t)

	// Create user and login
	user := utils.CreateTestUserWithDetails(db, "customer", "Test User", "refresh@test.com", "password123")
	refreshToken := utils.CreateTestRefreshToken(db, user)

	// Refresh the token
	refreshData := map[string]string{
		"refresh_token": refreshToken.Token,
	}
	jsonData, _ := json.Marshal(refreshData)
	req, _ := http.NewRequest("POST", "/api/auth/refresh", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.NotEmpty(t, response["access_token"])
	assert.NotEmpty(t, response["refresh_token"])

	// Verify old token is marked as used
	var oldToken models.RefreshToken
	db.First(&oldToken, refreshToken.ID)
	assert.True(t, oldToken.Used)
}

func TestIntegration_PasswordResetFlow(t *testing.T) {
	router, db := setupIntegrationTest(t)

	// Create user
	user := utils.CreateTestUserWithDetails(db, "customer", "Reset User", "reset@test.com", "oldpassword")

	// Step 1: Request password reset
	forgotData := map[string]string{
		"email": "reset@test.com",
	}
	jsonData, _ := json.Marshal(forgotData)
	req, _ := http.NewRequest("POST", "/api/auth/forgot-password", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	// Get the reset token from database
	var resetToken models.PasswordResetToken
	err := db.Where("user_id = ?", user.ID).First(&resetToken).Error
	require.NoError(t, err)

	// Step 2: Reset password with token
	resetData := map[string]string{
		"token":        resetToken.Token,
		"new_password": "newpassword123",
	}
	jsonData, _ = json.Marshal(resetData)
	req, _ = http.NewRequest("POST", "/api/auth/reset-password", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w = httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	// Step 3: Verify can login with new password
	loginData := map[string]string{
		"email":    "reset@test.com",
		"password": "newpassword123",
	}
	jsonData, _ = json.Marshal(loginData)
	req, _ = http.NewRequest("POST", "/api/auth/login", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w = httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)
}

// =============================================================================
// APPOINTMENT BOOKING FLOW TESTS
// =============================================================================

func TestIntegration_CompleteAppointmentFlow(t *testing.T) {
	router, db := setupIntegrationTest(t)

	// Setup: Create admin, customer, and service
	admin := utils.CreateTestAdmin(db)
	customer := utils.CreateTestCustomer(db)

	// Step 1: Admin creates a service
	adminToken := utils.GenerateTestToken(admin)

	serviceData := map[string]interface{}{
		"name":        "Premium Haircut",
		"description": "Our signature haircut service",
		"price":       35.00,
		"duration":    45,
	}
	jsonData, _ := json.Marshal(serviceData)
	req, _ := http.NewRequest("POST", "/api/services", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+adminToken)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusCreated, w.Code)

	var serviceResponse map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &serviceResponse)
	require.NoError(t, err)

	service := serviceResponse["service"].(map[string]interface{})
	serviceID := uint(service["ID"].(float64))

	// Step 2: Customer views available services
	req, _ = http.NewRequest("GET", "/api/services", nil)
	w = httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	// Step 3: Customer books appointment
	customerToken := utils.GenerateTestToken(customer)
	appointmentTime := time.Now().Add(24 * time.Hour).Format(time.RFC3339)

	appointmentData := map[string]interface{}{
		"service_id": serviceID,
		"date_time":  appointmentTime,
	}
	jsonData, _ = json.Marshal(appointmentData)
	req, _ = http.NewRequest("POST", "/api/appointments", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+customerToken)

	w = httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusCreated, w.Code)

	var appointmentResponse map[string]interface{}
	err = json.Unmarshal(w.Body.Bytes(), &appointmentResponse)
	require.NoError(t, err)
	assert.Equal(t, "Appointment created successfully", appointmentResponse["message"])

	appointment := appointmentResponse["appointment"].(map[string]interface{})
	appointmentID := uint(appointment["ID"].(float64))

	// Step 4: Customer views their appointments
	req, _ = http.NewRequest("GET", "/api/appointments", nil)
	req.Header.Set("Authorization", "Bearer "+customerToken)

	w = httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var appointmentsResponse utils.PaginationResponse
	err = json.Unmarshal(w.Body.Bytes(), &appointmentsResponse)
	require.NoError(t, err)

	appointments := appointmentsResponse.Data.([]interface{})
	assert.Len(t, appointments, 1)

	// Step 5: Customer updates appointment
	newTime := time.Now().Add(48 * time.Hour).Format(time.RFC3339)
	updateData := map[string]interface{}{
		"date_time": newTime,
	}
	jsonData, _ = json.Marshal(updateData)
	req, _ = http.NewRequest("PUT", fmt.Sprintf("/api/appointments/%d", appointmentID), bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+customerToken)

	w = httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	// Step 6: Customer cancels appointment
	req, _ = http.NewRequest("DELETE", fmt.Sprintf("/api/appointments/%d", appointmentID), nil)
	req.Header.Set("Authorization", "Bearer "+customerToken)

	w = httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	// Verify appointment is deleted
	var count int64
	db.Model(&models.Appointment{}).Count(&count)
	assert.Equal(t, int64(0), count)
}

// =============================================================================
// RBAC INTEGRATION TESTS
// =============================================================================

func TestIntegration_RBACEnforcement(t *testing.T) {
	router, db := setupIntegrationTest(t)

	admin := utils.CreateTestAdmin(db)
	barber := utils.CreateTestBarber(db)
	customer := utils.CreateTestCustomer(db)

	adminToken := utils.GenerateTestToken(admin)
	barberToken := utils.GenerateTestToken(barber)
	customerToken := utils.GenerateTestToken(customer)

	// Create a service for testing
	service := utils.CreateTestService(db)

	// Test: Only admin can create services
	serviceData := map[string]interface{}{
		"name":        "New Service",
		"description": "Description",
		"price":       50.00,
		"duration":    30,
	}
	jsonData, _ := json.Marshal(serviceData)

	tests := []struct {
		name           string
		token          string
		expectedStatus int
	}{
		{"Admin can create service", adminToken, http.StatusCreated},
		{"Barber cannot create service", barberToken, http.StatusForbidden},
		{"Customer cannot create service", customerToken, http.StatusForbidden},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			req, _ := http.NewRequest("POST", "/api/services", bytes.NewBuffer(jsonData))
			req.Header.Set("Content-Type", "application/json")
			req.Header.Set("Authorization", "Bearer "+tt.token)

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, tt.expectedStatus, w.Code)
		})
	}

	// Test: Only admin can delete services
	t.Run("Only admin can delete service", func(t *testing.T) {
		// Barber tries to delete
		req, _ := http.NewRequest("DELETE", fmt.Sprintf("/api/services/%d", service.ID), nil)
		req.Header.Set("Authorization", "Bearer "+barberToken)

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		assert.Equal(t, http.StatusForbidden, w.Code)

		// Customer tries to delete
		req, _ = http.NewRequest("DELETE", fmt.Sprintf("/api/services/%d", service.ID), nil)
		req.Header.Set("Authorization", "Bearer "+customerToken)

		w = httptest.NewRecorder()
		router.ServeHTTP(w, req)

		assert.Equal(t, http.StatusForbidden, w.Code)

		// Admin can delete
		req, _ = http.NewRequest("DELETE", fmt.Sprintf("/api/services/%d", service.ID), nil)
		req.Header.Set("Authorization", "Bearer "+adminToken)

		w = httptest.NewRecorder()
		router.ServeHTTP(w, req)

		assert.Equal(t, http.StatusNoContent, w.Code)
	})
}

func TestIntegration_AppointmentOwnership(t *testing.T) {
	router, db := setupIntegrationTest(t)

	customer1 := utils.CreateTestUserWithDetails(db, "customer", "Customer 1", "customer1@test.com", "pass123")
	customer2 := utils.CreateTestUserWithDetails(db, "customer", "Customer 2", "customer2@test.com", "pass123")
	admin := utils.CreateTestAdmin(db)

	service := utils.CreateTestService(db)
	appointment := utils.CreateTestAppointment(db, customer1, service)

	customer1Token := utils.GenerateTestToken(customer1)
	customer2Token := utils.GenerateTestToken(customer2)
	adminToken := utils.GenerateTestToken(admin)

	// Test: Customer can only see their own appointments
	t.Run("Customer sees only own appointments", func(t *testing.T) {
		req, _ := http.NewRequest("GET", "/api/appointments", nil)
		req.Header.Set("Authorization", "Bearer "+customer2Token)

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		assert.Equal(t, http.StatusOK, w.Code)

		var response utils.PaginationResponse
		json.Unmarshal(w.Body.Bytes(), &response)

		appointments := response.Data.([]interface{})
		assert.Len(t, appointments, 0) // Customer2 has no appointments
	})

	// Test: Customer cannot delete other's appointments
	t.Run("Customer cannot delete others appointment", func(t *testing.T) {
		req, _ := http.NewRequest("DELETE", fmt.Sprintf("/api/appointments/%d", appointment.ID), nil)
		req.Header.Set("Authorization", "Bearer "+customer2Token)

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		assert.Equal(t, http.StatusForbidden, w.Code)
	})

	// Test: Admin can see all appointments
	t.Run("Admin sees all appointments", func(t *testing.T) {
		req, _ := http.NewRequest("GET", "/api/appointments", nil)
		req.Header.Set("Authorization", "Bearer "+adminToken)

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		assert.Equal(t, http.StatusOK, w.Code)

		var response utils.PaginationResponse
		json.Unmarshal(w.Body.Bytes(), &response)

		appointments := response.Data.([]interface{})
		assert.Len(t, appointments, 1)
	})

	// Test: Owner can delete their appointment
	t.Run("Owner can delete own appointment", func(t *testing.T) {
		req, _ := http.NewRequest("DELETE", fmt.Sprintf("/api/appointments/%d", appointment.ID), nil)
		req.Header.Set("Authorization", "Bearer "+customer1Token)

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		assert.Equal(t, http.StatusOK, w.Code)
	})
}

// =============================================================================
// ERROR HANDLING TESTS
// =============================================================================

func TestIntegration_UnauthorizedAccess(t *testing.T) {
	router, _ := setupIntegrationTest(t)

	protectedEndpoints := []struct {
		method string
		path   string
	}{
		{"GET", "/api/appointments"},
		{"POST", "/api/appointments"},
		{"PUT", "/api/appointments/1"},
		{"DELETE", "/api/appointments/1"},
		{"POST", "/api/services"},
		{"PUT", "/api/services/1"},
		{"DELETE", "/api/services/1"},
	}

	for _, endpoint := range protectedEndpoints {
		t.Run(fmt.Sprintf("%s %s without auth", endpoint.method, endpoint.path), func(t *testing.T) {
			req, _ := http.NewRequest(endpoint.method, endpoint.path, nil)

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusUnauthorized, w.Code)
		})
	}
}

func TestIntegration_InvalidTokenAccess(t *testing.T) {
	router, _ := setupIntegrationTest(t)

	req, _ := http.NewRequest("GET", "/api/appointments", nil)
	req.Header.Set("Authorization", "Bearer invalid.token.here")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)
}

func TestIntegration_ExpiredTokenAccess(t *testing.T) {
	router, db := setupIntegrationTest(t)

	user := utils.CreateTestCustomer(db)
	expiredToken := utils.GenerateExpiredTestToken(user.ID, user.Role)

	req, _ := http.NewRequest("GET", "/api/appointments", nil)
	req.Header.Set("Authorization", "Bearer "+expiredToken)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)
}

// =============================================================================
// PAGINATION TESTS
// =============================================================================

func TestIntegration_ServicesPagination(t *testing.T) {
	router, db := setupIntegrationTest(t)

	// Create 25 services
	for i := 0; i < 25; i++ {
		utils.CreateTestServiceWithDetails(db, fmt.Sprintf("Service %d", i), "Description", float64(20+i), 30)
	}

	// Test default pagination
	req, _ := http.NewRequest("GET", "/api/services", nil)
	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response utils.PaginationResponse
	json.Unmarshal(w.Body.Bytes(), &response)

	services := response.Data.([]interface{})
	assert.Len(t, services, 10) // Default page size
	assert.Equal(t, int64(25), response.Pagination.Total)
	assert.Equal(t, 3, response.Pagination.TotalPages)

	// Test custom pagination
	req, _ = http.NewRequest("GET", "/api/services?page=2&page_size=5", nil)
	w = httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	json.Unmarshal(w.Body.Bytes(), &response)
	services = response.Data.([]interface{})
	assert.Len(t, services, 5)
	assert.Equal(t, 2, response.Pagination.Page)
	assert.Equal(t, 5, response.Pagination.PageSize)
}

// =============================================================================
// PUBLIC ENDPOINT TESTS
// =============================================================================

func TestIntegration_PublicEndpoints(t *testing.T) {
	router, db := setupIntegrationTest(t)

	// Create test services
	utils.CreateTestService(db)
	utils.CreateTestService(db)

	// Services list is public
	t.Run("Services list is public", func(t *testing.T) {
		req, _ := http.NewRequest("GET", "/api/services", nil)
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		assert.Equal(t, http.StatusOK, w.Code)

		var response utils.PaginationResponse
		json.Unmarshal(w.Body.Bytes(), &response)

		services := response.Data.([]interface{})
		assert.Len(t, services, 2)
	})

	// Service detail is public
	t.Run("Service detail is public", func(t *testing.T) {
		var service models.Service
		db.First(&service)

		req, _ := http.NewRequest("GET", fmt.Sprintf("/api/services/%d", service.ID), nil)
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		assert.Equal(t, http.StatusOK, w.Code)
	})

	// Auth endpoints are public
	publicEndpoints := []struct {
		method string
		path   string
	}{
		{"POST", "/api/auth/login"},
		{"POST", "/api/auth/signup"},
		{"POST", "/api/auth/forgot-password"},
	}

	for _, endpoint := range publicEndpoints {
		t.Run(fmt.Sprintf("%s %s is public", endpoint.method, endpoint.path), func(t *testing.T) {
			// Just verify endpoint is accessible (will return validation error, not auth error)
			req, _ := http.NewRequest(endpoint.method, endpoint.path, bytes.NewBuffer([]byte("{}")))
			req.Header.Set("Content-Type", "application/json")

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			// Should get validation error (400), not auth error (401)
			assert.NotEqual(t, http.StatusUnauthorized, w.Code)
		})
	}
}
