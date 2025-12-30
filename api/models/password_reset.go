package models

import (
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"
)

// PasswordResetToken stores temporary tokens for password reset
type PasswordResetToken struct {
	ID        uint      `gorm:"primaryKey" json:"id"`
	UserID    uint      `gorm:"not null;index" json:"user_id"`
	User      User      `gorm:"foreignKey:UserID;constraint:OnDelete:CASCADE" json:"-"`
	Token     string    `gorm:"uniqueIndex;not null" json:"token"`
	ExpiresAt time.Time `gorm:"not null;index" json:"expires_at"`
	Used      bool      `gorm:"default:false;index" json:"used"`
	CreatedAt time.Time `json:"created_at"`
}

// BeforeCreate hook to generate UUID token
func (p *PasswordResetToken) BeforeCreate(tx *gorm.DB) error {
	if p.Token == "" {
		p.Token = uuid.New().String()
	}
	if p.ExpiresAt.IsZero() {
		// Default expiration: 1 hour from now
		p.ExpiresAt = time.Now().Add(1 * time.Hour)
	}
	return nil
}

// IsValid checks if token is still valid (not used and not expired)
func (p *PasswordResetToken) IsValid() bool {
	return !p.Used && time.Now().Before(p.ExpiresAt)
}

// MarkAsUsed marks the token as used
func (p *PasswordResetToken) MarkAsUsed(tx *gorm.DB) error {
	p.Used = true
	return tx.Save(p).Error
}
