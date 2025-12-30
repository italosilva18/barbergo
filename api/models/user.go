package models

type User struct {
	ID       uint   `gorm:"primaryKey" json:"id"`
	Name     string `json:"name"`
	Email    string `gorm:"unique" json:"email"`
	Password string `json:"-"` // Exclude from JSON output
	Role     string `gorm:"default:'customer'" json:"role"` // admin, barber, customer
}

// IsAdmin checks if user has admin role
func (u *User) IsAdmin() bool {
	return u.Role == "admin"
}

// IsBarber checks if user has barber role
func (u *User) IsBarber() bool {
	return u.Role == "barber"
}

// IsCustomer checks if user has customer role
func (u *User) IsCustomer() bool {
	return u.Role == "customer"
}

// HasRole checks if user has any of the specified roles
func (u *User) HasRole(roles ...string) bool {
	for _, role := range roles {
		if u.Role == role {
			return true
		}
	}
	return false
}
