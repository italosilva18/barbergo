package controllers

import (
	"net/http"
	"strconv"

	"barbergo/api/config"
	"barbergo/api/models"
	"barbergo/api/utils"

	"github.com/gin-gonic/gin"
)

// GetNotifications returns paginated notifications for current user
func GetNotifications(c *gin.Context) {
	userID, _ := c.Get("userID")
	page, pageSize := utils.GetPaginationParams(c)

	var notifications []models.Notification
	var total int64

	query := config.DB.Model(&models.Notification{}).Where("user_id = ?", userID)
	query.Count(&total)

	if err := query.Order("created_at DESC").
		Scopes(utils.Paginate(page, pageSize)).
		Find(&notifications).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Erro ao buscar notificações"})
		return
	}

	responses := make([]models.NotificationResponse, len(notifications))
	for i, n := range notifications {
		responses[i] = n.ToResponse()
	}

	c.JSON(http.StatusOK, utils.CreatePaginatedResponse(responses, total, page, pageSize))
}

// GetUnreadCount returns count of unread notifications
func GetUnreadCount(c *gin.Context) {
	userID, _ := c.Get("userID")

	var count int64
	config.DB.Model(&models.Notification{}).
		Where("user_id = ? AND is_read = ?", userID, false).
		Count(&count)

	c.JSON(http.StatusOK, gin.H{"unread_count": count})
}

// MarkAsRead marks a notification as read
func MarkAsRead(c *gin.Context) {
	userID, _ := c.Get("userID")
	id, err := strconv.ParseUint(c.Param("id"), 10, 32)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "ID inválido"})
		return
	}

	var notification models.Notification
	if err := config.DB.Where("id = ? AND user_id = ?", id, userID).First(&notification).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Notificação não encontrada"})
		return
	}

	notification.MarkAsRead()
	config.DB.Save(&notification)

	c.JSON(http.StatusOK, notification.ToResponse())
}

// MarkAllAsRead marks all notifications as read
func MarkAllAsRead(c *gin.Context) {
	userID, _ := c.Get("userID")

	result := config.DB.Model(&models.Notification{}).
		Where("user_id = ? AND is_read = ?", userID, false).
		Updates(map[string]interface{}{"is_read": true, "read_at": config.DB.NowFunc()})

	c.JSON(http.StatusOK, gin.H{
		"message": "Todas notificações marcadas como lidas",
		"count":   result.RowsAffected,
	})
}

// DeleteNotification deletes a notification
func DeleteNotification(c *gin.Context) {
	userID, _ := c.Get("userID")
	id, err := strconv.ParseUint(c.Param("id"), 10, 32)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "ID inválido"})
		return
	}

	result := config.DB.Where("id = ? AND user_id = ?", id, userID).Delete(&models.Notification{})
	if result.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Notificação não encontrada"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "Notificação deletada"})
}

// CreateNotification creates a notification (internal use)
func CreateNotification(userID uint, title, message, notifType string, relatedID *uint, relatedType *string) error {
	notification := models.Notification{
		UserID:      userID,
		Title:       title,
		Message:     message,
		Type:        notifType,
		RelatedID:   relatedID,
		RelatedType: relatedType,
	}
	return config.DB.Create(&notification).Error
}
