package controllers

import (
	"barbergo/api/config"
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

// Test setup helpers for appointment tests
func setupAppointmentTestEnvironment(t *testing.T) *gorm.DB {
	db := utils.SetupTestEnvironment()
	t.Cleanup(func() {
		utils.CleanupTestDB(db)
	})
	return db
}

func setupAppointmentTestRouter() *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	return router
}

// Helper to create authenticated request
func createAuthenticatedRequest(method, url string, body []byte, token string) *http.Request {
	req, _ := http.NewRequest(method, url, bytes.NewBuffer(body))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+token)
	return req
}

// =============================================================================
// GET APPOINTMENTS TESTS
// =============================================================================

func TestGetAppointments_AsAdmin(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	// Setup route with auth middleware
	router.GET("/appointments", middleware.AuthMiddleware(), GetAppointments)

	// Create test users
	admin := utils.CreateTestAdmin(db)
	customer1 := utils.CreateTestUserWithDetails(db, "customer", "Customer 1", "customer1@example.com", "pass123")
	customer2 := utils.CreateTestUserWithDetails(db, "customer", "Customer 2", "customer2@example.com", "pass123")

	// Create test service
	service := utils.CreateTestService(db)

	// Create appointments for different users
	utils.CreateTestAppointment(db, customer1, service)
	utils.CreateTestAppointment(db, customer2, service)
	utils.CreateTestAppointment(db, customer1, service)

	// Admin should see all appointments
	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("GET", "/appointments", nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response utils.PaginationResponse
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	// Admin should see all 3 appointments
	appointments := response.Data.([]interface{})
	assert.Len(t, appointments, 3)
	assert.Equal(t, int64(3), response.Pagination.Total)
}

func TestGetAppointments_AsBarber(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.GET("/appointments", middleware.AuthMiddleware(), GetAppointments)

	// Create test users
	barber := utils.CreateTestBarber(db)
	customer1 := utils.CreateTestUserWithDetails(db, "customer", "Customer 1", "customer1@example.com", "pass123")
	customer2 := utils.CreateTestUserWithDetails(db, "customer", "Customer 2", "customer2@example.com", "pass123")

	// Create test service
	service := utils.CreateTestService(db)

	// Create appointments for different users
	utils.CreateTestAppointment(db, customer1, service)
	utils.CreateTestAppointment(db, customer2, service)

	// Barber should see all appointments
	token := utils.GenerateTestToken(barber)
	req := createAuthenticatedRequest("GET", "/appointments", nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response utils.PaginationResponse
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	appointments := response.Data.([]interface{})
	assert.Len(t, appointments, 2)
}

func TestGetAppointments_AsCustomer(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.GET("/appointments", middleware.AuthMiddleware(), GetAppointments)

	// Create test users
	customer1 := utils.CreateTestUserWithDetails(db, "customer", "Customer 1", "customer1@example.com", "pass123")
	customer2 := utils.CreateTestUserWithDetails(db, "customer", "Customer 2", "customer2@example.com", "pass123")

	// Create test service
	service := utils.CreateTestService(db)

	// Create appointments for different users
	utils.CreateTestAppointment(db, customer1, service)
	utils.CreateTestAppointment(db, customer1, service)
	utils.CreateTestAppointment(db, customer2, service)

	// Customer should only see their own appointments
	token := utils.GenerateTestToken(customer1)
	req := createAuthenticatedRequest("GET", "/appointments", nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response utils.PaginationResponse
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	// Customer1 should only see their 2 appointments
	appointments := response.Data.([]interface{})
	assert.Len(t, appointments, 2)
	assert.Equal(t, int64(2), response.Pagination.Total)
}

func TestGetAppointments_Pagination(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.GET("/appointments", middleware.AuthMiddleware(), GetAppointments)

	// Create admin and service
	admin := utils.CreateTestAdmin(db)
	service := utils.CreateTestService(db)

	// Create 15 appointments
	for i := 0; i < 15; i++ {
		customer := utils.CreateTestUserWithDetails(db, "customer", fmt.Sprintf("Customer %d", i), fmt.Sprintf("customer%d@example.com", i), "pass123")
		utils.CreateTestAppointment(db, customer, service)
	}

	// Get first page (default page_size = 10)
	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("GET", "/appointments?page=1&page_size=5", nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response utils.PaginationResponse
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	appointments := response.Data.([]interface{})
	assert.Len(t, appointments, 5)
	assert.Equal(t, int64(15), response.Pagination.Total)
	assert.Equal(t, 3, response.Pagination.TotalPages)
}

func TestGetAppointments_Unauthenticated(t *testing.T) {
	setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.GET("/appointments", middleware.AuthMiddleware(), GetAppointments)

	req, _ := http.NewRequest("GET", "/appointments", nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)
}

// =============================================================================
// CREATE APPOINTMENT TESTS
// =============================================================================

func TestCreateAppointment_Success(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.POST("/appointments", middleware.AuthMiddleware(), CreateAppointment)

	customer := utils.CreateTestCustomer(db)
	service := utils.CreateTestService(db)

	appointmentTime := time.Now().Add(24 * time.Hour).Truncate(time.Second)
	input := CreateAppointmentInput{
		ServiceID: service.ID,
		DateTime:  appointmentTime,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(customer)
	req := createAuthenticatedRequest("POST", "/appointments", jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusCreated, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Appointment created successfully", response["message"])
	assert.NotNil(t, response["appointment"])

	// Verify appointment was created in database
	var count int64
	db.Model(&models.Appointment{}).Count(&count)
	assert.Equal(t, int64(1), count)

	// Verify appointment details
	var appointment models.Appointment
	db.First(&appointment)
	assert.Equal(t, customer.ID, appointment.UserID)
	assert.Equal(t, service.ID, appointment.ServiceID)
}

func TestCreateAppointment_InvalidData(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.POST("/appointments", middleware.AuthMiddleware(), CreateAppointment)

	customer := utils.CreateTestCustomer(db)
	token := utils.GenerateTestToken(customer)

	tests := []struct {
		name        string
		requestBody map[string]interface{}
	}{
		{
			name: "Missing service_id",
			requestBody: map[string]interface{}{
				"date_time": time.Now().Add(24 * time.Hour).Format(time.RFC3339),
			},
		},
		{
			name: "Missing date_time",
			requestBody: map[string]interface{}{
				"service_id": 1,
			},
		},
		{
			name:        "Empty body",
			requestBody: map[string]interface{}{},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			jsonData, _ := json.Marshal(tt.requestBody)
			req := createAuthenticatedRequest("POST", "/appointments", jsonData, token)

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusBadRequest, w.Code)
		})
	}
}

func TestCreateAppointment_Unauthenticated(t *testing.T) {
	setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.POST("/appointments", middleware.AuthMiddleware(), CreateAppointment)

	input := CreateAppointmentInput{
		ServiceID: 1,
		DateTime:  time.Now().Add(24 * time.Hour),
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/appointments", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)
}

// =============================================================================
// UPDATE APPOINTMENT TESTS
// =============================================================================

func TestUpdateAppointment_AsOwner(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.PUT("/appointments/:id", middleware.AuthMiddleware(), UpdateAppointment)

	customer := utils.CreateTestCustomer(db)
	service := utils.CreateTestService(db)
	appointment := utils.CreateTestAppointment(db, customer, service)

	// Create new service to update to
	newService := utils.CreateTestServiceWithDetails(db, "New Service", "New description", 75.00, 45)

	newTime := time.Now().Add(48 * time.Hour).Truncate(time.Second)
	input := UpdateAppointmentInput{
		ServiceID: newService.ID,
		DateTime:  newTime,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(customer)
	req := createAuthenticatedRequest("PUT", fmt.Sprintf("/appointments/%d", appointment.ID), jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Appointment updated successfully", response["message"])

	// Verify appointment was updated
	var updatedAppointment models.Appointment
	db.First(&updatedAppointment, appointment.ID)
	assert.Equal(t, newService.ID, updatedAppointment.ServiceID)
}

func TestUpdateAppointment_AsOther_Forbidden(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.PUT("/appointments/:id", middleware.AuthMiddleware(), UpdateAppointment)

	// Create owner and another customer
	owner := utils.CreateTestUserWithDetails(db, "customer", "Owner", "owner@example.com", "pass123")
	otherCustomer := utils.CreateTestUserWithDetails(db, "customer", "Other", "other@example.com", "pass123")

	service := utils.CreateTestService(db)
	appointment := utils.CreateTestAppointment(db, owner, service)

	input := UpdateAppointmentInput{
		ServiceID: service.ID,
		DateTime:  time.Now().Add(48 * time.Hour),
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(otherCustomer) // Not the owner
	req := createAuthenticatedRequest("PUT", fmt.Sprintf("/appointments/%d", appointment.ID), jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusForbidden, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Unauthorized to update this appointment", response["error"])
}

func TestUpdateAppointment_AsAdmin(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.PUT("/appointments/:id", middleware.AuthMiddleware(), UpdateAppointment)

	admin := utils.CreateTestAdmin(db)
	customer := utils.CreateTestCustomer(db)
	service := utils.CreateTestService(db)
	newService := utils.CreateTestServiceWithDetails(db, "New Service", "Desc", 100.00, 60)
	appointment := utils.CreateTestAppointment(db, customer, service)

	input := UpdateAppointmentInput{
		ServiceID: newService.ID,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("PUT", fmt.Sprintf("/appointments/%d", appointment.ID), jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	// Admin should be able to update any appointment
	assert.Equal(t, http.StatusOK, w.Code)
}

func TestUpdateAppointment_AsBarber(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.PUT("/appointments/:id", middleware.AuthMiddleware(), UpdateAppointment)

	barber := utils.CreateTestBarber(db)
	customer := utils.CreateTestCustomer(db)
	service := utils.CreateTestService(db)
	newService := utils.CreateTestServiceWithDetails(db, "New Service", "Desc", 100.00, 60)
	appointment := utils.CreateTestAppointment(db, customer, service)

	input := UpdateAppointmentInput{
		ServiceID: newService.ID,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(barber)
	req := createAuthenticatedRequest("PUT", fmt.Sprintf("/appointments/%d", appointment.ID), jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	// Barber should be able to update any appointment
	assert.Equal(t, http.StatusOK, w.Code)
}

func TestUpdateAppointment_NotFound(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.PUT("/appointments/:id", middleware.AuthMiddleware(), UpdateAppointment)

	admin := utils.CreateTestAdmin(db)

	input := UpdateAppointmentInput{
		ServiceID: 1,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("PUT", "/appointments/99999", jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusNotFound, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Appointment not found", response["error"])
}

func TestUpdateAppointment_PartialUpdate(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.PUT("/appointments/:id", middleware.AuthMiddleware(), UpdateAppointment)

	customer := utils.CreateTestCustomer(db)
	service := utils.CreateTestService(db)
	originalTime := time.Now().Add(24 * time.Hour).Truncate(time.Second)
	appointment := utils.CreateTestAppointmentWithTime(db, customer, service, originalTime)

	// Only update service_id
	newService := utils.CreateTestServiceWithDetails(db, "New Service", "Desc", 100.00, 60)
	input := UpdateAppointmentInput{
		ServiceID: newService.ID,
		// DateTime not provided
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(customer)
	req := createAuthenticatedRequest("PUT", fmt.Sprintf("/appointments/%d", appointment.ID), jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	// Verify only service was updated
	var updatedAppointment models.Appointment
	db.First(&updatedAppointment, appointment.ID)
	assert.Equal(t, newService.ID, updatedAppointment.ServiceID)
	// DateTime should remain unchanged (checking within 1 second tolerance)
	assert.WithinDuration(t, originalTime, updatedAppointment.DateTime, time.Second)
}

// =============================================================================
// DELETE APPOINTMENT TESTS
// =============================================================================

func TestDeleteAppointment_Success(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.DELETE("/appointments/:id", middleware.AuthMiddleware(), DeleteAppointment)

	customer := utils.CreateTestCustomer(db)
	service := utils.CreateTestService(db)
	appointment := utils.CreateTestAppointment(db, customer, service)

	token := utils.GenerateTestToken(customer)
	req := createAuthenticatedRequest("DELETE", fmt.Sprintf("/appointments/%d", appointment.ID), nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Appointment deleted successfully", response["message"])

	// Verify appointment was deleted
	var count int64
	db.Model(&models.Appointment{}).Count(&count)
	assert.Equal(t, int64(0), count)
}

func TestDeleteAppointment_AsOther_Forbidden(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.DELETE("/appointments/:id", middleware.AuthMiddleware(), DeleteAppointment)

	owner := utils.CreateTestUserWithDetails(db, "customer", "Owner", "owner@example.com", "pass123")
	otherCustomer := utils.CreateTestUserWithDetails(db, "customer", "Other", "other@example.com", "pass123")

	service := utils.CreateTestService(db)
	appointment := utils.CreateTestAppointment(db, owner, service)

	token := utils.GenerateTestToken(otherCustomer) // Not the owner
	req := createAuthenticatedRequest("DELETE", fmt.Sprintf("/appointments/%d", appointment.ID), nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusForbidden, w.Code)

	// Verify appointment was NOT deleted
	var count int64
	db.Model(&models.Appointment{}).Count(&count)
	assert.Equal(t, int64(1), count)
}

func TestDeleteAppointment_AsAdmin(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.DELETE("/appointments/:id", middleware.AuthMiddleware(), DeleteAppointment)

	admin := utils.CreateTestAdmin(db)
	customer := utils.CreateTestCustomer(db)
	service := utils.CreateTestService(db)
	appointment := utils.CreateTestAppointment(db, customer, service)

	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("DELETE", fmt.Sprintf("/appointments/%d", appointment.ID), nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	// Admin should be able to delete any appointment
	assert.Equal(t, http.StatusOK, w.Code)

	// Verify appointment was deleted
	var count int64
	db.Model(&models.Appointment{}).Count(&count)
	assert.Equal(t, int64(0), count)
}

func TestDeleteAppointment_AsBarber(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.DELETE("/appointments/:id", middleware.AuthMiddleware(), DeleteAppointment)

	barber := utils.CreateTestBarber(db)
	customer := utils.CreateTestCustomer(db)
	service := utils.CreateTestService(db)
	appointment := utils.CreateTestAppointment(db, customer, service)

	token := utils.GenerateTestToken(barber)
	req := createAuthenticatedRequest("DELETE", fmt.Sprintf("/appointments/%d", appointment.ID), nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	// Barber should be able to delete any appointment
	assert.Equal(t, http.StatusOK, w.Code)
}

func TestDeleteAppointment_NotFound(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.DELETE("/appointments/:id", middleware.AuthMiddleware(), DeleteAppointment)

	admin := utils.CreateTestAdmin(db)

	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("DELETE", "/appointments/99999", nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusNotFound, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Appointment not found", response["error"])
}

func TestDeleteAppointment_Unauthenticated(t *testing.T) {
	setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.DELETE("/appointments/:id", middleware.AuthMiddleware(), DeleteAppointment)

	req, _ := http.NewRequest("DELETE", "/appointments/1", nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)
}

// =============================================================================
// EDGE CASES
// =============================================================================

func TestGetAppointments_EmptyResult(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.GET("/appointments", middleware.AuthMiddleware(), GetAppointments)

	customer := utils.CreateTestCustomer(db)

	token := utils.GenerateTestToken(customer)
	req := createAuthenticatedRequest("GET", "/appointments", nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response utils.PaginationResponse
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	appointments := response.Data.([]interface{})
	assert.Len(t, appointments, 0)
	assert.Equal(t, int64(0), response.Pagination.Total)
}

func TestCreateAppointment_MalformedJSON(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.POST("/appointments", middleware.AuthMiddleware(), CreateAppointment)

	customer := utils.CreateTestCustomer(db)

	token := utils.GenerateTestToken(customer)
	req := createAuthenticatedRequest("POST", "/appointments", []byte("invalid json"), token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusBadRequest, w.Code)
}

func TestGetAppointments_WithServicePreload(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.GET("/appointments", middleware.AuthMiddleware(), GetAppointments)

	customer := utils.CreateTestCustomer(db)
	service := utils.CreateTestServiceWithDetails(db, "Haircut", "Standard haircut", 25.00, 30)
	utils.CreateTestAppointment(db, customer, service)

	token := utils.GenerateTestToken(customer)
	req := createAuthenticatedRequest("GET", "/appointments", nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response utils.PaginationResponse
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	appointments := response.Data.([]interface{})
	assert.Len(t, appointments, 1)

	// Verify service is preloaded
	appt := appointments[0].(map[string]interface{})
	serviceData := appt["service"].(map[string]interface{})
	assert.Equal(t, "Haircut", serviceData["name"])
	assert.Equal(t, float64(25.00), serviceData["price"])
}

func TestUpdateAppointment_InvalidID(t *testing.T) {
	db := setupAppointmentTestEnvironment(t)
	router := setupAppointmentTestRouter()

	router.PUT("/appointments/:id", middleware.AuthMiddleware(), UpdateAppointment)

	admin := utils.CreateTestAdmin(db)

	input := UpdateAppointmentInput{
		ServiceID: 1,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("PUT", "/appointments/invalid", jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusNotFound, w.Code)
}
