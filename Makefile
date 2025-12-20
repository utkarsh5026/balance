# ==============================================================================
# Balance Load Balancer - Makefile
# ==============================================================================

# Project variables
PROJECT_NAME := balance
MODULE_NAME := github.com/utkarsh5026/balance
MAIN_PATH := ./cmd/balance
BINARY_NAME := balance
BUILD_DIR := ./build
COVERAGE_DIR := ./coverage
GO_FILES := $(shell find . -type f -name '*.go' -not -path "./vendor/*")

# Version information
VERSION := $(shell git describe --tags --always --dirty 2>/dev/null || echo "dev")
COMMIT := $(shell git rev-parse --short HEAD 2>/dev/null || echo "unknown")
BUILD_TIME := $(shell date -u +"%Y-%m-%dT%H:%M:%SZ")

# Build flags
LDFLAGS := -ldflags "-X main.Version=$(VERSION) -X main.Commit=$(COMMIT) -X main.BuildTime=$(BUILD_TIME)"
BUILD_FLAGS := -v $(LDFLAGS)

# Test flags
TEST_FLAGS := -v -race -coverprofile=$(COVERAGE_DIR)/coverage.out -covermode=atomic
BENCH_FLAGS := -bench=. -benchmem -benchtime=5s

# Color output
ifeq ($(OS),Windows_NT)
	# Windows doesn't support ANSI colors by default in older terminals
	COLOR_RESET :=
	COLOR_GREEN :=
	COLOR_BLUE :=
	COLOR_YELLOW :=
	COLOR_RED :=
	COLOR_CYAN :=
	COLOR_BOLD :=
