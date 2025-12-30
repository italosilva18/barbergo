package models

import (
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"
)

// RefreshToken stores refresh tokens for JWT renewal
type RefreshToken struct {
	ID        uint      `gorm:"primaryKey" json:"id"`
	UserID    uint      `gorm:"not null;index" json:"user_id"`
	User      User      `gorm:"foreignKey:UserID;constraint:OnDelete:CASCADE" json:"-"`
	Token     string    `gorm:"uniqueIndex;not null" json:"token"`
	ExpiresAt time.Time `gorm:"not null;index" json:"expires_at"`
	Used      bool      `gorm:"default:false;index" json:"used"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

// BeforeCreate hook to generate UUID token
func (r *RefreshToken) BeforeCreate(tx *gorm.DB) error {
	if r.Token == "" {
		r.Token = uuid.New().String()
	}
	if r.ExpiresAt.IsZero() {
		// Default expiration: 7 days from now
		r.ExpiresAt = time.Now().Add(7 * 24 * time.Hour)
	}
	return nil
}

// IsValid checks if token is still valid (not used and not expired)
func (r *RefreshToken) IsValid() bool {
	return !r.Used && time.Now().Before(r.ExpiresAt)
}

// MarkAsUsed marks the token as used (one-time use)
func (r *RefreshToken) MarkAsUsed(tx *gorm.DB) error {
	r.Used = true
	return tx.Save(r).Error
}
