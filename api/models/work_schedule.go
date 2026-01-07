package models

import "gorm.io/gorm"

// WorkSchedule represents working hours for a day of the week
type WorkSchedule struct {
	gorm.Model
	BarberID       uint   `json:"barber_id" gorm:"not null;index"`
	DayOfWeek      int    `json:"day_of_week" gorm:"not null"` // 0=Sunday, 6=Saturday
	StartTime      string `json:"start_time"`                   // "09:00"
	EndTime        string `json:"end_time"`                     // "18:00"
	BreakStartTime string `json:"break_start_time"`             // "12:00"
	BreakEndTime   string `json:"break_end_time"`               // "13:00"
	IsWorkingDay   bool   `json:"is_working_day" gorm:"default:true"`
}

// DayName returns the name of the day
func (w *WorkSchedule) DayName() string {
	days := []string{"Domingo", "Segunda", "Terça", "Quarta", "Quinta", "Sexta", "Sábado"}
	if w.DayOfWeek >= 0 && w.DayOfWeek <= 6 {
		return days[w.DayOfWeek]
	}
	return "Desconhecido"
}

// DefaultWorkSchedule creates default schedule for a barber
func DefaultWorkSchedule(barberID uint) []WorkSchedule {
	schedules := make([]WorkSchedule, 7)
	for i := 0; i < 7; i++ {
		schedules[i] = WorkSchedule{
			BarberID:       barberID,
			DayOfWeek:      i,
			StartTime:      "09:00",
			EndTime:        "18:00",
			BreakStartTime: "12:00",
			BreakEndTime:   "13:00",
			IsWorkingDay:   i != 0, // Sunday off
		}
	}
	return schedules
}