else
	COLOR_RESET := \033[0m
	COLOR_GREEN := \033[32m
	COLOR_BLUE := \033[34m
	COLOR_YELLOW := \033[33m
	COLOR_RED := \033[31m
	COLOR_CYAN := \033[36m
	COLOR_BOLD := \033[1m
endif

# ==============================================================================
# Targets
# ==============================================================================

.PHONY: help
help: ## Display this help message
	@echo "$(COLOR_BOLD)$(COLOR_CYAN)"
	@echo "╔══════════════════════════════════════════════════════════════╗"
	@echo "║                                                              ║"
	@echo "║               Balance Load Balancer - Makefile               ║"
	@echo "║                                                              ║"
	@echo "╚══════════════════════════════════════════════════════════════╝"
	@echo "$(COLOR_RESET)"
	@echo ""
	@echo "$(COLOR_BOLD)Quick Start:$(COLOR_RESET)"
	@echo "  $(COLOR_YELLOW)make build$(COLOR_RESET)        - Build the binary"
	@echo "  $(COLOR_YELLOW)make test$(COLOR_RESET)         - Run all tests"
	@echo "  $(COLOR_YELLOW)make run$(COLOR_RESET)          - Run the server"
	@echo "  $(COLOR_YELLOW)make ci$(COLOR_RESET)           - Run full CI pipeline"
	@echo ""
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)📦 Build Targets$(COLOR_RESET)"
	@echo "  $(COLOR_GREEN)build$(COLOR_RESET)               Build the binary"
	@echo "  $(COLOR_GREEN)build-all$(COLOR_RESET)           Build binaries for all platforms"
	@echo "  $(COLOR_GREEN)install$(COLOR_RESET)             Install the binary to \$$GOPATH/bin"
	@echo "  $(COLOR_GREEN)clean$(COLOR_RESET)               Remove build artifacts and coverage files"
	@echo ""
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)🚀 Development Targets$(COLOR_RESET)"
	@echo "  $(COLOR_GREEN)run$(COLOR_RESET)                 Build and run the server with example config"
	@echo "  $(COLOR_GREEN)run-dev$(COLOR_RESET)             Run without building (using go run)"
	@echo "  $(COLOR_GREEN)watch$(COLOR_RESET)               Watch for changes and rebuild"
	@echo ""
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)🧪 Testing Targets$(COLOR_RESET)"
	@echo "  $(COLOR_GREEN)test$(COLOR_RESET)                Run all tests with race detection and coverage"
	@echo "  $(COLOR_GREEN)test-short$(COLOR_RESET)          Run tests without integration tests"
	@echo "  $(COLOR_GREEN)test-verbose$(COLOR_RESET)        Run tests with verbose output"
	@echo "  $(COLOR_GREEN)test-integration$(COLOR_RESET)    Run integration tests only"
	@echo "  $(COLOR_GREEN)test-race$(COLOR_RESET)           Run tests with race detector"
	@echo "  $(COLOR_GREEN)test-coverage$(COLOR_RESET)       Run tests and show coverage report"
	@echo "  $(COLOR_GREEN)coverage$(COLOR_RESET)            Generate and open coverage report"
	@echo "  $(COLOR_GREEN)coverage-report$(COLOR_RESET)     Display coverage summary"
	@echo "  $(COLOR_GREEN)bench$(COLOR_RESET)               Run benchmarks"
	@echo "  $(COLOR_GREEN)bench-all$(COLOR_RESET)           Run all benchmarks in the project"
	@echo ""
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)✨ Code Quality Targets$(COLOR_RESET)"
	@echo "  $(COLOR_GREEN)fmt$(COLOR_RESET)                 Format code with gofmt"
	@echo "  $(COLOR_GREEN)fmt-check$(COLOR_RESET)           Check if code is formatted"
	@echo "  $(COLOR_GREEN)goimports$(COLOR_RESET)           Organize imports"
	@echo "  $(COLOR_GREEN)vet$(COLOR_RESET)                 Run go vet"
	@echo "  $(COLOR_GREEN)lint$(COLOR_RESET)                Run golangci-lint"
	@echo "  $(COLOR_GREEN)staticcheck$(COLOR_RESET)         Run staticcheck static analysis"
	@echo "  $(COLOR_GREEN)check$(COLOR_RESET)               Run all code quality checks"
	@echo ""
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)🔒 Security & Vulnerability$(COLOR_RESET)"
	@echo "  $(COLOR_GREEN)security$(COLOR_RESET)            Run all security scans"
	@echo "  $(COLOR_GREEN)gosec$(COLOR_RESET)               Run gosec security scanner"
	@echo "  $(COLOR_GREEN)vuln$(COLOR_RESET)                Check for known vulnerabilities"
	@echo "  $(COLOR_GREEN)audit$(COLOR_RESET)               Audit dependencies"
	@echo ""
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)📊 Code Metrics$(COLOR_RESET)"
	@echo "  $(COLOR_GREEN)complexity$(COLOR_RESET)          Analyze cyclomatic complexity"
	@echo "  $(COLOR_GREEN)cognitive$(COLOR_RESET)           Analyze cognitive complexity"
	@echo "  $(COLOR_GREEN)metrics$(COLOR_RESET)             Show all code metrics"
	@echo "  $(COLOR_GREEN)coverage-report$(COLOR_RESET)     Display coverage summary"
	@echo "  $(COLOR_GREEN)coverage-upload$(COLOR_RESET)     Upload coverage to Codecov"
	@echo ""
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)📚 Dependency Targets$(COLOR_RESET)"
	@echo "  $(COLOR_GREEN)deps$(COLOR_RESET)                Download and verify dependencies"
	@echo "  $(COLOR_GREEN)deps-update$(COLOR_RESET)         Update all dependencies"
	@echo "  $(COLOR_GREEN)deps-tidy$(COLOR_RESET)           Tidy go.mod and go.sum"
	@echo "  $(COLOR_GREEN)deps-graph$(COLOR_RESET)          Show dependency graph"
	@echo ""
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)🛠️  Tools & Docker$(COLOR_RESET)"
	@echo "  $(COLOR_GREEN)install-tools$(COLOR_RESET)       Install all development tools"
	@echo "  $(COLOR_GREEN)install-tools-list$(COLOR_RESET)  List available tools"
	@echo "  $(COLOR_GREEN)docker-build$(COLOR_RESET)        Build Docker image"
	@echo ""
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)⚡ CI/CD Pipeline$(COLOR_RESET)"
	@echo "  $(COLOR_GREEN)ci$(COLOR_RESET) / $(COLOR_GREEN)ci-full$(COLOR_RESET)        Run complete CI pipeline"
	@echo "  $(COLOR_GREEN)ci-quick$(COLOR_RESET)            Quick CI checks"
	@echo "  $(COLOR_GREEN)ci-deps$(COLOR_RESET)             CI: Verify dependencies"
	@echo "  $(COLOR_GREEN)ci-lint$(COLOR_RESET)             CI: Linting checks"
	@echo "  $(COLOR_GREEN)ci-test$(COLOR_RESET)             CI: Run all tests"
	@echo "  $(COLOR_GREEN)ci-security$(COLOR_RESET)         CI: Security scans"
	@echo "  $(COLOR_GREEN)ci-build$(COLOR_RESET)            CI: Build verification"
	@echo "  $(COLOR_GREEN)pre-commit$(COLOR_RESET)          Run pre-commit hooks"
	@echo "  $(COLOR_GREEN)pre-push$(COLOR_RESET)            Run pre-push checks"
	@echo "  $(COLOR_GREEN)verify$(COLOR_RESET)              Verify build on current platform"
	@echo ""
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)🔧 Utilities$(COLOR_RESET)"
	@echo "  $(COLOR_GREEN)info$(COLOR_RESET)                Display project information"
	@echo "  $(COLOR_GREEN)clean-all$(COLOR_RESET)           Deep clean (including cache)"
	@echo "  $(COLOR_GREEN)todo$(COLOR_RESET)                Show TODO/FIXME/BUG comments"
	@echo "  $(COLOR_GREEN)lines$(COLOR_RESET)               Count lines of code"
	@echo ""
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)⚡ Quick Aliases$(COLOR_RESET)"
	@echo "  $(COLOR_GREEN)b$(COLOR_RESET) / $(COLOR_GREEN)t$(COLOR_RESET) / $(COLOR_GREEN)r$(COLOR_RESET) / $(COLOR_GREEN)c$(COLOR_RESET)          Shortcuts for build/test/run/clean"
	@echo ""

