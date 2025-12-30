package controllers

import (
	"net/http"
	"time"
	"barbergo/api/config"
	"barbergo/api/models"
	"barbergo/api/utils"

	"github.com/gin-gonic/gin"
)

type CreateAppointmentInput struct {
	ServiceID uint      `json:"service_id" binding:"required"`
	DateTime  time.Time `json:"date_time" binding:"required"`
}

type UpdateAppointmentInput struct {
	ServiceID uint      `json:"service_id"`
	DateTime  time.Time `json:"date_time"`
}

func CreateAppointment(c *gin.Context) {
	var input CreateAppointmentInput

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	userID, exists := c.Get("userID")
	if !exists {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "User not authenticated"})
		return
	}

	appointment := models.Appointment{
		UserID:    userID.(uint),
		ServiceID: input.ServiceID,
		DateTime:  input.DateTime,
	}

	if err := config.DB.Create(&appointment).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create appointment"})
		return
	}

	c.JSON(http.StatusCreated, gin.H{"message": "Appointment created successfully", "appointment": appointment})
}

func GetAppointments(c *gin.Context) {
	userID, exists := c.Get("userID")
	if !exists {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "User not authenticated"})
		return
	}

	role, roleExists := c.Get("role")
	if !roleExists {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "User role not found"})
		return
	}

	// Get pagination parameters
	paginationParams := utils.GetPaginationParams(c)

	var appointments []models.Appointment
	var total int64

	// Admin and Barber can see all appointments, customers only see their own
	query := config.DB.Model(&models.Appointment{})
	
	if role != "admin" && role != "barber" {
		query = query.Where("user_id = ?", userID)
	}

	// Count total records
	if err := query.Count(&total).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to count appointments"})
		return
	}

	// Fetch paginated data with preloaded Service
	if err := query.Scopes(utils.Paginate(paginationParams)).Preload("Service").Find(&appointments).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to fetch appointments"})
		return
	}

	// Create paginated response
	response := utils.CreatePaginatedResponse(appointments, paginationParams, total)
	c.JSON(http.StatusOK, response)
}

func UpdateAppointment(c *gin.Context) {
	id := c.Param("id")

	var appointment models.Appointment
	if err := config.DB.First(&appointment, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Appointment not found"})
		return
	}

	userID, exists := c.Get("userID")
	if !exists {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "User not authenticated"})
		return
	}

	role, roleExists := c.Get("role")
	if !roleExists {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "User role not found"})
		return
	}

	// Admin and Barber can update any appointment, customers only their own
	if role != "admin" && role != "barber" && appointment.UserID != userID.(uint) {
		c.JSON(http.StatusForbidden, gin.H{"error": "Unauthorized to update this appointment"})
		return
	}

	var input UpdateAppointmentInput
	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// Build updates map to only update provided fields
	updates := make(map[string]interface{})
	if input.ServiceID != 0 {
		updates["service_id"] = input.ServiceID
	}
	if !input.DateTime.IsZero() {
		updates["date_time"] = input.DateTime
	}

	if err := config.DB.Model(&appointment).Updates(updates).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update appointment"})
		return
	}

	// Reload appointment with service
	config.DB.Preload("Service").First(&appointment, id)

	c.JSON(http.StatusOK, gin.H{"message": "Appointment updated successfully", "appointment": appointment})
}

func DeleteAppointment(c *gin.Context) {
	id := c.Param("id")

	var appointment models.Appointment
	if err := config.DB.First(&appointment, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Appointment not found"})
		return
	}

	userID, exists := c.Get("userID")
	if !exists {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "User not authenticated"})
		return
	}

	role, roleExists := c.Get("role")
	if !roleExists {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "User role not found"})
		return
	}

	// Admin and Barber can delete any appointment, customers only their own
	if role != "admin" && role != "barber" && appointment.UserID != userID.(uint) {
		c.JSON(http.StatusForbidden, gin.H{"error": "Unauthorized to delete this appointment"})
		return
	}

	if err := config.DB.Delete(&appointment).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to delete appointment"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "Appointment deleted successfully"})
}
