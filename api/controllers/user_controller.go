package controllers

import (
	"barbergo/api/config"
	"barbergo/api/models"
	"net/http"

	"github.com/gin-gonic/gin"
)

type UpdateRoleRequest struct {
	Role string `json:"role" binding:"required,oneof=admin barber customer"`
}

// UpdateUserRole updates a user's role (admin only)
func UpdateUserRole(c *gin.Context) {
	// Get user ID from URL parameter
	userID := c.Param("id")

	// Bind request body
	var req UpdateRoleRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request. Role must be 'admin', 'barber', or 'customer'"})
		return
	}

	// Find user
	var user models.User
	if err := config.DB.First(&user, userID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "User not found"})
		return
	}

	// Update role
	user.Role = req.Role
	if err := config.DB.Save(&user).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update user role"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message": "User role updated successfully",
		"user": gin.H{
			"id":    user.ID,
			"name":  user.Name,
			"email": user.Email,
			"role":  user.Role,
		},
	})
}