.DEFAULT_GOAL := help

# ==============================================================================
# Build Targets
# ==============================================================================

.PHONY: build
build: ## Build the binary
	@echo "$(COLOR_BLUE)Building $(PROJECT_NAME)...$(COLOR_RESET)"
	@mkdir -p $(BUILD_DIR)
	@go build $(BUILD_FLAGS) -o $(BUILD_DIR)/$(BINARY_NAME) $(MAIN_PATH)
	@echo "$(COLOR_GREEN)✓ Build complete: $(BUILD_DIR)/$(BINARY_NAME)$(COLOR_RESET)"
	@echo "$(COLOR_CYAN)  Version: $(VERSION)$(COLOR_RESET)"
	@echo "$(COLOR_CYAN)  Commit:  $(COMMIT)$(COLOR_RESET)"

.PHONY: build-all
build-all: ## Build binaries for all platforms
	@echo "$(COLOR_BLUE)Building for all platforms...$(COLOR_RESET)"
	@mkdir -p $(BUILD_DIR)
	@echo "$(COLOR_YELLOW)→ Building for Linux (amd64)...$(COLOR_RESET)"
	@GOOS=linux GOARCH=amd64 go build $(BUILD_FLAGS) -o $(BUILD_DIR)/$(BINARY_NAME)-linux-amd64 $(MAIN_PATH)
	@echo "$(COLOR_YELLOW)→ Building for Linux (arm64)...$(COLOR_RESET)"
	@GOOS=linux GOARCH=arm64 go build $(BUILD_FLAGS) -o $(BUILD_DIR)/$(BINARY_NAME)-linux-arm64 $(MAIN_PATH)
	@echo "$(COLOR_YELLOW)→ Building for macOS (amd64)...$(COLOR_RESET)"
	@GOOS=darwin GOARCH=amd64 go build $(BUILD_FLAGS) -o $(BUILD_DIR)/$(BINARY_NAME)-darwin-amd64 $(MAIN_PATH)
	@echo "$(COLOR_YELLOW)→ Building for macOS (arm64)...$(COLOR_RESET)"
	@GOOS=darwin GOARCH=arm64 go build $(BUILD_FLAGS) -o $(BUILD_DIR)/$(BINARY_NAME)-darwin-arm64 $(MAIN_PATH)
	@echo "$(COLOR_YELLOW)→ Building for Windows (amd64)...$(COLOR_RESET)"
	@GOOS=windows GOARCH=amd64 go build $(BUILD_FLAGS) -o $(BUILD_DIR)/$(BINARY_NAME)-windows-amd64.exe $(MAIN_PATH)
	@echo "$(COLOR_GREEN)✓ All builds complete!$(COLOR_RESET)"

.PHONY: install
install: ## Install the binary to $GOPATH/bin
	@echo "$(COLOR_BLUE)Installing $(PROJECT_NAME)...$(COLOR_RESET)"
	@go install $(BUILD_FLAGS) $(MAIN_PATH)
	@echo "$(COLOR_GREEN)✓ Installed to $(shell go env GOPATH)/bin/$(BINARY_NAME)$(COLOR_RESET)"

.PHONY: clean
clean: ## Remove build artifacts and coverage files
	@echo "$(COLOR_BLUE)Cleaning up...$(COLOR_RESET)"
	@rm -rf $(BUILD_DIR) $(COVERAGE_DIR)
	@rm -f coverage.out
	@find . -type f -name '*.test' -delete
	@find . -type f -name '*.out' -delete
	@echo "$(COLOR_GREEN)✓ Cleanup complete$(COLOR_RESET)"

# ==============================================================================
# Development Targets
# ==============================================================================

.PHONY: run
run: build ## Build and run the server with example config
	@echo "$(COLOR_BLUE)Starting $(PROJECT_NAME) server...$(COLOR_RESET)"
	@if [ -f "config/example.yaml" ]; then \
		$(BUILD_DIR)/$(BINARY_NAME) -config config/example.yaml; \
	else \
		echo "$(COLOR_RED)Error: config/example.yaml not found$(COLOR_RESET)"; \
		exit 1; \
	fi

