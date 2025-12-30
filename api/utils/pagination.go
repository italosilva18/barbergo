package utils

import (
	"math"
	"strconv"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"
)

// PaginationParams holds pagination parameters
type PaginationParams struct {
	Page     int `json:"page"`
	PageSize int `json:"page_size"`
	Total    int64 `json:"total"`
	TotalPages int `json:"total_pages"`
}

// PaginationResponse wraps data with pagination metadata
type PaginationResponse struct {
	Data       interface{}       `json:"data"`
	Pagination PaginationParams  `json:"pagination"`
}

// GetPaginationParams extracts pagination parameters from query string
func GetPaginationParams(c *gin.Context) PaginationParams {
	page := 1
	pageSize := 10 // Default page size

	if p, err := strconv.Atoi(c.DefaultQuery("page", "1")); err == nil && p > 0 {
		page = p
	}

	if ps, err := strconv.Atoi(c.DefaultQuery("page_size", "10")); err == nil && ps > 0 && ps <= 100 {
		pageSize = ps
	}

	return PaginationParams{
		Page:     page,
		PageSize: pageSize,
	}
}

// Paginate applies pagination to a GORM query
func Paginate(params PaginationParams) func(db *gorm.DB) *gorm.DB {
	return func(db *gorm.DB) *gorm.DB {
		offset := (params.Page - 1) * params.PageSize
		return db.Offset(offset).Limit(params.PageSize)
	}
}

// CalculatePaginationMeta calculates pagination metadata
func CalculatePaginationMeta(params PaginationParams, total int64) PaginationParams {
	params.Total = total
	params.TotalPages = int(math.Ceil(float64(total) / float64(params.PageSize)))

	if params.TotalPages == 0 {
		params.TotalPages = 1
	}

	return params
}

// CreatePaginatedResponse creates a paginated response
func CreatePaginatedResponse(data interface{}, params PaginationParams, total int64) PaginationResponse {
	paginationMeta := CalculatePaginationMeta(params, total)

	return PaginationResponse{
		Data:       data,
		Pagination: paginationMeta,
	}
}
