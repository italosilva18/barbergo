package utils

import (
	"barbergo/api/config"
	"barbergo/api/models"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"golang.org/x/crypto/bcrypt"
	"gorm.io/driver/sqlite"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

// TestConfig holds test configuration
type TestConfig struct {
	JWTSecret                    string
	AccessTokenExpirationMinutes int
	RefreshTokenExpirationDays   int
}

// DefaultTestConfig returns a default test configuration
func DefaultTestConfig() TestConfig {
	return TestConfig{
		JWTSecret:                    "test-secret-key-minimum-32-characters-long-for-security-testing",
		AccessTokenExpirationMinutes: 15,
		RefreshTokenExpirationDays:   7,
	}
}

// SetupTestDB creates an in-memory SQLite database for testing
// and returns a GORM DB instance with all models migrated
func SetupTestDB() *gorm.DB {
	// Use in-memory SQLite with shared cache for better performance
	db, err := gorm.Open(sqlite.Open("file::memory:?cache=shared"), &gorm.Config{
		Logger: logger.Default.LogMode(logger.Silent), // Silence logs during tests
	})
	if err != nil {
		panic("failed to connect to test database: " + err.Error())
	}

	// Auto-migrate all models
	err = db.AutoMigrate(
		&models.User{},
		&models.Service{},
		&models.Appointment{},
		&models.RefreshToken{},
		&models.PasswordResetToken{},
	)
	if err != nil {
		panic("failed to migrate test database: " + err.Error())
	}

	return db
}

// SetupTestDBWithFile creates a file-based SQLite database for testing
// Useful when in-memory database causes issues with concurrent access
func SetupTestDBWithFile(filename string) *gorm.DB {
	if filename == "" {
		filename = "test_barbergo.db"
	}

	db, err := gorm.Open(sqlite.Open(filename), &gorm.Config{
		Logger: logger.Default.LogMode(logger.Silent),
	})
	if err != nil {
		panic("failed to connect to test database file: " + err.Error())
	}

	// Auto-migrate all models
	err = db.AutoMigrate(
		&models.User{},
		&models.Service{},
		&models.Appointment{},
		&models.RefreshToken{},
		&models.PasswordResetToken{},
	)
	if err != nil {
		panic("failed to migrate test database: " + err.Error())
	}

	return db
}

// SetupTestConfig initializes the test configuration in config.AppConfig
func SetupTestConfig() {
	testCfg := DefaultTestConfig()
	config.AppConfig = &config.Config{
		JWTSecret:                    testCfg.JWTSecret,
		JWTExpirationHours:           24,
		AccessTokenExpirationMinutes: testCfg.AccessTokenExpirationMinutes,
		RefreshTokenExpirationDays:   testCfg.RefreshTokenExpirationDays,
		DBPath:                       ":memory:",
		Port:                         "8080",
		AllowedOrigins:               []string{"http://localhost:3005"},
		AppEnv:                       "test",
	}
}

// SetupTestEnvironment sets up both config and database for testing
func SetupTestEnvironment() *gorm.DB {
	SetupTestConfig()
	db := SetupTestDB()
	config.DB = db
	return db
}

// CleanupTestDB clears all data from the test database
func CleanupTestDB(db *gorm.DB) {
	// Delete in reverse order of dependencies
	db.Exec("DELETE FROM appointments")
	db.Exec("DELETE FROM refresh_tokens")
	db.Exec("DELETE FROM password_reset_tokens")
	db.Exec("DELETE FROM services")
	db.Exec("DELETE FROM users")
}

// CloseTestDB properly closes the test database connection
func CloseTestDB(db *gorm.DB) {
	sqlDB, err := db.DB()
	if err != nil {
		return
	}
	sqlDB.Close()
}

// CreateTestUser creates a user with the specified role for testing
func CreateTestUser(db *gorm.DB, role string) *models.User {
	return CreateTestUserWithDetails(db, role, "Test User", "test@example.com", "password123")
}

// CreateTestUserWithDetails creates a user with custom details for testing
func CreateTestUserWithDetails(db *gorm.DB, role, name, email, password string) *models.User {
	hashedPassword, err := bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)
	if err != nil {
		panic("failed to hash password: " + err.Error())
	}

	user := &models.User{
		Name:     name,
		Email:    email,
		Password: string(hashedPassword),
		Role:     role,
	}

	if err := db.Create(user).Error; err != nil {
		panic("failed to create test user: " + err.Error())
	}

	return user
}

// CreateTestAdmin creates an admin user for testing
func CreateTestAdmin(db *gorm.DB) *models.User {
	return CreateTestUserWithDetails(db, "admin", "Admin User", "admin@example.com", "adminpass123")
}

// CreateTestBarber creates a barber user for testing
func CreateTestBarber(db *gorm.DB) *models.User {
	return CreateTestUserWithDetails(db, "barber", "Barber User", "barber@example.com", "barberpass123")
}

// CreateTestCustomer creates a customer user for testing
func CreateTestCustomer(db *gorm.DB) *models.User {
	return CreateTestUserWithDetails(db, "customer", "Customer User", "customer@example.com", "customerpass123")
}

// GenerateTestToken generates a valid JWT token for a user
func GenerateTestToken(user *models.User) string {
	token, err := GenerateAccessToken(user.ID, user.Role)
	if err != nil {
		panic("failed to generate test token: " + err.Error())
	}
	return token
}

// GenerateTestTokenWithRole generates a valid JWT token with specified user ID and role
func GenerateTestTokenWithRole(userID uint, role string) string {
	token, err := GenerateAccessToken(userID, role)
	if err != nil {
		panic("failed to generate test token: " + err.Error())
	}
	return token
}

