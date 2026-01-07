package main

import (
	"log"
	"net/http"
	"barbergo/api/config"
	"barbergo/api/controllers"
	"barbergo/api/middleware"
	"barbergo/api/models"

	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"
	"github.com/joho/godotenv"
)

func main() {
	// Load environment variables from .env file (development)
	if err := godotenv.Load(); err != nil {
		log.Println("No .env file found or error loading it. Using environment variables.")
	}

	// Load configuration
	cfg := config.LoadConfig()

	// Connect to database
	config.ConnectDatabase()

	// AutoMigrate all models
	config.DB.AutoMigrate(
		&models.User{},
		&models.Appointment{},
		&models.Service{},
		&models.Customer{},
		&models.PasswordResetToken{},
		&models.RefreshToken{},
		&models.Barber{},
		&models.WorkSchedule{},
		&models.Notification{},
	)

	// Set Gin mode based on environment
	if cfg.IsProduction() {
		gin.SetMode(gin.ReleaseMode)
	}

	r := gin.Default()

	// SECURITY: Apply security headers middleware FIRST
	r.Use(middleware.SecurityHeaders())

	// SECURITY FIX: CORS configuration with specific origins
	// CRITICAL: Removed AllowOrigins "*" - using environment variable ALLOWED_ORIGINS
	r.Use(cors.New(cors.Config{
		AllowOrigins:     cfg.AllowedOrigins, // From ALLOWED_ORIGINS env var (default: http://localhost:3005)
		AllowMethods:     []string{"GET", "POST", "PUT", "DELETE", "OPTIONS"},
		AllowHeaders:     []string{"Origin", "Content-Type", "Authorization"},
		ExposeHeaders:    []string{"Content-Length"},
		AllowCredentials: true, // Now safe with specific origins
		MaxAge:           12 * 3600, // Cache preflight requests for 12 hours
	}))

	// Health check endpoint
	r.GET("/health", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{
			"status": "healthy",
			"env":    cfg.AppEnv,
		})
	})

	// Authentication routes (public) with IP-based rate limiting
	authRoutes := r.Group("/api")
	authRoutes.Use(middleware.IPRateLimiterMiddleware())
	{
		authRoutes.POST("/login", controllers.Login)
		authRoutes.POST("/signup", controllers.Signup)
		authRoutes.POST("/forgot-password", controllers.ForgotPassword)
		authRoutes.POST("/reset-password", controllers.ResetPassword)
		authRoutes.POST("/refresh-token", controllers.RefreshToken)
	}

	// Protected routes with authentication and user-based rate limiting
	auth := r.Group("/api")
	auth.Use(middleware.AuthMiddleware())
	auth.Use(middleware.UserRateLimiterMiddleware())
	{
		// Test protected route
		auth.GET("/protected", func(c *gin.Context) {
			userID, _ := c.Get("userID")
			role, _ := c.Get("role")
			c.JSON(http.StatusOK, gin.H{
				"message": "This is a protected route!",
				"userID":  userID,
				"role":    role,
			})
		})

		// Services - Admin only for CUD operations, everyone can read
		auth.GET("/services", controllers.GetServices)
		auth.GET("/services/:id", controllers.GetService)

		adminServices := auth.Group("/services")
		adminServices.Use(middleware.RequireAdmin())
		{
			adminServices.POST("", controllers.CreateService)
			adminServices.PUT("/:id", controllers.UpdateService)
			adminServices.DELETE("/:id", controllers.DeleteService)
		}

		// Customers - Admin and Barber only
		customers := auth.Group("/customers")
		customers.Use(middleware.RequireAdminOrBarber())
		{
			customers.POST("", controllers.CreateCustomer)
			customers.GET("", controllers.GetCustomers)
			customers.GET("/:id", controllers.GetCustomer)
			customers.PUT("/:id", controllers.UpdateCustomer)
			customers.DELETE("/:id", controllers.DeleteCustomer)
		}

		// Appointments - All authenticated users (filtering by user happens in controller)
		auth.POST("/appointments", controllers.CreateAppointment)
		auth.GET("/appointments", controllers.GetAppointments)
		auth.DELETE("/appointments/:id", controllers.DeleteAppointment)
		auth.PUT("/appointments/:id", controllers.UpdateAppointment)

		// Analytics - Admin only
		analytics := auth.Group("/analytics")
		analytics.Use(middleware.RequireAdmin())
		{
			analytics.GET("", controllers.GetAnalytics)
		}

		// Barbers - Public read for all authenticated users
		auth.GET("/barbers", controllers.GetBarbers)
		auth.GET("/barbers/:id", controllers.GetBarber)
		auth.GET("/barbers/:id/availability", controllers.GetBarberAvailability)

		// Barbers - Admin only for management
		adminBarbers := auth.Group("/barbers")
		adminBarbers.Use(middleware.RequireAdmin())
		{
			adminBarbers.POST("", controllers.CreateBarber)
			adminBarbers.PUT("/:id", controllers.UpdateBarber)
			adminBarbers.DELETE("/:id", controllers.DeleteBarber)
			adminBarbers.PUT("/:id/schedule", controllers.UpdateBarberSchedule)
		}

		// Notifications - All authenticated users
		notifications := auth.Group("/notifications")
		{
			notifications.GET("", controllers.GetNotifications)
			notifications.GET("/unread-count", controllers.GetUnreadCount)
			notifications.PUT("/:id/read", controllers.MarkAsRead)
			notifications.PUT("/read-all", controllers.MarkAllAsRead)
			notifications.DELETE("/:id", controllers.DeleteNotification)
		}
	}

	log.Printf("==============================================")
	log.Printf("Security Headers: ENABLED")
	log.Printf("CORS Allowed Origins: %v", cfg.AllowedOrigins)
	log.Printf("Rate Limiting: ENABLED")
	log.Printf("  - Auth routes (login/signup): 5 requests/minute per IP")
	log.Printf("  - Protected routes: 60 requests/minute per user")
	log.Printf("Token Configuration:")
	log.Printf("  - Access Token Expiration: %d minutes", cfg.AccessTokenExpirationMinutes)
	log.Printf("  - Refresh Token Expiration: %d days", cfg.RefreshTokenExpirationDays)
	log.Printf("Environment: %s", cfg.AppEnv)
	log.Printf("Server starting on port %s", cfg.Port)
	log.Printf("==============================================")
	log.Fatal(r.Run(cfg.GetServerAddress()))
}
