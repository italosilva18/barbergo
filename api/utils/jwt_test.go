package utils

import (
	"barbergo/api/config"
	"testing"
	"time"

	"github.com/golang-jwt/jwt/v5"
	"github.com/stretchr/testify/assert"
)

// setupTestConfig initializes a test configuration
func setupTestConfig() {
	config.AppConfig = &config.Config{
		JWTSecret:          "test-secret-key-minimum-32-characters-long-for-security",
		JWTExpirationHours: 24,
	}
}

func TestGenerateToken(t *testing.T) {
	setupTestConfig()

	tests := []struct {
		name    string
		userID  uint
		role    string
		wantErr bool
	}{
		{
			name:    "Valid token generation for admin",
			userID:  1,
			role:    "admin",
			wantErr: false,
		},
		{
			name:    "Valid token generation for barber",
			userID:  2,
			role:    "barber",
			wantErr: false,
		},
		{
			name:    "Valid token generation for customer",
			userID:  3,
			role:    "customer",
			wantErr: false,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			token, err := GenerateToken(tt.userID, tt.role)
			
			if tt.wantErr {
				assert.Error(t, err)
				assert.Empty(t, token)
			} else {
				assert.NoError(t, err)
				assert.NotEmpty(t, token)

				// Validate that the generated token can be parsed
				claims, parseErr := ValidateToken(token)
				assert.NoError(t, parseErr)
				assert.Equal(t, tt.userID, claims.UserID)
				assert.Equal(t, tt.role, claims.Role)
			}
		})
	}
}

func TestGenerateToken_NoConfig(t *testing.T) {
	// Save original config and restore after test
	originalConfig := config.AppConfig
	defer func() { config.AppConfig = originalConfig }()

	config.AppConfig = nil

	token, err := GenerateToken(1, "admin")
	assert.Error(t, err)
	assert.Empty(t, token)
	assert.Equal(t, jwt.ErrInvalidKey, err)
}

func TestValidateToken(t *testing.T) {
	setupTestConfig()

	// Generate a valid token for testing
	validToken, err := GenerateToken(1, "admin")
	assert.NoError(t, err)

	tests := []struct {
		name      string
		token     string
		wantErr   bool
		checkData bool
		userID    uint
		role      string
	}{
		{
			name:      "Valid token",
			token:     validToken,
			wantErr:   false,
			checkData: true,
			userID:    1,
			role:      "admin",
		},
		{
			name:    "Invalid token format",
			token:   "invalid.token.format",
			wantErr: true,
		},
		{
			name:    "Empty token",
			token:   "",
			wantErr: true,
		},
		{
			name:    "Malformed token",
			token:   "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.invalid",
			wantErr: true,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			claims, err := ValidateToken(tt.token)
			
			if tt.wantErr {
				assert.Error(t, err)
				assert.Nil(t, claims)
			} else {
				assert.NoError(t, err)
				assert.NotNil(t, claims)
				
				if tt.checkData {
					assert.Equal(t, tt.userID, claims.UserID)
					assert.Equal(t, tt.role, claims.Role)
					assert.NotNil(t, claims.ExpiresAt)
					assert.NotNil(t, claims.IssuedAt)
				}
			}
		})
	}
}

func TestValidateToken_WrongSecret(t *testing.T) {
	setupTestConfig()

	// Generate token with current secret
	validToken, err := GenerateToken(1, "admin")
	assert.NoError(t, err)

	// Change the secret
	config.AppConfig.JWTSecret = "different-secret-key-minimum-32-characters-long-for-security"

	// Token should now be invalid
	claims, err := ValidateToken(validToken)
	assert.Error(t, err)
	assert.Nil(t, claims)
}

func TestValidateToken_Expired(t *testing.T) {
	setupTestConfig()

	// Create an expired token manually
	expirationTime := time.Now().Add(-1 * time.Hour) // Expired 1 hour ago
	claims := &Claims{
		UserID: 1,
		Role:   "admin",
		RegisteredClaims: jwt.RegisteredClaims{
			ExpiresAt: jwt.NewNumericDate(expirationTime),
			IssuedAt:  jwt.NewNumericDate(time.Now().Add(-2 * time.Hour)),
		},
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	tokenString, err := token.SignedString(config.AppConfig.GetJWTSecret())
	assert.NoError(t, err)

	// Validate the expired token
	parsedClaims, err := ValidateToken(tokenString)
	assert.Error(t, err)
	assert.Nil(t, parsedClaims)
	assert.Contains(t, err.Error(), "expired")
}

func TestValidateToken_NoConfig(t *testing.T) {
	// Save original config and restore after test
	originalConfig := config.AppConfig
	defer func() { config.AppConfig = originalConfig }()

	config.AppConfig = nil

	claims, err := ValidateToken("some.token.string")
	assert.Error(t, err)
	assert.Nil(t, claims)
	assert.Equal(t, jwt.ErrInvalidKey, err)
}

func TestValidateToken_InvalidSigningMethod(t *testing.T) {
	setupTestConfig()

	// Create a token with different signing method (RS256 instead of HS256)
	claims := &Claims{
		UserID: 1,
		Role:   "admin",
		RegisteredClaims: jwt.RegisteredClaims{
			ExpiresAt: jwt.NewNumericDate(time.Now().Add(24 * time.Hour)),
			IssuedAt:  jwt.NewNumericDate(time.Now()),
		},
	}

	// This will create a token but with wrong signature
	token := jwt.NewWithClaims(jwt.SigningMethodHS512, claims)
	tokenString, err := token.SignedString(config.AppConfig.GetJWTSecret())
	assert.NoError(t, err)

	// Validation should fail due to unexpected signing method
	parsedClaims, err := ValidateToken(tokenString)
	assert.Error(t, err)
	assert.Nil(t, parsedClaims)
}

func TestClaims_Structure(t *testing.T) {
	setupTestConfig()

	userID := uint(123)
	role := "barber"

	token, err := GenerateToken(userID, role)
	assert.NoError(t, err)

	claims, err := ValidateToken(token)
	assert.NoError(t, err)

	// Verify all claim fields are populated correctly
	assert.Equal(t, userID, claims.UserID)
	assert.Equal(t, role, claims.Role)
	assert.NotNil(t, claims.ExpiresAt)
	assert.NotNil(t, claims.IssuedAt)
	
	// Verify expiration is in the future
	assert.True(t, claims.ExpiresAt.Time.After(time.Now()))
	
	// Verify issued at is in the past (or now)
	assert.True(t, claims.IssuedAt.Time.Before(time.Now().Add(1 * time.Second)))
}