.PHONY: run-dev
run-dev: ## Run without building (using go run)
	@echo "$(COLOR_BLUE)Running $(PROJECT_NAME) in dev mode...$(COLOR_RESET)"
	@go run $(MAIN_PATH) -config config/example.yaml

.PHONY: watch
watch: ## Watch for changes and rebuild (requires entr or similar)
	@echo "$(COLOR_BLUE)Watching for changes...$(COLOR_RESET)"
	@echo "$(COLOR_YELLOW)Press Ctrl+C to stop$(COLOR_RESET)"
	@find . -name '*.go' | entr -r make run-dev

# ==============================================================================
# Testing Targets
# ==============================================================================

.PHONY: test
test: ## Run all tests with race detection and coverage
	@echo "$(COLOR_BLUE)Running tests...$(COLOR_RESET)"
	@mkdir -p $(COVERAGE_DIR)
	@go test $(TEST_FLAGS) ./...
	@echo "$(COLOR_GREEN)✓ All tests passed$(COLOR_RESET)"

.PHONY: test-short
test-short: ## Run tests without integration tests
	@echo "$(COLOR_BLUE)Running short tests...$(COLOR_RESET)"
	@go test -short -v ./...
	@echo "$(COLOR_GREEN)✓ Short tests passed$(COLOR_RESET)"

.PHONY: test-verbose
test-verbose: ## Run tests with verbose output
	@echo "$(COLOR_BLUE)Running tests (verbose)...$(COLOR_RESET)"
	@mkdir -p $(COVERAGE_DIR)
	@go test -v -race -coverprofile=$(COVERAGE_DIR)/coverage.out -covermode=atomic ./... | \
		grep -v "no test files" || true
	@echo "$(COLOR_GREEN)✓ Tests complete$(COLOR_RESET)"

.PHONY: test-integration
test-integration: ## Run integration tests only
	@echo "$(COLOR_BLUE)Running integration tests...$(COLOR_RESET)"
	@go test -v -run Integration ./...
	@echo "$(COLOR_GREEN)✓ Integration tests passed$(COLOR_RESET)"

.PHONY: test-race
test-race: ## Run tests with race detector
	@echo "$(COLOR_BLUE)Running race detection tests...$(COLOR_RESET)"
	@go test -race -short ./...
	@echo "$(COLOR_GREEN)✓ No race conditions detected$(COLOR_RESET)"

.PHONY: test-coverage
test-coverage: test coverage-report ## Run tests and show coverage report

.PHONY: coverage
coverage: test ## Generate and open coverage report
	@echo "$(COLOR_BLUE)Generating coverage report...$(COLOR_RESET)"
	@mkdir -p $(COVERAGE_DIR)
	@go tool cover -html=$(COVERAGE_DIR)/coverage.out -o $(COVERAGE_DIR)/coverage.html
	@echo "$(COLOR_GREEN)✓ Coverage report: $(COVERAGE_DIR)/coverage.html$(COLOR_RESET)"

.PHONY: coverage-report
coverage-report: ## Display coverage summary
	@if [ -f "$(COVERAGE_DIR)/coverage.out" ]; then \
		echo "$(COLOR_BLUE)Coverage Summary:$(COLOR_RESET)"; \
		go tool cover -func=$(COVERAGE_DIR)/coverage.out | tail -1; \
	else \
		echo "$(COLOR_RED)No coverage file found. Run 'make test' first.$(COLOR_RESET)"; \
	fi

.PHONY: bench
bench: ## Run benchmarks
	@echo "$(COLOR_BLUE)Running benchmarks...$(COLOR_RESET)"
	@go test $(BENCH_FLAGS) ./pkg/balance/...
	@echo "$(COLOR_GREEN)✓ Benchmarks complete$(COLOR_RESET)"

.PHONY: bench-all
bench-all: ## Run all benchmarks in the project
	@echo "$(COLOR_BLUE)Running all benchmarks...$(COLOR_RESET)"
	@go test $(BENCH_FLAGS) ./...
	@echo "$(COLOR_GREEN)✓ All benchmarks complete$(COLOR_RESET)"

# ==============================================================================
# Code Quality Targets
# ==============================================================================

.PHONY: fmt
fmt: ## Format code with gofmt
	@echo "$(COLOR_BLUE)Formatting code...$(COLOR_RESET)"
	@gofmt -s -w $(GO_FILES)
	@echo "$(COLOR_GREEN)✓ Code formatted$(COLOR_RESET)"

.PHONY: fmt-check
fmt-check: ## Check if code is formatted
	@echo "$(COLOR_BLUE)Checking code formatting...$(COLOR_RESET)"
	@output=$$(gofmt -s -l $(GO_FILES)); \
	if [ -n "$$output" ]; then \
		echo "$(COLOR_RED)The following files are not formatted:$(COLOR_RESET)"; \
		echo "$$output"; \
		exit 1; \
	fi
	@echo "$(COLOR_GREEN)✓ All files are properly formatted$(COLOR_RESET)"

