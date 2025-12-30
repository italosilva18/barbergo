package middleware

import (
	"net/http"
	"sync"
	"time"

	"github.com/gin-gonic/gin"
	"golang.org/x/time/rate"
)

// RateLimiterConfig holds configuration for rate limiting
type RateLimiterConfig struct {
	RequestsPerMinute int
	BurstSize         int
}

// Visitor represents a rate limiter for a specific client
type Visitor struct {
	limiter  *rate.Limiter
	lastSeen time.Time
}

// IPRateLimiter manages rate limiters for different IPs
type IPRateLimiter struct {
	visitors map[string]*Visitor
	mu       sync.RWMutex
	config   RateLimiterConfig
}

// UserRateLimiter manages rate limiters for different authenticated users
type UserRateLimiter struct {
	visitors map[uint]*Visitor
	mu       sync.RWMutex
	config   RateLimiterConfig
}

var (
	// IP-based rate limiter for public routes (login, signup)
	ipLimiter *IPRateLimiter
	// User-based rate limiter for authenticated routes
	userLimiter *UserRateLimiter
)

// InitRateLimiters initializes the rate limiters
func init() {
	// Initialize IP rate limiter for auth routes: 5 requests per minute
	ipLimiter = &IPRateLimiter{
		visitors: make(map[string]*Visitor),
		config: RateLimiterConfig{
			RequestsPerMinute: 5,
			BurstSize:         5, // Allow burst of 5 requests
		},
	}

	// Initialize User rate limiter for authenticated routes: 60 requests per minute
	userLimiter = &UserRateLimiter{
		visitors: make(map[uint]*Visitor),
		config: RateLimiterConfig{
			RequestsPerMinute: 60,
			BurstSize:         10, // Allow burst of 10 requests
		},
	}

	// Start cleanup goroutines to remove stale visitors
	go ipLimiter.cleanupVisitors()
	go userLimiter.cleanupVisitors()
}

// getVisitor retrieves or creates a rate limiter for an IP address
func (i *IPRateLimiter) getVisitor(ip string) *rate.Limiter {
	i.mu.Lock()
	defer i.mu.Unlock()

	visitor, exists := i.visitors[ip]
	if !exists {
		limiter := rate.NewLimiter(
			rate.Limit(i.config.RequestsPerMinute)/60, // Convert to per-second rate
			i.config.BurstSize,
		)
		i.visitors[ip] = &Visitor{
			limiter:  limiter,
			lastSeen: time.Now(),
		}
		return limiter
	}

	visitor.lastSeen = time.Now()
	return visitor.limiter
}

// getVisitor retrieves or creates a rate limiter for a user ID
func (u *UserRateLimiter) getVisitor(userID uint) *rate.Limiter {
	u.mu.Lock()
	defer u.mu.Unlock()

	visitor, exists := u.visitors[userID]
	if !exists {
		limiter := rate.NewLimiter(
			rate.Limit(u.config.RequestsPerMinute)/60, // Convert to per-second rate
			u.config.BurstSize,
		)
		u.visitors[userID] = &Visitor{
			limiter:  limiter,
			lastSeen: time.Now(),
		}
		return limiter
	}

	visitor.lastSeen = time.Now()
	return visitor.limiter
}

// cleanupVisitors removes visitors that haven't been seen in the last 3 minutes
func (i *IPRateLimiter) cleanupVisitors() {
	ticker := time.NewTicker(1 * time.Minute)
	defer ticker.Stop()

	for range ticker.C {
		i.mu.Lock()
		for ip, visitor := range i.visitors {
			if time.Since(visitor.lastSeen) > 3*time.Minute {
				delete(i.visitors, ip)
			}
		}
		i.mu.Unlock()
	}
}

// cleanupVisitors removes visitors that haven't been seen in the last 3 minutes
func (u *UserRateLimiter) cleanupVisitors() {
	ticker := time.NewTicker(1 * time.Minute)
	defer ticker.Stop()

	for range ticker.C {
		u.mu.Lock()
		for userID, visitor := range u.visitors {
			if time.Since(visitor.lastSeen) > 3*time.Minute {
				delete(u.visitors, userID)
			}
		}
		u.mu.Unlock()
	}
}

// IPRateLimiterMiddleware creates a middleware for IP-based rate limiting
// Used for public routes like login and signup
func IPRateLimiterMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		ip := c.ClientIP()
		limiter := ipLimiter.getVisitor(ip)

		if !limiter.Allow() {
			c.JSON(http.StatusTooManyRequests, gin.H{
				"error":   "Too many requests",
				"message": "Rate limit exceeded. Please try again later.",
				"retry_after": "60 seconds",
			})
			c.Abort()
			return
		}

		c.Next()
	}
}

// UserRateLimiterMiddleware creates a middleware for user-based rate limiting
// Used for authenticated routes
func UserRateLimiterMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		// Get user ID from context (set by AuthMiddleware)
		userIDValue, exists := c.Get("userID")
		if !exists {
			// If no user ID in context, fall back to IP-based limiting
			ip := c.ClientIP()
			limiter := ipLimiter.getVisitor(ip)

			if !limiter.Allow() {
				c.JSON(http.StatusTooManyRequests, gin.H{
					"error":   "Too many requests",
					"message": "Rate limit exceeded. Please try again later.",
					"retry_after": "60 seconds",
				})
				c.Abort()
				return
			}
			c.Next()
			return
		}

		userID, ok := userIDValue.(uint)
		if !ok {
			c.JSON(http.StatusInternalServerError, gin.H{
				"error": "Invalid user ID in context",
			})
			c.Abort()
			return
		}

		limiter := userLimiter.getVisitor(userID)

		if !limiter.Allow() {
			c.JSON(http.StatusTooManyRequests, gin.H{
				"error":   "Too many requests",
				"message": "Rate limit exceeded. Please try again later.",
				"retry_after": "60 seconds",
			})
			c.Abort()
			return
		}

		c.Next()
	}
}
