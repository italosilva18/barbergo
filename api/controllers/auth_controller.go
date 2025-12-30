package controllers

import (
	"log"
	"net/http"
	"time"
	"barbergo/api/config"
	"barbergo/api/models"
	"barbergo/api/utils"

	"github.com/gin-gonic/gin"
	"golang.org/x/crypto/bcrypt"
)

type LoginInput struct {
	Email    string `json:"email" binding:"required"`
	Password string `json:"password" binding:"required"`
}

type RegisterInput struct {
	Name     string `json:"name" binding:"required"`
	Email    string `json:"email" binding:"required,email"`
	Password string `json:"password" binding:"required,min=6"`
}

type ForgotPasswordInput struct {
	Email string `json:"email" binding:"required,email"`
}

type ResetPasswordInput struct {
	Token       string `json:"token" binding:"required"`
	NewPassword string `json:"new_password" binding:"required,min=6"`
}

type RefreshTokenInput struct {
	RefreshToken string `json:"refresh_token" binding:"required"`
}

func Login(c *gin.Context) {
	var input LoginInput

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	var user models.User
	if err := config.DB.Where("email = ?", input.Email).First(&user).Error; err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid email or password"})
		return
	}

	if err := bcrypt.CompareHashAndPassword([]byte(user.Password), []byte(input.Password)); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid email or password"})
		return
	}

	accessToken, err := utils.GenerateAccessToken(user.ID, user.Role)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to generate access token"})
		return
	}

	cfg := config.AppConfig
	refreshToken := models.RefreshToken{
		UserID:    user.ID,
		ExpiresAt: time.Now().Add(time.Duration(cfg.RefreshTokenExpirationDays) * 24 * time.Hour),
	}

	if err := config.DB.Create(&refreshToken).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to generate refresh token"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message":       "Login successful",
		"access_token":  accessToken,
		"refresh_token": refreshToken.Token,
		"token_type":    "Bearer",
		"expires_in":    cfg.AccessTokenExpirationMinutes * 60,
		"user":          user.ToUserResponse(),
	})
}

func Signup(c *gin.Context) {
	var input RegisterInput

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	hashedPassword, err := bcrypt.GenerateFromPassword([]byte(input.Password), bcrypt.DefaultCost)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to hash password"})
		return
	}

	user := models.User{
		Name:     input.Name,
		Email:    input.Email,
		Password: string(hashedPassword),
		Role:     "customer",
	}

	if err := config.DB.Create(&user).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to create user"})
		return
	}

	accessToken, err := utils.GenerateAccessToken(user.ID, user.Role)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to generate access token"})
		return
	}

	cfg := config.AppConfig
	refreshToken := models.RefreshToken{
		UserID:    user.ID,
		ExpiresAt: time.Now().Add(time.Duration(cfg.RefreshTokenExpirationDays) * 24 * time.Hour),
	}

	if err := config.DB.Create(&refreshToken).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to generate refresh token"})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"message":       "User registered successfully",
		"access_token":  accessToken,
		"refresh_token": refreshToken.Token,
		"token_type":    "Bearer",
		"expires_in":    cfg.AccessTokenExpirationMinutes * 60,
		"user":          user.ToUserResponse(),
	})
}

func ForgotPassword(c *gin.Context) {
	var input ForgotPasswordInput

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	var user models.User
	if err := config.DB.Where("email = ?", input.Email).First(&user).Error; err != nil {
		c.JSON(http.StatusOK, gin.H{
			"message": "If your email is registered, you will receive a password reset link.",
		})
		return
	}

	config.DB.Model(&models.PasswordResetToken{}).
		Where("user_id = ? AND used = ?", user.ID, false).
		Update("used", true)

	resetToken := models.PasswordResetToken{
		UserID:    user.ID,
		ExpiresAt: time.Now().Add(1 * time.Hour),
	}

	if err := config.DB.Create(&resetToken).Error; err != nil {
		log.Printf("Error creating password reset token: %v", err)
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to generate reset token"})
		return
	}

	log.Printf("==============================================")
	log.Printf("PASSWORD RESET REQUESTED")
	log.Printf("Email: %s", user.Email)
	log.Printf("Reset Token: %s", resetToken.Token)
	log.Printf("Expires At: %s", resetToken.ExpiresAt.Format(time.RFC3339))
	log.Printf("Reset URL: http://localhost:3005/reset-password?token=%s", resetToken.Token)
	log.Printf("==============================================")

	response := gin.H{
		"message": "If your email is registered, you will receive a password reset link.",
	}

	if config.AppConfig.IsDevelopment() {
		response["dev_token"] = resetToken.Token
	}

	c.JSON(http.StatusOK, response)
}

func ResetPassword(c *gin.Context) {
	var input ResetPasswordInput

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	var resetToken models.PasswordResetToken
	if err := config.DB.Where("token = ?", input.Token).First(&resetToken).Error; err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid or expired reset token"})
		return
	}

	if !resetToken.IsValid() {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid or expired reset token"})
		return
	}

	hashedPassword, err := bcrypt.GenerateFromPassword([]byte(input.NewPassword), bcrypt.DefaultCost)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to hash password"})
		return
	}

	if err := config.DB.Model(&models.User{}).
		Where("id = ?", resetToken.UserID).
		Update("password", string(hashedPassword)).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update password"})
		return
	}

	if err := resetToken.MarkAsUsed(config.DB); err != nil {
		log.Printf("Warning: Failed to mark reset token as used: %v", err)
	}

	config.DB.Model(&models.RefreshToken{}).
		Where("user_id = ? AND used = ?", resetToken.UserID, false).
		Update("used", true)

	log.Printf("Password successfully reset for user ID: %d", resetToken.UserID)

	c.JSON(http.StatusOK, gin.H{
		"message": "Password has been successfully reset. Please login with your new password.",
	})
}

func RefreshToken(c *gin.Context) {
	var input RefreshTokenInput

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	var refreshToken models.RefreshToken
	if err := config.DB.Preload("User").Where("token = ?", input.RefreshToken).First(&refreshToken).Error; err != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "Invalid refresh token"})
		return
	}

	if !refreshToken.IsValid() {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "Refresh token expired or already used"})
		return
	}

	if err := refreshToken.MarkAsUsed(config.DB); err != nil {
		log.Printf("Warning: Failed to mark refresh token as used: %v", err)
	}

	accessToken, err := utils.GenerateAccessToken(refreshToken.User.ID, refreshToken.User.Role)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to generate access token"})
		return
	}

	cfg := config.AppConfig
	newRefreshToken := models.RefreshToken{
		UserID:    refreshToken.User.ID,
		ExpiresAt: time.Now().Add(time.Duration(cfg.RefreshTokenExpirationDays) * 24 * time.Hour),
	}

	if err := config.DB.Create(&newRefreshToken).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to generate new refresh token"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"access_token":  accessToken,
		"refresh_token": newRefreshToken.Token,
		"token_type":    "Bearer",
		"expires_in":    cfg.AccessTokenExpirationMinutes * 60,
	})
}
