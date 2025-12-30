package config

import (
	"log"
	"barbergo/api/models"

	"gorm.io/driver/sqlite"
	"gorm.io/gorm"
)

var DB *gorm.DB

// ConnectDatabase connects to the database using configuration from AppConfig
func ConnectDatabase() {
	if AppConfig == nil {
		log.Fatal("AppConfig is not initialized. Call LoadConfig() before ConnectDatabase()")
	}

	database, err := gorm.Open(sqlite.Open(AppConfig.DBPath), &gorm.Config{})

	if err != nil {
		log.Fatal("Failed to connect to database:", err)
	}

	// Auto-migrate User model
	database.AutoMigrate(&models.User{})

	DB = database

	log.Printf("Database connected successfully at: %s", AppConfig.DBPath)
}