.PHONY: vet
vet: ## Run go vet
	@echo "$(COLOR_BLUE)Running go vet...$(COLOR_RESET)"
	@go vet ./...
	@echo "$(COLOR_GREEN)✓ No issues found$(COLOR_RESET)"

.PHONY: lint
lint: ## Run golangci-lint (requires golangci-lint installed)
	@echo "$(COLOR_BLUE)Running golangci-lint...$(COLOR_RESET)"
	@if command -v golangci-lint >/dev/null 2>&1; then \
		golangci-lint run --timeout=5m; \
		echo "$(COLOR_GREEN)✓ Linting complete$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_YELLOW)⚠ golangci-lint not installed. Run 'make install-tools' to install it.$(COLOR_RESET)"; \
	fi

.PHONY: check
check: fmt-check vet lint ## Run all code quality checks

.PHONY: staticcheck
staticcheck: ## Run staticcheck static analysis
	@echo "$(COLOR_BLUE)Running staticcheck...$(COLOR_RESET)"
	@if command -v staticcheck >/dev/null 2>&1; then \
		staticcheck ./...; \
		echo "$(COLOR_GREEN)✓ Static analysis complete$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_YELLOW)⚠ staticcheck not installed. Run 'make install-tools' to install it.$(COLOR_RESET)"; \
	fi

.PHONY: goimports
goimports: ## Run goimports to organize imports
	@echo "$(COLOR_BLUE)Running goimports...$(COLOR_RESET)"
	@if command -v goimports >/dev/null 2>&1; then \
		goimports -w $(GO_FILES); \
		echo "$(COLOR_GREEN)✓ Imports organized$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_YELLOW)⚠ goimports not installed. Run 'make install-tools' to install it.$(COLOR_RESET)"; \
	fi

.PHONY: goimports-check
goimports-check: ## Check if imports are properly formatted
	@echo "$(COLOR_BLUE)Checking import formatting...$(COLOR_RESET)"
	@if command -v goimports >/dev/null 2>&1; then \
		output=$$(goimports -l $(GO_FILES)); \
		if [ -n "$$output" ]; then \
			echo "$(COLOR_RED)The following files have unformatted imports:$(COLOR_RESET)"; \
			echo "$$output"; \
			exit 1; \
		fi; \
		echo "$(COLOR_GREEN)✓ All imports properly formatted$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_YELLOW)⚠ goimports not installed. Run 'make install-tools' to install it.$(COLOR_RESET)"; \
	fi

# ==============================================================================
# Security & Vulnerability Scanning
# ==============================================================================

.PHONY: security
security: gosec vuln ## Run all security scans

.PHONY: gosec
gosec: ## Run gosec security scanner
	@echo "$(COLOR_BLUE)Running gosec security scanner...$(COLOR_RESET)"
	@if command -v gosec >/dev/null 2>&1; then \
		gosec -fmt=colored -exclude-generated ./...; \
		echo "$(COLOR_GREEN)✓ Security scan complete$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_YELLOW)⚠ gosec not installed. Run 'make install-tools' to install it.$(COLOR_RESET)"; \
	fi

.PHONY: vuln
vuln: ## Run Go vulnerability check
	@echo "$(COLOR_BLUE)Checking for known vulnerabilities...$(COLOR_RESET)"
	@if command -v govulncheck >/dev/null 2>&1; then \
		govulncheck ./...; \
		echo "$(COLOR_GREEN)✓ Vulnerability check complete$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_YELLOW)⚠ govulncheck not installed. Run 'make install-tools' to install it.$(COLOR_RESET)"; \
	fi

.PHONY: audit
audit: ## Audit dependencies for vulnerabilities
	@echo "$(COLOR_BLUE)Auditing dependencies...$(COLOR_RESET)"
	@go list -json -m all | nancy sleuth 2>/dev/null || \
		echo "$(COLOR_YELLOW)⚠ nancy not installed for dependency audit$(COLOR_RESET)"

# ==============================================================================
# Dependency Targets
# ==============================================================================

.PHONY: deps
deps: ## Download and verify dependencies
	@echo "$(COLOR_BLUE)Downloading dependencies...$(COLOR_RESET)"
	@go mod download
	@echo "$(COLOR_BLUE)Verifying dependencies...$(COLOR_RESET)"
	@go mod verify
	@echo "$(COLOR_GREEN)✓ Dependencies ready$(COLOR_RESET)"

.PHONY: deps-update
deps-update: ## Update all dependencies
	@echo "$(COLOR_BLUE)Updating dependencies...$(COLOR_RESET)"
	@go get -u ./...
	@go mod tidy
	@echo "$(COLOR_GREEN)✓ Dependencies updated$(COLOR_RESET)"

