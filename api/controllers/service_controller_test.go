package controllers

import (
	"barbergo/api/middleware"
	"barbergo/api/models"
	"barbergo/api/utils"
	"bytes"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
	"gorm.io/gorm"
)

// Test setup helpers for service tests
func setupServiceTestEnvironment(t *testing.T) *gorm.DB {
	db := utils.SetupTestEnvironment()
	t.Cleanup(func() {
		utils.CleanupTestDB(db)
	})
	return db
}

func setupServiceTestRouter() *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	return router
}

// =============================================================================
// GET SERVICES TESTS
// =============================================================================

func TestGetServices_Success(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.GET("/services", GetServices)

	// Create test services
	utils.CreateTestServiceWithDetails(db, "Haircut", "Standard haircut", 25.00, 30)
	utils.CreateTestServiceWithDetails(db, "Beard Trim", "Beard trimming", 15.00, 15)
	utils.CreateTestServiceWithDetails(db, "Shave", "Clean shave", 20.00, 20)

	req, _ := http.NewRequest("GET", "/services", nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response utils.PaginationResponse
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	services := response.Data.([]interface{})
	assert.Len(t, services, 3)
	assert.Equal(t, int64(3), response.Pagination.Total)
}

func TestGetServices_Empty(t *testing.T) {
	setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.GET("/services", GetServices)

	req, _ := http.NewRequest("GET", "/services", nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response utils.PaginationResponse
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	services := response.Data.([]interface{})
	assert.Len(t, services, 0)
	assert.Equal(t, int64(0), response.Pagination.Total)
}

func TestGetServices_Pagination(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.GET("/services", GetServices)

	// Create 15 services
	for i := 0; i < 15; i++ {
		utils.CreateTestServiceWithDetails(db, fmt.Sprintf("Service %d", i), "Description", float64(20+i), 30)
	}

	// Test first page
	req, _ := http.NewRequest("GET", "/services?page=1&page_size=5", nil)
	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response utils.PaginationResponse
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	services := response.Data.([]interface{})
	assert.Len(t, services, 5)
	assert.Equal(t, int64(15), response.Pagination.Total)
	assert.Equal(t, 3, response.Pagination.TotalPages)
	assert.Equal(t, 1, response.Pagination.Page)
	assert.Equal(t, 5, response.Pagination.PageSize)

	// Test second page
	req, _ = http.NewRequest("GET", "/services?page=2&page_size=5", nil)
	w = httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	err = json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	services = response.Data.([]interface{})
	assert.Len(t, services, 5)
	assert.Equal(t, 2, response.Pagination.Page)
}

func TestGetServices_DefaultPagination(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.GET("/services", GetServices)

	// Create 15 services
	for i := 0; i < 15; i++ {
		utils.CreateTestServiceWithDetails(db, fmt.Sprintf("Service %d", i), "Description", float64(20+i), 30)
	}

	req, _ := http.NewRequest("GET", "/services", nil)
	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response utils.PaginationResponse
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	// Default page_size is 10
	services := response.Data.([]interface{})
	assert.Len(t, services, 10)
	assert.Equal(t, 1, response.Pagination.Page)
	assert.Equal(t, 10, response.Pagination.PageSize)
}

// =============================================================================
// GET SERVICE TESTS
// =============================================================================

func TestGetService_Success(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.GET("/services/:id", GetService)

	service := utils.CreateTestServiceWithDetails(db, "Premium Haircut", "Premium service", 50.00, 45)

	req, _ := http.NewRequest("GET", fmt.Sprintf("/services/%d", service.ID), nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	serviceData := response["service"].(map[string]interface{})
	assert.Equal(t, "Premium Haircut", serviceData["name"])
	assert.Equal(t, "Premium service", serviceData["description"])
	assert.Equal(t, float64(50.00), serviceData["price"])
	assert.Equal(t, float64(45), serviceData["duration"])
}

func TestGetService_NotFound(t *testing.T) {
	setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.GET("/services/:id", GetService)

	req, _ := http.NewRequest("GET", "/services/99999", nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusNotFound, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Service not found", response["error"])
}

func TestGetService_InvalidID(t *testing.T) {
	setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.GET("/services/:id", GetService)

	req, _ := http.NewRequest("GET", "/services/invalid", nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusNotFound, w.Code)
}

// =============================================================================
// CREATE SERVICE TESTS
// =============================================================================

func TestCreateService_AsAdmin(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.POST("/services", middleware.AuthMiddleware(), middleware.RequireAdmin(), CreateService)

	admin := utils.CreateTestAdmin(db)

	input := CreateServiceInput{
		Name:        "New Service",
		Description: "A new service description",
		Price:       35.00,
		Duration:    40,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("POST", "/services", jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusCreated, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Service created successfully", response["message"])
	assert.NotNil(t, response["service"])

	serviceData := response["service"].(map[string]interface{})
	assert.Equal(t, "New Service", serviceData["name"])
	assert.Equal(t, "A new service description", serviceData["description"])
	assert.Equal(t, float64(35.00), serviceData["price"])
	assert.Equal(t, float64(40), serviceData["duration"])

	// Verify service was created in database
	var count int64
	db.Model(&models.Service{}).Count(&count)
	assert.Equal(t, int64(1), count)
}

func TestCreateService_AsBarber_Forbidden(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.POST("/services", middleware.AuthMiddleware(), middleware.RequireAdmin(), CreateService)

	barber := utils.CreateTestBarber(db)

	input := CreateServiceInput{
		Name:        "New Service",
		Description: "Description",
		Price:       35.00,
		Duration:    40,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(barber)
	req := createAuthenticatedRequest("POST", "/services", jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusForbidden, w.Code)
}

func TestCreateService_AsCustomer_Forbidden(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.POST("/services", middleware.AuthMiddleware(), middleware.RequireAdmin(), CreateService)

	customer := utils.CreateTestCustomer(db)

	input := CreateServiceInput{
		Name:        "New Service",
		Description: "Description",
		Price:       35.00,
		Duration:    40,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(customer)
	req := createAuthenticatedRequest("POST", "/services", jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusForbidden, w.Code)
}

func TestCreateService_ValidationErrors(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.POST("/services", middleware.AuthMiddleware(), middleware.RequireAdmin(), CreateService)

	admin := utils.CreateTestAdmin(db)
	token := utils.GenerateTestToken(admin)

	tests := []struct {
		name        string
		requestBody map[string]interface{}
	}{
		{
			name: "Missing name",
			requestBody: map[string]interface{}{
				"description": "Description",
				"price":       35.00,
				"duration":    40,
			},
		},
		{
			name: "Missing price",
			requestBody: map[string]interface{}{
				"name":        "Service",
				"description": "Description",
				"duration":    40,
			},
		},
		{
			name: "Missing duration",
			requestBody: map[string]interface{}{
				"name":        "Service",
				"description": "Description",
				"price":       35.00,
			},
		},
		{
			name: "Zero price",
			requestBody: map[string]interface{}{
				"name":        "Service",
				"description": "Description",
				"price":       0,
				"duration":    40,
			},
		},
		{
			name: "Negative price",
			requestBody: map[string]interface{}{
				"name":        "Service",
				"description": "Description",
				"price":       -10,
				"duration":    40,
			},
		},
		{
			name: "Zero duration",
			requestBody: map[string]interface{}{
				"name":        "Service",
				"description": "Description",
				"price":       35.00,
				"duration":    0,
			},
		},
		{
			name: "Negative duration",
			requestBody: map[string]interface{}{
				"name":        "Service",
				"description": "Description",
				"price":       35.00,
				"duration":    -10,
			},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			jsonData, _ := json.Marshal(tt.requestBody)
			req := createAuthenticatedRequest("POST", "/services", jsonData, token)

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusBadRequest, w.Code)
		})
	}
}

func TestCreateService_Unauthenticated(t *testing.T) {
	setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.POST("/services", middleware.AuthMiddleware(), middleware.RequireAdmin(), CreateService)

	input := CreateServiceInput{
		Name:        "New Service",
		Description: "Description",
		Price:       35.00,
		Duration:    40,
	}

	jsonData, _ := json.Marshal(input)
	req, _ := http.NewRequest("POST", "/services", bytes.NewBuffer(jsonData))
	req.Header.Set("Content-Type", "application/json")

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)
}

func TestCreateService_OptionalDescription(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.POST("/services", middleware.AuthMiddleware(), middleware.RequireAdmin(), CreateService)

	admin := utils.CreateTestAdmin(db)

	input := CreateServiceInput{
		Name:     "Simple Service",
		Price:    20.00,
		Duration: 15,
		// Description is optional
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("POST", "/services", jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusCreated, w.Code)
}

// =============================================================================
// UPDATE SERVICE TESTS
// =============================================================================

func TestUpdateService_AsAdmin(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.PUT("/services/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), UpdateService)

	admin := utils.CreateTestAdmin(db)
	service := utils.CreateTestServiceWithDetails(db, "Old Name", "Old desc", 30.00, 30)

	input := CreateServiceInput{
		Name:        "Updated Name",
		Description: "Updated description",
		Price:       45.00,
		Duration:    45,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("PUT", fmt.Sprintf("/services/%d", service.ID), jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Service updated successfully", response["message"])

	// Verify service was updated
	var updatedService models.Service
	db.First(&updatedService, service.ID)
	assert.Equal(t, "Updated Name", updatedService.Name)
	assert.Equal(t, "Updated description", updatedService.Description)
	assert.Equal(t, 45.00, updatedService.Price)
	assert.Equal(t, 45, updatedService.Duration)
}

func TestUpdateService_NotFound(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.PUT("/services/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), UpdateService)

	admin := utils.CreateTestAdmin(db)

	input := CreateServiceInput{
		Name:        "Updated Name",
		Description: "Updated description",
		Price:       45.00,
		Duration:    45,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("PUT", "/services/99999", jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusNotFound, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Service not found", response["error"])
}

func TestUpdateService_AsBarber_Forbidden(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.PUT("/services/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), UpdateService)

	barber := utils.CreateTestBarber(db)
	service := utils.CreateTestService(db)

	input := CreateServiceInput{
		Name:        "Updated Name",
		Description: "Updated description",
		Price:       45.00,
		Duration:    45,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(barber)
	req := createAuthenticatedRequest("PUT", fmt.Sprintf("/services/%d", service.ID), jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusForbidden, w.Code)
}

func TestUpdateService_ValidationErrors(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.PUT("/services/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), UpdateService)

	admin := utils.CreateTestAdmin(db)
	service := utils.CreateTestService(db)
	token := utils.GenerateTestToken(admin)

	tests := []struct {
		name        string
		requestBody map[string]interface{}
	}{
		{
			name: "Zero price",
			requestBody: map[string]interface{}{
				"name":     "Service",
				"price":    0,
				"duration": 40,
			},
		},
		{
			name: "Zero duration",
			requestBody: map[string]interface{}{
				"name":     "Service",
				"price":    35.00,
				"duration": 0,
			},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			jsonData, _ := json.Marshal(tt.requestBody)
			req := createAuthenticatedRequest("PUT", fmt.Sprintf("/services/%d", service.ID), jsonData, token)

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			assert.Equal(t, http.StatusBadRequest, w.Code)
		})
	}
}

// =============================================================================
// DELETE SERVICE TESTS
// =============================================================================

func TestDeleteService_AsAdmin(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.DELETE("/services/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), DeleteService)

	admin := utils.CreateTestAdmin(db)
	service := utils.CreateTestService(db)

	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("DELETE", fmt.Sprintf("/services/%d", service.ID), nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusNoContent, w.Code)

	// Verify service was deleted (soft delete with GORM)
	var count int64
	db.Model(&models.Service{}).Count(&count)
	assert.Equal(t, int64(0), count)
}

func TestDeleteService_NotFound(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.DELETE("/services/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), DeleteService)

	admin := utils.CreateTestAdmin(db)

	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("DELETE", "/services/99999", nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusNotFound, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Service not found", response["error"])
}

func TestDeleteService_AsBarber_Forbidden(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.DELETE("/services/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), DeleteService)

	barber := utils.CreateTestBarber(db)
	service := utils.CreateTestService(db)

	token := utils.GenerateTestToken(barber)
	req := createAuthenticatedRequest("DELETE", fmt.Sprintf("/services/%d", service.ID), nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusForbidden, w.Code)

	// Verify service was NOT deleted
	var count int64
	db.Model(&models.Service{}).Count(&count)
	assert.Equal(t, int64(1), count)
}

func TestDeleteService_AsCustomer_Forbidden(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.DELETE("/services/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), DeleteService)

	customer := utils.CreateTestCustomer(db)
	service := utils.CreateTestService(db)

	token := utils.GenerateTestToken(customer)
	req := createAuthenticatedRequest("DELETE", fmt.Sprintf("/services/%d", service.ID), nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusForbidden, w.Code)
}

func TestDeleteService_Unauthenticated(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.DELETE("/services/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), DeleteService)

	service := utils.CreateTestService(db)

	req, _ := http.NewRequest("DELETE", fmt.Sprintf("/services/%d", service.ID), nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)
}

// =============================================================================
// EDGE CASES
// =============================================================================

func TestCreateService_MalformedJSON(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.POST("/services", middleware.AuthMiddleware(), middleware.RequireAdmin(), CreateService)

	admin := utils.CreateTestAdmin(db)

	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("POST", "/services", []byte("invalid json"), token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusBadRequest, w.Code)
}

func TestGetServices_MaxPageSize(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.GET("/services", GetServices)

	// Create more than max page size services
	for i := 0; i < 150; i++ {
		utils.CreateTestServiceWithDetails(db, fmt.Sprintf("Service %d", i), "Description", float64(20+i), 30)
	}

	// Request with page_size > 100 should be capped at 100
	req, _ := http.NewRequest("GET", "/services?page_size=200", nil)
	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code)

	var response utils.PaginationResponse
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)

	// Should return max 100 items (based on pagination implementation)
	services := response.Data.([]interface{})
	assert.LessOrEqual(t, len(services), 100)
}

func TestUpdateService_InvalidID(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.PUT("/services/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), UpdateService)

	admin := utils.CreateTestAdmin(db)

	input := CreateServiceInput{
		Name:        "Updated Name",
		Description: "Updated description",
		Price:       45.00,
		Duration:    45,
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("PUT", "/services/invalid", jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusNotFound, w.Code)
}

func TestDeleteService_InvalidID(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.DELETE("/services/:id", middleware.AuthMiddleware(), middleware.RequireAdmin(), DeleteService)

	admin := utils.CreateTestAdmin(db)

	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("DELETE", "/services/invalid", nil, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusNotFound, w.Code)
}

func TestCreateService_LargeValues(t *testing.T) {
	db := setupServiceTestEnvironment(t)
	router := setupServiceTestRouter()

	router.POST("/services", middleware.AuthMiddleware(), middleware.RequireAdmin(), CreateService)

	admin := utils.CreateTestAdmin(db)

	input := CreateServiceInput{
		Name:        "Premium Service",
		Description: "Very expensive service",
		Price:       9999.99,
		Duration:    480, // 8 hours
	}

	jsonData, _ := json.Marshal(input)
	token := utils.GenerateTestToken(admin)
	req := createAuthenticatedRequest("POST", "/services", jsonData, token)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusCreated, w.Code)

	// Verify values were stored correctly
	var service models.Service
	db.First(&service)
	assert.Equal(t, 9999.99, service.Price)
	assert.Equal(t, 480, service.Duration)
}