// GenerateExpiredTestToken generates an expired JWT token for testing
func GenerateExpiredTestToken(userID uint, role string) string {
	cfg := config.AppConfig
	if cfg == nil {
		panic("config.AppConfig is not initialized")
	}

	expirationTime := time.Now().Add(-1 * time.Hour) // Expired 1 hour ago
	claims := &Claims{
		UserID: userID,
		Role:   role,
		RegisteredClaims: jwt.RegisteredClaims{
			ExpiresAt: jwt.NewNumericDate(expirationTime),
			IssuedAt:  jwt.NewNumericDate(time.Now().Add(-2 * time.Hour)),
		},
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	tokenString, err := token.SignedString(cfg.GetJWTSecret())
	if err != nil {
		panic("failed to generate expired test token: " + err.Error())
	}

	return tokenString
}

// CreateTestService creates a service for testing
func CreateTestService(db *gorm.DB) *models.Service {
	return CreateTestServiceWithDetails(db, "Test Service", "Test service description", 50.00, 30)
}

// CreateTestServiceWithDetails creates a service with custom details for testing
func CreateTestServiceWithDetails(db *gorm.DB, name, description string, price float64, duration int) *models.Service {
	service := &models.Service{
		Name:        name,
		Description: description,
		Price:       price,
		Duration:    duration,
	}

	if err := db.Create(service).Error; err != nil {
		panic("failed to create test service: " + err.Error())
	}

	return service
}

// CreateTestAppointment creates an appointment for testing
func CreateTestAppointment(db *gorm.DB, user *models.User, service *models.Service) *models.Appointment {
	appointment := &models.Appointment{
		UserID:    user.ID,
		ServiceID: service.ID,
		DateTime:  time.Now().Add(24 * time.Hour), // Tomorrow
	}

	if err := db.Create(appointment).Error; err != nil {
		panic("failed to create test appointment: " + err.Error())
	}

	return appointment
}

// CreateTestAppointmentWithTime creates an appointment with a specific time
func CreateTestAppointmentWithTime(db *gorm.DB, user *models.User, service *models.Service, dateTime time.Time) *models.Appointment {
	appointment := &models.Appointment{
		UserID:    user.ID,
		ServiceID: service.ID,
		DateTime:  dateTime,
	}

	if err := db.Create(appointment).Error; err != nil {
		panic("failed to create test appointment: " + err.Error())
	}

	return appointment
}

// CreateTestRefreshToken creates a valid refresh token for testing
func CreateTestRefreshToken(db *gorm.DB, user *models.User) *models.RefreshToken {
	cfg := config.AppConfig
	expirationDays := 7
	if cfg != nil {
		expirationDays = cfg.RefreshTokenExpirationDays
	}

	refreshToken := &models.RefreshToken{
		UserID:    user.ID,
		ExpiresAt: time.Now().Add(time.Duration(expirationDays) * 24 * time.Hour),
	}

	if err := db.Create(refreshToken).Error; err != nil {
		panic("failed to create test refresh token: " + err.Error())
	}

	return refreshToken
}

// CreateExpiredRefreshToken creates an expired refresh token for testing
func CreateExpiredRefreshToken(db *gorm.DB, user *models.User) *models.RefreshToken {
	refreshToken := &models.RefreshToken{
		UserID:    user.ID,
		ExpiresAt: time.Now().Add(-1 * time.Hour), // Expired 1 hour ago
	}

	if err := db.Create(refreshToken).Error; err != nil {
		panic("failed to create expired refresh token: " + err.Error())
	}

	return refreshToken
}

// CreateUsedRefreshToken creates a used (invalidated) refresh token for testing
func CreateUsedRefreshToken(db *gorm.DB, user *models.User) *models.RefreshToken {
	refreshToken := &models.RefreshToken{
		UserID:    user.ID,
		ExpiresAt: time.Now().Add(7 * 24 * time.Hour),
		Used:      true,
	}

	if err := db.Create(refreshToken).Error; err != nil {
		panic("failed to create used refresh token: " + err.Error())
	}

	return refreshToken
}

// CreateTestPasswordResetToken creates a valid password reset token for testing
func CreateTestPasswordResetToken(db *gorm.DB, user *models.User) *models.PasswordResetToken {
	resetToken := &models.PasswordResetToken{
		UserID:    user.ID,
		ExpiresAt: time.Now().Add(1 * time.Hour),
	}

	if err := db.Create(resetToken).Error; err != nil {
		panic("failed to create test password reset token: " + err.Error())
	}

	return resetToken
}

// CreateExpiredPasswordResetToken creates an expired password reset token for testing
func CreateExpiredPasswordResetToken(db *gorm.DB, user *models.User) *models.PasswordResetToken {
	resetToken := &models.PasswordResetToken{
		UserID:    user.ID,
		ExpiresAt: time.Now().Add(-1 * time.Hour), // Expired 1 hour ago
	}

	if err := db.Create(resetToken).Error; err != nil {
		panic("failed to create expired password reset token: " + err.Error())
	}

	return resetToken
}

// AssertUserPassword verifies that a user's password matches the expected value
func AssertUserPassword(db *gorm.DB, userID uint, expectedPassword string) bool {
	var user models.User
	if err := db.First(&user, userID).Error; err != nil {
		return false
	}

	err := bcrypt.CompareHashAndPassword([]byte(user.Password), []byte(expectedPassword))
	return err == nil
}

// CountRecords counts the number of records in a table
func CountRecords(db *gorm.DB, model interface{}) int64 {
	var count int64
	db.Model(model).Count(&count)
	return count
}