.PHONY: deps-tidy
deps-tidy: ## Tidy go.mod and go.sum
	@echo "$(COLOR_BLUE)Tidying dependencies...$(COLOR_RESET)"
	@go mod tidy
	@echo "$(COLOR_GREEN)✓ Dependencies tidied$(COLOR_RESET)"

.PHONY: deps-graph
deps-graph: ## Show dependency graph
	@echo "$(COLOR_BLUE)Dependency graph:$(COLOR_RESET)"
	@go mod graph

# ==============================================================================
# Tool Installation Targets
# ==============================================================================

.PHONY: install-tools
install-tools: ## Install development tools
	@echo "$(COLOR_BLUE)Installing development tools...$(COLOR_RESET)"
	@echo "$(COLOR_YELLOW)→ Installing golangci-lint...$(COLOR_RESET)"
	@go install github.com/golangci/golangci-lint/cmd/golangci-lint@latest
	@echo "$(COLOR_YELLOW)→ Installing goimports...$(COLOR_RESET)"
	@go install golang.org/x/tools/cmd/goimports@latest
	@echo "$(COLOR_YELLOW)→ Installing staticcheck...$(COLOR_RESET)"
	@go install honnef.co/go/tools/cmd/staticcheck@latest
	@echo "$(COLOR_YELLOW)→ Installing gosec...$(COLOR_RESET)"
	@go install github.com/securego/gosec/v2/cmd/gosec@latest
	@echo "$(COLOR_YELLOW)→ Installing govulncheck...$(COLOR_RESET)"
	@go install golang.org/x/vuln/cmd/govulncheck@latest
	@echo "$(COLOR_YELLOW)→ Installing gocyclo...$(COLOR_RESET)"
	@go install github.com/fzipp/gocyclo/cmd/gocyclo@latest
	@echo "$(COLOR_YELLOW)→ Installing gocognit...$(COLOR_RESET)"
	@go install github.com/uudashr/gocognit/cmd/gocognit@latest
	@echo "$(COLOR_GREEN)✓ All tools installed$(COLOR_RESET)"

.PHONY: install-tools-list
install-tools-list: ## List all installable development tools
	@echo "$(COLOR_BOLD)$(COLOR_CYAN)Available Development Tools:$(COLOR_RESET)"
	@echo "  $(COLOR_GREEN)golangci-lint$(COLOR_RESET)   - Comprehensive Go linter"
	@echo "  $(COLOR_GREEN)goimports$(COLOR_RESET)       - Formats code and organizes imports"
	@echo "  $(COLOR_GREEN)staticcheck$(COLOR_RESET)     - Advanced static analysis"
	@echo "  $(COLOR_GREEN)gosec$(COLOR_RESET)           - Security vulnerability scanner"
	@echo "  $(COLOR_GREEN)govulncheck$(COLOR_RESET)     - Go vulnerability database checker"
	@echo "  $(COLOR_GREEN)gocyclo$(COLOR_RESET)         - Cyclomatic complexity analyzer"
	@echo "  $(COLOR_GREEN)gocognit$(COLOR_RESET)        - Cognitive complexity analyzer"

# ==============================================================================
# Docker Targets (if needed)
# ==============================================================================

.PHONY: docker-build
docker-build: ## Build Docker image
	@echo "$(COLOR_BLUE)Building Docker image...$(COLOR_RESET)"
	@docker build -t $(PROJECT_NAME):$(VERSION) .
	@docker tag $(PROJECT_NAME):$(VERSION) $(PROJECT_NAME):latest
	@echo "$(COLOR_GREEN)✓ Docker image built: $(PROJECT_NAME):$(VERSION)$(COLOR_RESET)"

# ==============================================================================
# Utility Targets
# ==============================================================================

.PHONY: info
info: ## Display project information
	@echo "$(COLOR_BOLD)$(COLOR_CYAN)Project Information:$(COLOR_RESET)"
	@echo "  $(COLOR_YELLOW)Name:$(COLOR_RESET)       $(PROJECT_NAME)"
	@echo "  $(COLOR_YELLOW)Module:$(COLOR_RESET)     $(MODULE_NAME)"
	@echo "  $(COLOR_YELLOW)Version:$(COLOR_RESET)    $(VERSION)"
	@echo "  $(COLOR_YELLOW)Commit:$(COLOR_RESET)     $(COMMIT)"
	@echo "  $(COLOR_YELLOW)Build Time:$(COLOR_RESET) $(BUILD_TIME)"
	@echo ""
	@echo "$(COLOR_BOLD)$(COLOR_CYAN)Go Environment:$(COLOR_RESET)"
	@go version
	@echo "  $(COLOR_YELLOW)GOPATH:$(COLOR_RESET)     $(shell go env GOPATH)"
	@echo "  $(COLOR_YELLOW)GOOS:$(COLOR_RESET)       $(shell go env GOOS)"
	@echo "  $(COLOR_YELLOW)GOARCH:$(COLOR_RESET)     $(shell go env GOARCH)"

