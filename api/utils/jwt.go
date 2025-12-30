package utils

import (
	"barbergo/api/config"
	"time"

	"github.com/golang-jwt/jwt/v5"
)

type Claims struct {
	UserID uint   `json:"user_id"`
	Role   string `json:"role"`
	jwt.RegisteredClaims
}

// GenerateToken generates a new JWT token for the given user ID and role
// This is kept for backward compatibility but uses AccessToken duration
func GenerateToken(userID uint, role string) (string, error) {
	return GenerateAccessToken(userID, role)
}

// GenerateAccessToken generates a short-lived access token (default: 15 minutes)
func GenerateAccessToken(userID uint, role string) (string, error) {
	cfg := config.AppConfig
	if cfg == nil {
		return "", jwt.ErrInvalidKey
	}

	expirationTime := time.Now().Add(time.Duration(cfg.AccessTokenExpirationMinutes) * time.Minute)
	claims := &Claims{
		UserID: userID,
		Role:   role,
		RegisteredClaims: jwt.RegisteredClaims{
			ExpiresAt: jwt.NewNumericDate(expirationTime),
			IssuedAt:  jwt.NewNumericDate(time.Now()),
		},
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	tokenString, err := token.SignedString(cfg.GetJWTSecret())

	return tokenString, err
}

// GenerateLongLivedToken generates a long-lived JWT token (uses JWTExpirationHours config)
// This is useful for backwards compatibility or special cases
func GenerateLongLivedToken(userID uint, role string) (string, error) {
	cfg := config.AppConfig
	if cfg == nil {
		return "", jwt.ErrInvalidKey
	}

	expirationTime := time.Now().Add(time.Duration(cfg.JWTExpirationHours) * time.Hour)
	claims := &Claims{
		UserID: userID,
		Role:   role,
		RegisteredClaims: jwt.RegisteredClaims{
			ExpiresAt: jwt.NewNumericDate(expirationTime),
			IssuedAt:  jwt.NewNumericDate(time.Now()),
		},
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	tokenString, err := token.SignedString(cfg.GetJWTSecret())

	return tokenString, err
}

// ValidateToken validates a JWT token and returns the claims if valid
func ValidateToken(tokenString string) (*Claims, error) {
	cfg := config.AppConfig
	if cfg == nil {
		return nil, jwt.ErrInvalidKey
	}

	claims := &Claims{}

	token, err := jwt.ParseWithClaims(tokenString, claims, func(token *jwt.Token) (interface{}, error) {
		// Validate the signing method
		if _, ok := token.Method.(*jwt.SigningMethodHMAC); !ok {
			return nil, jwt.ErrSignatureInvalid
		}
		return cfg.GetJWTSecret(), nil
	})

	if err != nil {
		return nil, err
	}

	if !token.Valid {
		return nil, jwt.ErrSignatureInvalid
	}

	return claims, nil
}
