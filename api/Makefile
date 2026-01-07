# Makefile for BarberGo API
# Testing commands and utilities

.PHONY: test test-verbose test-coverage test-race test-controllers test-middleware test-integration clean help

# Default target
.DEFAULT_GOAL := help

# Go parameters
GOCMD=go
GOTEST=$(GOCMD) test
GOCOVER=$(GOCMD) tool cover
GOGET=$(GOCMD) get
GOMOD=$(GOCMD) mod

# Test parameters
TEST_FLAGS=-v
COVERAGE_FILE=coverage.out
COVERAGE_HTML=coverage.html

## help: Show this help message
help:
	@echo "BarberGo API - Test Commands"
	@echo ""
	@echo "Usage:"
	@echo "  make [target]"
	@echo ""
	@echo "Targets:"
	@awk '/^[a-zA-Z\-\_0-9]+:/ { \
		helpMessage = match(lastLine, /^## (.*)/); \
		if (helpMessage) { \
			helpCommand = substr($$1, 0, index($$1, ":")-1); \
			helpMessage = substr(lastLine, RSTART + 3, RLENGTH); \
			printf "  %-20s %s\n", helpCommand, helpMessage; \
		} \
	} \
	{ lastLine = $$0 }' $(MAKEFILE_LIST)

## test: Run all tests
test:
	@echo "Running all tests..."
	$(GOTEST) ./... $(TEST_FLAGS)

## test-short: Run tests in short mode (skip slow tests)
test-short:
	@echo "Running tests in short mode..."
	$(GOTEST) -short ./... $(TEST_FLAGS)

## test-verbose: Run all tests with verbose output
test-verbose:
	@echo "Running all tests with verbose output..."
	$(GOTEST) ./... -v

## test-coverage: Run tests with coverage report
test-coverage:
	@echo "Running tests with coverage..."
	$(GOTEST) ./... -coverprofile=$(COVERAGE_FILE) -covermode=atomic
	@echo ""
	@echo "Coverage Summary:"
	$(GOCOVER) -func=$(COVERAGE_FILE)
	@echo ""
	@echo "Coverage report generated: $(COVERAGE_FILE)"

## test-coverage-html: Generate HTML coverage report
test-coverage-html: test-coverage
	@echo "Generating HTML coverage report..."
	$(GOCOVER) -html=$(COVERAGE_FILE) -o $(COVERAGE_HTML)
	@echo "HTML coverage report generated: $(COVERAGE_HTML)"

## test-race: Run tests with race detector
test-race:
	@echo "Running tests with race detector..."
	$(GOTEST) ./... -race $(TEST_FLAGS)

## test-controllers: Run only controller tests
test-controllers:
	@echo "Running controller tests..."
	$(GOTEST) ./controllers/... $(TEST_FLAGS)

## test-middleware: Run only middleware tests
test-middleware:
	@echo "Running middleware tests..."
	$(GOTEST) ./middleware/... $(TEST_FLAGS)

## test-utils: Run only utils tests
test-utils:
	@echo "Running utils tests..."
	$(GOTEST) ./utils/... $(TEST_FLAGS)

## test-integration: Run integration tests
test-integration:
	@echo "Running integration tests..."
	$(GOTEST) ./tests/... $(TEST_FLAGS)

## test-auth: Run authentication related tests
test-auth:
	@echo "Running authentication tests..."
	$(GOTEST) ./controllers/... -run "Auth|Login|Signup|Token|Password" $(TEST_FLAGS)
	$(GOTEST) ./middleware/... -run "JWT|Auth" $(TEST_FLAGS)

## test-rbac: Run RBAC related tests
test-rbac:
	@echo "Running RBAC tests..."
	$(GOTEST) ./middleware/... -run "Role|RBAC|Admin|Barber" $(TEST_FLAGS)

## test-appointment: Run appointment related tests
test-appointment:
	@echo "Running appointment tests..."
	$(GOTEST) ./controllers/... -run "Appointment" $(TEST_FLAGS)

## test-service: Run service related tests
test-service:
	@echo "Running service tests..."
	$(GOTEST) ./controllers/... -run "Service" $(TEST_FLAGS)