.PHONY: clean-all
clean-all: clean ## Deep clean (including Go cache)
	@echo "$(COLOR_BLUE)Performing deep clean...$(COLOR_RESET)"
	@go clean -cache -testcache -modcache
	@echo "$(COLOR_GREEN)✓ Deep clean complete$(COLOR_RESET)"

.PHONY: todo
todo: ## Show TODO/FIXME/BUG comments in code
	@echo "$(COLOR_BLUE)Searching for TODO/FIXME/BUG comments...$(COLOR_RESET)"
	@grep -rn --color=always "TODO\|FIXME\|BUG\|XXX" --include="*.go" . || echo "$(COLOR_GREEN)No TODOs found!$(COLOR_RESET)"

.PHONY: lines
lines: ## Count lines of code
	@echo "$(COLOR_BLUE)Lines of code:$(COLOR_RESET)"
	@find . -name '*.go' -not -path "./vendor/*" | xargs wc -l | tail -1

# ==============================================================================
# Code Complexity & Metrics
# ==============================================================================

.PHONY: complexity
complexity: ## Analyze code complexity
	@echo "$(COLOR_BLUE)Analyzing code complexity...$(COLOR_RESET)"
	@if command -v gocyclo >/dev/null 2>&1; then \
		echo "$(COLOR_YELLOW)Cyclomatic Complexity (>15 is concerning):$(COLOR_RESET)"; \
		gocyclo -over 15 . || echo "$(COLOR_GREEN)✓ No complex functions found$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_YELLOW)⚠ gocyclo not installed. Run 'make install-tools' to install it.$(COLOR_RESET)"; \
	fi

.PHONY: cognitive
cognitive: ## Analyze cognitive complexity
	@echo "$(COLOR_BLUE)Analyzing cognitive complexity...$(COLOR_RESET)"
	@if command -v gocognit >/dev/null 2>&1; then \
		echo "$(COLOR_YELLOW)Cognitive Complexity (>30 is concerning):$(COLOR_RESET)"; \
		gocognit -over 30 . || echo "$(COLOR_GREEN)✓ No cognitively complex functions found$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_YELLOW)⚠ gocognit not installed. Run 'make install-tools' to install it.$(COLOR_RESET)"; \
	fi

.PHONY: metrics
metrics: complexity cognitive lines ## Show all code metrics

# ==============================================================================
# Coverage & Reporting
# ==============================================================================

.PHONY: coverage-upload
coverage-upload: test ## Upload coverage to Codecov
	@echo "$(COLOR_BLUE)Uploading coverage to Codecov...$(COLOR_RESET)"
	@if [ -f "$(COVERAGE_DIR)/coverage.out" ]; then \
		if command -v codecov >/dev/null 2>&1; then \
			codecov -f $(COVERAGE_DIR)/coverage.out -F unittests; \
			echo "$(COLOR_GREEN)✓ Coverage uploaded$(COLOR_RESET)"; \
		elif [ -n "$$CODECOV_TOKEN" ]; then \
			curl -Os https://uploader.codecov.io/latest/windows/codecov.exe 2>/dev/null || \
			curl -Os https://uploader.codecov.io/latest/linux/codecov 2>/dev/null || \
			curl -Os https://uploader.codecov.io/latest/macos/codecov 2>/dev/null; \
			chmod +x codecov* 2>/dev/null; \
			./codecov* -f $(COVERAGE_DIR)/coverage.out -t $$CODECOV_TOKEN; \
			echo "$(COLOR_GREEN)✓ Coverage uploaded$(COLOR_RESET)"; \
		else \
			echo "$(COLOR_YELLOW)⚠ Set CODECOV_TOKEN environment variable or install codecov CLI$(COLOR_RESET)"; \
		fi \
	else \
		echo "$(COLOR_RED)No coverage file found. Run 'make test' first.$(COLOR_RESET)"; \
	fi

.PHONY: coverage-badge
coverage-badge: ## Generate coverage badge
	@if [ -f "$(COVERAGE_DIR)/coverage.out" ]; then \
		total=$$(go tool cover -func=$(COVERAGE_DIR)/coverage.out | tail -1 | awk '{print $$3}'); \
		echo "$(COLOR_CYAN)Coverage: $$total$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_RED)No coverage file found. Run 'make test' first.$(COLOR_RESET)"; \
	fi

# ==============================================================================
# CI/CD Pipeline Targets
# ==============================================================================

.PHONY: ci
ci: ci-full ## Run full CI pipeline (alias)

