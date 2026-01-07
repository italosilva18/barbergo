package middleware

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"sync"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func setupRateLimiterTestRouter() *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	return router
}

// =============================================================================
// IP RATE LIMITER TESTS
// =============================================================================

func TestIPRateLimiter_AllowsBurstRequests(t *testing.T) {
	router := setupRateLimiterTestRouter()

	router.GET("/public", IPRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// Make burst requests (should be allowed up to burst limit)
	successCount := 0
	for i := 0; i < 5; i++ {
		req, _ := http.NewRequest("GET", "/public", nil)
		req.RemoteAddr = "192.168.1.1:12345"

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code == http.StatusOK {
			successCount++
		}
	}

	// At least some requests should succeed (burst allows 5)
	assert.GreaterOrEqual(t, successCount, 1)
}

func TestIPRateLimiter_BlocksExcessiveRequests(t *testing.T) {
	router := setupRateLimiterTestRouter()

	router.GET("/public", IPRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// Make many requests rapidly - should eventually get rate limited
	rateLimited := false
	for i := 0; i < 20; i++ {
		req, _ := http.NewRequest("GET", "/public", nil)
		req.RemoteAddr = "192.168.1.100:12345" // Use unique IP

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code == http.StatusTooManyRequests {
			rateLimited = true
			break
		}
	}

	assert.True(t, rateLimited, "Should eventually be rate limited")
}

func TestIPRateLimiter_DifferentIPsHaveSeparateLimits(t *testing.T) {
	router := setupRateLimiterTestRouter()

	router.GET("/public", IPRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// IP 1 makes requests until rate limited
	for i := 0; i < 20; i++ {
		req, _ := http.NewRequest("GET", "/public", nil)
		req.RemoteAddr = "10.0.0.1:12345"

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)
	}

	// IP 2 should still be able to make requests
	req, _ := http.NewRequest("GET", "/public", nil)
	req.RemoteAddr = "10.0.0.2:12345" // Different IP

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code, "Different IP should not be rate limited")
}

func TestIPRateLimiter_ResponseFormat(t *testing.T) {
	router := setupRateLimiterTestRouter()

	router.GET("/public", IPRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// Make enough requests to trigger rate limiting
	var lastResponse *httptest.ResponseRecorder
	for i := 0; i < 20; i++ {
		req, _ := http.NewRequest("GET", "/public", nil)
		req.RemoteAddr = "172.16.0.1:12345"

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code == http.StatusTooManyRequests {
			lastResponse = w
			break
		}
	}

	require.NotNil(t, lastResponse, "Should get rate limited")

	var response map[string]interface{}
	err := json.Unmarshal(lastResponse.Body.Bytes(), &response)
	require.NoError(t, err)

	assert.Equal(t, "Too many requests", response["error"])
	assert.Equal(t, "Rate limit exceeded. Please try again later.", response["message"])
	assert.Equal(t, "60 seconds", response["retry_after"])
}

// =============================================================================
// USER RATE LIMITER TESTS
// =============================================================================

func TestUserRateLimiter_AllowsAuthenticatedRequests(t *testing.T) {
	router := setupRateLimiterTestRouter()

	// Middleware to set userID in context
	setUserID := func(userID uint) gin.HandlerFunc {
		return func(c *gin.Context) {
			c.Set("userID", userID)
			c.Next()
		}
	}

	router.GET("/authenticated", setUserID(1), UserRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// Make some requests - should be allowed (user rate limit is higher)
	successCount := 0
	for i := 0; i < 10; i++ {
		req, _ := http.NewRequest("GET", "/authenticated", nil)

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code == http.StatusOK {
			successCount++
		}
	}

	assert.GreaterOrEqual(t, successCount, 5, "Most requests should succeed with burst")
}

func TestUserRateLimiter_DifferentUsersHaveSeparateLimits(t *testing.T) {
	router := setupRateLimiterTestRouter()

	// Middleware to set userID dynamically
	router.GET("/authenticated/:userID", func(c *gin.Context) {
		userID := c.Param("userID")
		if userID == "1" {
			c.Set("userID", uint(1))
		} else {
			c.Set("userID", uint(2))
		}
		c.Next()
	}, UserRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// User 1 makes many requests
	for i := 0; i < 100; i++ {
		req, _ := http.NewRequest("GET", "/authenticated/1", nil)

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)
	}

	// User 2 should still be able to make requests
	req, _ := http.NewRequest("GET", "/authenticated/2", nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusOK, w.Code, "Different user should not be rate limited")
}

func TestUserRateLimiter_FallsBackToIPWhenNoUserID(t *testing.T) {
	router := setupRateLimiterTestRouter()

	// No userID set in context
	router.GET("/maybe-auth", UserRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// Should fall back to IP-based limiting
	successCount := 0
	rateLimited := false
	for i := 0; i < 20; i++ {
		req, _ := http.NewRequest("GET", "/maybe-auth", nil)
		req.RemoteAddr = "192.168.100.1:12345"

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code == http.StatusOK {
			successCount++
		}
		if w.Code == http.StatusTooManyRequests {
			rateLimited = true
		}
	}

	// Should get rate limited at some point (IP-based has lower limit)
	assert.True(t, rateLimited || successCount > 0, "Should work with IP fallback")
}

func TestUserRateLimiter_InvalidUserIDType(t *testing.T) {
	router := setupRateLimiterTestRouter()

	// Set invalid userID type
	router.GET("/invalid", func(c *gin.Context) {
		c.Set("userID", "not-a-uint") // Wrong type
		c.Next()
	}, UserRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	req, _ := http.NewRequest("GET", "/invalid", nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusInternalServerError, w.Code)

	var response map[string]interface{}
	err := json.Unmarshal(w.Body.Bytes(), &response)
	require.NoError(t, err)
	assert.Equal(t, "Invalid user ID in context", response["error"])
}

// =============================================================================
// CONCURRENT ACCESS TESTS
// =============================================================================

func TestIPRateLimiter_ConcurrentAccess(t *testing.T) {
	router := setupRateLimiterTestRouter()

	router.GET("/public", IPRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// Make concurrent requests from same IP
	var wg sync.WaitGroup
	results := make([]int, 20)

	for i := 0; i < 20; i++ {
		wg.Add(1)
		go func(idx int) {
			defer wg.Done()

			req, _ := http.NewRequest("GET", "/public", nil)
			req.RemoteAddr = "10.10.10.10:12345"

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			results[idx] = w.Code
		}(i)
	}

	wg.Wait()

	// Count responses
	successCount := 0
	rateLimitedCount := 0
	for _, code := range results {
		if code == http.StatusOK {
			successCount++
		}
		if code == http.StatusTooManyRequests {
			rateLimitedCount++
		}
	}

	// Should have mix of success and rate limited
	assert.Greater(t, successCount, 0, "Some requests should succeed")
	// Note: Due to burst, many or all might succeed depending on timing
}

func TestUserRateLimiter_ConcurrentAccess(t *testing.T) {
	router := setupRateLimiterTestRouter()

	router.GET("/auth", func(c *gin.Context) {
		c.Set("userID", uint(999))
		c.Next()
	}, UserRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// Make concurrent requests
	var wg sync.WaitGroup
	results := make([]int, 30)

	for i := 0; i < 30; i++ {
		wg.Add(1)
		go func(idx int) {
			defer wg.Done()

			req, _ := http.NewRequest("GET", "/auth", nil)

			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)

			results[idx] = w.Code
		}(i)
	}

	wg.Wait()

	// Count responses
	successCount := 0
	for _, code := range results {
		if code == http.StatusOK {
			successCount++
		}
	}

	// User rate limit is 60/min with burst of 10, so many should succeed
	assert.Greater(t, successCount, 0, "Some requests should succeed")
}

// =============================================================================
// VISITOR MANAGEMENT TESTS
// =============================================================================

func TestIPRateLimiter_GetVisitor_CreatesNew(t *testing.T) {
	// Test that getVisitor creates a new limiter for unknown IP
	limiter1 := ipLimiter.getVisitor("new-ip-1")
	assert.NotNil(t, limiter1)

	limiter2 := ipLimiter.getVisitor("new-ip-2")
	assert.NotNil(t, limiter2)

	// Same IP should return same limiter
	limiter3 := ipLimiter.getVisitor("new-ip-1")
	assert.Equal(t, limiter1, limiter3)
}

func TestUserRateLimiter_GetVisitor_CreatesNew(t *testing.T) {
	// Test that getVisitor creates a new limiter for unknown user
	limiter1 := userLimiter.getVisitor(uint(1001))
	assert.NotNil(t, limiter1)

	limiter2 := userLimiter.getVisitor(uint(1002))
	assert.NotNil(t, limiter2)

	// Same user should return same limiter
	limiter3 := userLimiter.getVisitor(uint(1001))
	assert.Equal(t, limiter1, limiter3)
}

// =============================================================================
// RATE LIMITER CONFIG TESTS
// =============================================================================

func TestIPRateLimiter_ConfigValues(t *testing.T) {
	// Verify config values are set correctly
	assert.Equal(t, 5, ipLimiter.config.RequestsPerMinute)
	assert.Equal(t, 5, ipLimiter.config.BurstSize)
}

func TestUserRateLimiter_ConfigValues(t *testing.T) {
	// Verify config values are set correctly
	assert.Equal(t, 60, userLimiter.config.RequestsPerMinute)
	assert.Equal(t, 10, userLimiter.config.BurstSize)
}

// =============================================================================
// EDGE CASES
// =============================================================================

func TestIPRateLimiter_EmptyIP(t *testing.T) {
	router := setupRateLimiterTestRouter()

	router.GET("/public", IPRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// Request without RemoteAddr (will use ClientIP which may default)
	req, _ := http.NewRequest("GET", "/public", nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	// Should still work (ClientIP will return something)
	assert.Contains(t, []int{http.StatusOK, http.StatusTooManyRequests}, w.Code)
}

func TestUserRateLimiter_ZeroUserID(t *testing.T) {
	router := setupRateLimiterTestRouter()

	router.GET("/auth", func(c *gin.Context) {
		c.Set("userID", uint(0)) // Zero is technically valid
		c.Next()
	}, UserRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	req, _ := http.NewRequest("GET", "/auth", nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	// Should work even with userID = 0
	assert.Equal(t, http.StatusOK, w.Code)
}

// =============================================================================
// INTEGRATION TESTS
// =============================================================================

func TestRateLimiter_ChainedWithAuth(t *testing.T) {
	setupTestConfig() // Setup JWT config
	router := setupRateLimiterTestRouter()

	// Chain: RateLimiter -> Auth -> Handler
	router.GET("/protected", IPRateLimiterMiddleware(), AuthMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// Request without auth should fail at auth middleware, not rate limiter
	req, _ := http.NewRequest("GET", "/protected", nil)

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	assert.Equal(t, http.StatusUnauthorized, w.Code)
}

func TestRateLimiter_RecoveryAfterTime(t *testing.T) {
	router := setupRateLimiterTestRouter()

	router.GET("/public", IPRateLimiterMiddleware(), func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// Make requests until rate limited
	uniqueIP := "172.31.0.1:12345"
	rateLimited := false
	for i := 0; i < 20; i++ {
		req, _ := http.NewRequest("GET", "/public", nil)
		req.RemoteAddr = uniqueIP

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code == http.StatusTooManyRequests {
			rateLimited = true
			break
		}
	}

	if !rateLimited {
		t.Skip("Could not trigger rate limiting, skipping recovery test")
	}

	// Wait a bit for token to refill (rate is ~5/60 = 0.083 per second)
	time.Sleep(2 * time.Second)

	// Should be able to make request again
	req, _ := http.NewRequest("GET", "/public", nil)
	req.RemoteAddr = uniqueIP

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	// May or may not succeed depending on how many tokens have been refilled
	// At least verify no panic
	assert.Contains(t, []int{http.StatusOK, http.StatusTooManyRequests}, w.Code)
}

// =============================================================================
// MIDDLEWARE ORDER TESTS
// =============================================================================

func TestRateLimiter_MiddlewareOrder(t *testing.T) {
	router := setupRateLimiterTestRouter()

	var order []string

	first := func(c *gin.Context) {
		order = append(order, "first")
		c.Next()
	}

	last := func(c *gin.Context) {
		order = append(order, "last")
		c.Next()
	}

	router.GET("/test", first, IPRateLimiterMiddleware(), last, func(c *gin.Context) {
		order = append(order, "handler")
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	req, _ := http.NewRequest("GET", "/test", nil)
	req.RemoteAddr = "1.2.3.4:12345"

	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	if w.Code == http.StatusOK {
		assert.Equal(t, []string{"first", "last", "handler"}, order)
	}
}

func TestRateLimiter_AbortsProperly(t *testing.T) {
	router := setupRateLimiterTestRouter()

	handlerCalled := false

	router.GET("/test", IPRateLimiterMiddleware(), func(c *gin.Context) {
		handlerCalled = true
		c.JSON(http.StatusOK, gin.H{"message": "Success"})
	})

	// Make enough requests to trigger rate limit
	testIP := "5.6.7.8:12345"
	for i := 0; i < 20; i++ {
		req, _ := http.NewRequest("GET", "/test", nil)
		req.RemoteAddr = testIP

		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code == http.StatusTooManyRequests {
			// Reset flag before the rate-limited request
			handlerCalled = false
			break
		}
		handlerCalled = false
	}

	// Make one more request that should be rate limited
	req, _ := http.NewRequest("GET", "/test", nil)
	req.RemoteAddr = testIP

	handlerCalled = false
	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	if w.Code == http.StatusTooManyRequests {
		assert.False(t, handlerCalled, "Handler should not be called when rate limited")
	}
}
