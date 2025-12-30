package config

import (
	"fmt"
	"log"
	"os"
	"strconv"
	"strings"
)

// Config holds all configuration for the application
type Config struct {
	// JWT Configuration
	JWTSecret                    string
	JWTExpirationHours           int
	AccessTokenExpirationMinutes int
	RefreshTokenExpirationDays   int

	// Database Configuration
	DBPath string

	// Server Configuration
	Port           string
	AllowedOrigins []string
	AppEnv         string
}

var AppConfig *Config

// LoadConfig loads configuration from environment variables
func LoadConfig() *Config {
	config := &Config{
		JWTSecret:                    getEnv("JWT_SECRET", ""),
		JWTExpirationHours:           getEnvAsInt("JWT_EXPIRATION_HOURS", 24),
		AccessTokenExpirationMinutes: getEnvAsInt("ACCESS_TOKEN_EXPIRATION_MINUTES", 15),
		RefreshTokenExpirationDays:   getEnvAsInt("REFRESH_TOKEN_EXPIRATION_DAYS", 7),
		DBPath:                       getEnv("DB_PATH", "barbergo.db"),
		Port:                         getEnv("PORT", "8080"),
		AllowedOrigins:               getEnvAsSlice("ALLOWED_ORIGINS", []string{"http://localhost:3005"}),
		AppEnv:                       getEnv("APP_ENV", "development"),
	}

	// Validate required configurations
	if err := config.Validate(); err != nil {
		log.Fatalf("Configuration validation failed: %v", err)
	}

	AppConfig = config
	return config
}

// Validate checks if all required configurations are set
func (c *Config) Validate() error {
	if c.JWTSecret == "" {
		return fmt.Errorf("JWT_SECRET is required and must be set in environment variables")
	}

	if len(c.JWTSecret) < 32 {
		return fmt.Errorf("JWT_SECRET must be at least 32 characters long for security reasons")
	}

	if c.JWTExpirationHours <= 0 {
		return fmt.Errorf("JWT_EXPIRATION_HOURS must be a positive integer")
	}

	if c.AccessTokenExpirationMinutes <= 0 {
		return fmt.Errorf("ACCESS_TOKEN_EXPIRATION_MINUTES must be a positive integer")
	}

	if c.RefreshTokenExpirationDays <= 0 {
		return fmt.Errorf("REFRESH_TOKEN_EXPIRATION_DAYS must be a positive integer")
	}

	if c.Port == "" {
		return fmt.Errorf("PORT must be set")
	}

	return nil
}

// IsDevelopment returns true if the app is running in development mode
func (c *Config) IsDevelopment() bool {
	return c.AppEnv == "development"
}

// IsProduction returns true if the app is running in production mode
func (c *Config) IsProduction() bool {
	return c.AppEnv == "production"
}

// getEnv gets an environment variable or returns a default value
func getEnv(key string, defaultValue string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return defaultValue
}

// getEnvAsInt gets an environment variable as an integer or returns a default value
func getEnvAsInt(key string, defaultValue int) int {
	valueStr := os.Getenv(key)
	if valueStr == "" {
		return defaultValue
	}

	value, err := strconv.Atoi(valueStr)
	if err != nil {
		log.Printf("Warning: Invalid integer value for %s, using default: %d", key, defaultValue)
		return defaultValue
	}

	return value
}

// getEnvAsSlice gets an environment variable as a comma-separated slice or returns a default value
func getEnvAsSlice(key string, defaultValue []string) []string {
	valueStr := os.Getenv(key)
	if valueStr == "" {
		return defaultValue
	}

	// Split by comma and trim spaces
	values := strings.Split(valueStr, ",")
	for i, v := range values {
		values[i] = strings.TrimSpace(v)
	}

	return values
}

// GetJWTSecret returns the JWT secret as byte array
func (c *Config) GetJWTSecret() []byte {
	return []byte(c.JWTSecret)
}

// GetServerAddress returns the full server address with port
func (c *Config) GetServerAddress() string {
	return fmt.Sprintf(":%s", c.Port)
}