.PHONY: ci-full
ci-full: ## Run complete CI pipeline matching GitHub Actions
	@echo "$(COLOR_BOLD)$(COLOR_CYAN)"
	@echo "╔══════════════════════════════════════════════════════════════╗"
	@echo "║                                                              ║"
	@echo "║              Running Full CI Pipeline                       ║"
	@echo "║                                                              ║"
	@echo "╚══════════════════════════════════════════════════════════════╝"
	@echo "$(COLOR_RESET)"
	@echo ""
	@$(MAKE) ci-deps
	@$(MAKE) ci-lint
	@$(MAKE) ci-test
	@$(MAKE) ci-security
	@$(MAKE) ci-build
	@echo ""
	@echo "$(COLOR_GREEN)$(COLOR_BOLD)"
	@echo "╔══════════════════════════════════════════════════════════════╗"
	@echo "║                                                              ║"
	@echo "║                  ✓ CI Pipeline Complete!                    ║"
	@echo "║                                                              ║"
	@echo "╚══════════════════════════════════════════════════════════════╝"
	@echo "$(COLOR_RESET)"

.PHONY: ci-deps
ci-deps: ## CI: Verify dependencies
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)[1/5] Dependencies$(COLOR_RESET)"
	@go mod download
	@go mod verify
	@echo "$(COLOR_GREEN)✓ Dependencies verified$(COLOR_RESET)"
	@echo ""

.PHONY: ci-lint
ci-lint: ## CI: Run linting and formatting checks
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)[2/5] Linting & Formatting$(COLOR_RESET)"
	@$(MAKE) fmt-check
	@$(MAKE) goimports-check
	@$(MAKE) vet
	@$(MAKE) lint
	@echo "$(COLOR_GREEN)✓ All linting checks passed$(COLOR_RESET)"
	@echo ""

.PHONY: ci-test
ci-test: ## CI: Run all tests with coverage
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)[3/5] Testing$(COLOR_RESET)"
	@$(MAKE) test
	@$(MAKE) test-race
	@echo "$(COLOR_GREEN)✓ All tests passed$(COLOR_RESET)"
	@echo ""

.PHONY: ci-security
ci-security: ## CI: Run security scans
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)[4/5] Security Scanning$(COLOR_RESET)"
	@$(MAKE) gosec
	@$(MAKE) vuln
	@echo "$(COLOR_GREEN)✓ Security scans complete$(COLOR_RESET)"
	@echo ""

.PHONY: ci-build
ci-build: ## CI: Build binary
	@echo "$(COLOR_BOLD)$(COLOR_BLUE)[5/5] Build$(COLOR_RESET)"
	@$(MAKE) build
	@echo "$(COLOR_GREEN)✓ Build successful$(COLOR_RESET)"
	@echo ""

.PHONY: ci-quick
ci-quick: deps fmt-check vet test-short build ## Quick CI checks (no full tests)
	@echo "$(COLOR_GREEN)$(COLOR_BOLD)✓ Quick CI checks passed$(COLOR_RESET)"

.PHONY: ci-local
ci-local: ci-full ## Run full CI locally (alias for ci-full)

.PHONY: pre-commit
pre-commit: fmt goimports vet test-short ## Run pre-commit checks
	@echo "$(COLOR_GREEN)✓ Pre-commit checks passed$(COLOR_RESET)"

.PHONY: pre-push
pre-push: check test ## Run pre-push checks
	@echo "$(COLOR_GREEN)✓ Pre-push checks passed$(COLOR_RESET)"

.PHONY: verify
verify: ## Verify build works on current platform
	@echo "$(COLOR_BLUE)Verifying build on current platform...$(COLOR_RESET)"
	@$(MAKE) build
	@if [ -f "$(BUILD_DIR)/$(BINARY_NAME)" ] || [ -f "$(BUILD_DIR)/$(BINARY_NAME).exe" ]; then \
		echo "$(COLOR_GREEN)✓ Binary built successfully$(COLOR_RESET)"; \
		echo "$(COLOR_BLUE)Testing binary execution...$(COLOR_RESET)"; \
		$(BUILD_DIR)/$(BINARY_NAME) -h 2>&1 | head -5 || \
		$(BUILD_DIR)/$(BINARY_NAME).exe -h 2>&1 | head -5 || \
		echo "$(COLOR_YELLOW)⚠ Binary help test skipped$(COLOR_RESET)"; \
	else \
		echo "$(COLOR_RED)✗ Binary not found$(COLOR_RESET)"; \
		exit 1; \
	fi

# ==============================================================================
# Quick Aliases
# ==============================================================================

.PHONY: b t r c
b: build      ## Alias for build
t: test       ## Alias for test
r: run        ## Alias for run
c: clean      ## Alias for clean
