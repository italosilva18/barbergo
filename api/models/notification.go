package models

import (
	"time"

	"gorm.io/gorm"
)

// Notification represents a user notification
type Notification struct {
	gorm.Model
	UserID      uint       `json:"user_id" gorm:"not null;index"`
	Title       string     `json:"title" gorm:"not null"`
	Message     string     `json:"message" gorm:"type:text"`
	Type        string     `json:"type" gorm:"default:'system'"` // appointment_reminder, appointment_confirmed, appointment_cancelled, system
	IsRead      bool       `json:"is_read" gorm:"default:false"`
	ReadAt      *time.Time `json:"read_at"`
	RelatedID   *uint      `json:"related_id"`
	RelatedType *string    `json:"related_type"` // appointment, service, etc
}

// MarkAsRead marks notification as read
func (n *Notification) MarkAsRead() {
	now := time.Now()
	n.IsRead = true
	n.ReadAt = &now
}

// NotificationResponse is the DTO for notifications
type NotificationResponse struct {
	ID          uint       `json:"id"`
	UserID      uint       `json:"user_id"`
	Title       string     `json:"title"`
	Message     string     `json:"message"`
	Type        string     `json:"type"`
	IsRead      bool       `json:"is_read"`
	ReadAt      *time.Time `json:"read_at,omitempty"`
	RelatedID   *uint      `json:"related_id,omitempty"`
	RelatedType *string    `json:"related_type,omitempty"`
	CreatedAt   time.Time  `json:"created_at"`
}

// ToResponse converts to DTO
func (n *Notification) ToResponse() NotificationResponse {
	return NotificationResponse{
		ID:          n.ID,
		UserID:      n.UserID,
		Title:       n.Title,
		Message:     n.Message,
		Type:        n.Type,
		IsRead:      n.IsRead,
		ReadAt:      n.ReadAt,
		RelatedID:   n.RelatedID,
		RelatedType: n.RelatedType,
		CreatedAt:   n.CreatedAt,
	}
}
