package controllers

import (
	"net/http"
	"strconv"

	"barbergo/api/config"
	"barbergo/api/models"
	"barbergo/api/utils"

	"github.com/gin-gonic/gin"
)

// CreateBarber creates a new barber profile (Admin only)
func CreateBarber(c *gin.Context) {
	var input struct {
		UserID      uint     `json:"user_id" binding:"required"`
		Specialties []string `json:"specialties"`
		Bio         string   `json:"bio"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// Check if user exists and is a barber
	var user models.User
	if err := config.DB.First(&user, input.UserID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Usuário não encontrado"})
		return
	}

	if user.Role != "barber" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Usuário não é um barbeiro"})
		return
	}

	barber := models.Barber{
		UserID:   input.UserID,
		Bio:      input.Bio,
		IsActive: true,
	}
	barber.SetSpecialtiesArray(input.Specialties)

	if err := config.DB.Create(&barber).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Erro ao criar barbeiro"})
		return
	}

	// Create default work schedule
	schedules := models.DefaultWorkSchedule(barber.ID)
	config.DB.Create(&schedules)

	config.DB.Preload("User").Preload("WorkSchedules").First(&barber, barber.ID)
	c.JSON(http.StatusCreated, barber.ToResponse())
}

// GetBarbers returns all active barbers
func GetBarbers(c *gin.Context) {
	var barbers []models.Barber
	page, pageSize := utils.GetPaginationParams(c)

	var total int64
	query := config.DB.Model(&models.Barber{}).Where("is_active = ?", true)
	query.Count(&total)

	if err := query.Preload("User").Preload("WorkSchedules").
		Scopes(utils.Paginate(page, pageSize)).
		Find(&barbers).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Erro ao buscar barbeiros"})
		return
	}

	responses := make([]models.BarberResponse, len(barbers))
	for i, b := range barbers {
		responses[i] = b.ToResponse()
	}

	c.JSON(http.StatusOK, utils.CreatePaginatedResponse(responses, total, page, pageSize))
}

// GetBarber returns a specific barber
func GetBarber(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 32)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "ID inválido"})
		return
	}

	var barber models.Barber
	if err := config.DB.Preload("User").Preload("WorkSchedules").First(&barber, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Barbeiro não encontrado"})
		return
	}

	c.JSON(http.StatusOK, barber.ToResponse())
}

// UpdateBarber updates a barber profile
func UpdateBarber(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 32)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "ID inválido"})
		return
	}

	var barber models.Barber
	if err := config.DB.First(&barber, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Barbeiro não encontrado"})
		return
	}

	var input struct {
		Specialties  []string `json:"specialties"`
		Bio          string   `json:"bio"`
		ProfileImage string   `json:"profile_image"`
		IsActive     *bool    `json:"is_active"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	if input.Specialties != nil {
		barber.SetSpecialtiesArray(input.Specialties)
	}
	if input.Bio != "" {
		barber.Bio = input.Bio
	}
	if input.ProfileImage != "" {
		barber.ProfileImage = input.ProfileImage
	}
	if input.IsActive != nil {
		barber.IsActive = *input.IsActive
	}

	config.DB.Save(&barber)
	config.DB.Preload("User").Preload("WorkSchedules").First(&barber, barber.ID)
	c.JSON(http.StatusOK, barber.ToResponse())
}

// DeleteBarber deactivates a barber (soft delete)
func DeleteBarber(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 32)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "ID inválido"})
		return
	}

	var barber models.Barber
	if err := config.DB.First(&barber, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Barbeiro não encontrado"})
		return
	}

	barber.IsActive = false
	config.DB.Save(&barber)

	c.JSON(http.StatusOK, gin.H{"message": "Barbeiro desativado com sucesso"})
}

// GetBarberAvailability returns available time slots for a barber on a date
func GetBarberAvailability(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 32)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "ID inválido"})
		return
	}

	date := c.Query("date") // Expected format: 2024-01-15
	if date == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Data é obrigatória (formato: YYYY-MM-DD)"})
		return
	}

	var barber models.Barber
	if err := config.DB.Preload("WorkSchedules").First(&barber, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Barbeiro não encontrado"})
		return
	}

	// Parse date and get day of week
	// Return available slots based on work schedule and existing appointments
	c.JSON(http.StatusOK, gin.H{
		"barber_id": barber.ID,
		"date":      date,
		"schedule":  barber.WorkSchedules,
	})
}

// UpdateBarberSchedule updates the work schedule for a barber
func UpdateBarberSchedule(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 32)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "ID inválido"})
		return
	}

	var barber models.Barber
	if err := config.DB.First(&barber, id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Barbeiro não encontrado"})
		return
	}

	var schedules []models.WorkSchedule
	if err := c.ShouldBindJSON(&schedules); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// Delete existing schedules
	config.DB.Where("barber_id = ?", barber.ID).Delete(&models.WorkSchedule{})

	// Create new schedules
	for i := range schedules {
		schedules[i].BarberID = barber.ID
	}
	config.DB.Create(&schedules)

	c.JSON(http.StatusOK, gin.H{"message": "Horários atualizados", "schedules": schedules})
}