## test-rate-limit: Run rate limiter tests
test-rate-limit:
	@echo "Running rate limiter tests..."
	$(GOTEST) ./middleware/... -run "RateLimit" $(TEST_FLAGS)

## test-specific: Run specific test by name (usage: make test-specific TEST=TestName)
test-specific:
	@if [ -z "$(TEST)" ]; then \
		echo "Usage: make test-specific TEST=TestName"; \
		exit 1; \
	fi
	@echo "Running test: $(TEST)"
	$(GOTEST) ./... -run $(TEST) $(TEST_FLAGS)

## test-package: Run tests for specific package (usage: make test-package PKG=controllers)
test-package:
	@if [ -z "$(PKG)" ]; then \
		echo "Usage: make test-package PKG=package_name"; \
		exit 1; \
	fi
	@echo "Running tests for package: $(PKG)"
	$(GOTEST) ./$(PKG)/... $(TEST_FLAGS)

## test-bench: Run benchmark tests
test-bench:
	@echo "Running benchmark tests..."
	$(GOTEST) ./... -bench=. -benchmem

## test-ci: Run tests suitable for CI environment
test-ci:
	@echo "Running CI tests..."
	$(GOTEST) ./... -v -race -coverprofile=$(COVERAGE_FILE) -covermode=atomic
	$(GOCOVER) -func=$(COVERAGE_FILE) | tail -1

## test-watch: Run tests in watch mode (requires entr)
test-watch:
	@echo "Watching for file changes..."
	@which entr > /dev/null || (echo "Please install entr: brew install entr / apt-get install entr" && exit 1)
	find . -name '*.go' | entr -c $(GOTEST) ./... $(TEST_FLAGS)

## coverage-threshold: Check if coverage meets threshold (default 70%)
coverage-threshold:
	@echo "Checking coverage threshold..."
	@$(GOTEST) ./... -coverprofile=$(COVERAGE_FILE) -covermode=atomic > /dev/null 2>&1
	@COVERAGE=$$($(GOCOVER) -func=$(COVERAGE_FILE) | tail -1 | awk '{print $$3}' | sed 's/%//'); \
	THRESHOLD=$${THRESHOLD:-70}; \
	if [ $$(echo "$$COVERAGE >= $$THRESHOLD" | bc -l) -eq 1 ]; then \
		echo "Coverage $$COVERAGE% meets threshold $$THRESHOLD%"; \
	else \
		echo "Coverage $$COVERAGE% below threshold $$THRESHOLD%"; \
		exit 1; \
	fi

## clean: Remove generated files
clean:
	@echo "Cleaning up..."
	rm -f $(COVERAGE_FILE) $(COVERAGE_HTML)
	rm -f test.db test_*.db
	rm -f *.test
	$(GOCMD) clean -testcache

## deps: Download dependencies
deps:
	@echo "Downloading dependencies..."
	$(GOMOD) download
	$(GOMOD) verify

## deps-update: Update dependencies
deps-update:
	@echo "Updating dependencies..."
	$(GOMOD) tidy
	$(GOGET) -u ./...
	$(GOMOD) tidy

## lint: Run linter (requires golangci-lint)
lint:
	@echo "Running linter..."
	@which golangci-lint > /dev/null || (echo "Please install golangci-lint" && exit 1)
	golangci-lint run ./...

## fmt: Format code
fmt:
	@echo "Formatting code..."
	$(GOCMD) fmt ./...

## vet: Run go vet
vet:
	@echo "Running go vet..."
	$(GOCMD) vet ./...

## check: Run all code quality checks
check: fmt vet lint test

## pre-commit: Run pre-commit checks
pre-commit: fmt vet test-short
	@echo "Pre-commit checks passed!"

# Windows-compatible targets
.PHONY: test-win test-coverage-win clean-win

## test-win: Run all tests (Windows)
test-win:
	@echo Running all tests...
	go test ./... -v

## test-coverage-win: Run tests with coverage (Windows)
test-coverage-win:
	@echo Running tests with coverage...
	go test ./... -coverprofile=coverage.out -covermode=atomic
	go tool cover -func=coverage.out

## clean-win: Clean generated files (Windows)
clean-win:
	@echo Cleaning up...
	-del /f coverage.out coverage.html 2>nul
	-del /f test.db test_*.db 2>nul
	go clean -testcache
