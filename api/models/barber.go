package models

import (
	"encoding/json"
	"time"

	"gorm.io/gorm"
)

// Barber represents a barber profile linked to a User
type Barber struct {
	gorm.Model
	UserID        uint           `json:"user_id" gorm:"uniqueIndex;not null"`
	User          *User          `json:"user,omitempty" gorm:"foreignKey:UserID"`
	Specialties   string         `json:"specialties" gorm:"type:text"`
	Bio           string         `json:"bio" gorm:"type:text"`
	ProfileImage  string         `json:"profile_image"`
	IsActive      bool           `json:"is_active" gorm:"default:true"`
	Rating        float64        `json:"rating" gorm:"default:0"`
	TotalRatings  int            `json:"total_ratings" gorm:"default:0"`
	WorkSchedules []WorkSchedule `json:"work_schedules,omitempty" gorm:"foreignKey:BarberID"`
}

// GetSpecialtiesArray returns specialties as string slice
func (b *Barber) GetSpecialtiesArray() []string {
	if b.Specialties == "" {
		return []string{}
	}
	var specialties []string
	json.Unmarshal([]byte(b.Specialties), &specialties)
	return specialties
}

// SetSpecialtiesArray sets specialties from string slice
func (b *Barber) SetSpecialtiesArray(specialties []string) {
	data, _ := json.Marshal(specialties)
	b.Specialties = string(data)
}

// IsAvailable checks if barber is available at a specific time
func (b *Barber) IsAvailable(dateTime time.Time) bool {
	if !b.IsActive {
		return false
	}
	dayOfWeek := int(dateTime.Weekday())
	for _, schedule := range b.WorkSchedules {
		if schedule.DayOfWeek == dayOfWeek && schedule.IsWorkingDay {
			timeStr := dateTime.Format("15:04")
			if timeStr >= schedule.StartTime && timeStr < schedule.EndTime {
				if schedule.BreakStartTime != "" && schedule.BreakEndTime != "" {
					if timeStr >= schedule.BreakStartTime && timeStr < schedule.BreakEndTime {
						return false
					}
				}
				return true
			}
		}
	}
	return false
}

// BarberResponse is the DTO for barber responses
type BarberResponse struct {
	ID            uint           `json:"id"`
	UserID        uint           `json:"user_id"`
	Name          string         `json:"name"`
	Email         string         `json:"email"`
	Specialties   []string       `json:"specialties"`
	Bio           string         `json:"bio"`
	ProfileImage  string         `json:"profile_image"`
	IsActive      bool           `json:"is_active"`
	Rating        float64        `json:"rating"`
	TotalRatings  int            `json:"total_ratings"`
	WorkSchedules []WorkSchedule `json:"work_schedules,omitempty"`
	CreatedAt     time.Time      `json:"created_at"`
}

// ToResponse converts Barber to BarberResponse
func (b *Barber) ToResponse() BarberResponse {
	resp := BarberResponse{
		ID:            b.ID,
		UserID:        b.UserID,
		Specialties:   b.GetSpecialtiesArray(),
		Bio:           b.Bio,
		ProfileImage:  b.ProfileImage,
		IsActive:      b.IsActive,
		Rating:        b.Rating,
		TotalRatings:  b.TotalRatings,
		WorkSchedules: b.WorkSchedules,
		CreatedAt:     b.CreatedAt,
	}
	if b.User != nil {
		resp.Name = b.User.Name
		resp.Email = b.User.Email
	}
	return resp
}
