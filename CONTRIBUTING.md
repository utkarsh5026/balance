# Contributing to Balance

First off, thank you for considering contributing to Balance! 🎉

It's people like you that make Balance such a great tool. We welcome contributions from everyone, whether it's a bug report, feature request, documentation improvement, or code contribution.

## Table of Contents

- [Code of Conduct](#code-of-conduct)
- [How Can I Contribute?](#how-can-i-contribute)
- [Development Setup](#development-setup)
- [Development Workflow](#development-workflow)
- [Coding Standards](#coding-standards)
- [Testing Guidelines](#testing-guidelines)
- [Pull Request Process](#pull-request-process)
- [Reporting Bugs](#reporting-bugs)
- [Suggesting Enhancements](#suggesting-enhancements)

---

## Code of Conduct

This project and everyone participating in it is governed by our Code of Conduct. By participating, you are expected to uphold this code. Please report unacceptable behavior to the project maintainers.

---

## How Can I Contribute?

### 🐛 Reporting Bugs

Before creating bug reports, please check the existing issues to avoid duplicates. When you create a bug report, include as many details as possible:

- **Use a clear and descriptive title**
- **Describe the exact steps to reproduce the problem**
- **Provide specific examples**
- **Describe the behavior you observed and what you expected**
- **Include logs, screenshots, or error messages**
- **Specify your environment** (OS, Go version, Balance version)

Use the bug report template when creating an issue.

### 💡 Suggesting Enhancements

Enhancement suggestions are tracked as GitHub issues. When creating an enhancement suggestion:

- **Use a clear and descriptive title**
- **Provide a detailed description of the proposed feature**
- **Explain why this enhancement would be useful**
- **List any alternatives you've considered**
- **Include mockups or examples if applicable**

### 📝 Improving Documentation

Documentation improvements are always welcome! This includes:

- Fixing typos or grammatical errors
- Adding examples or clarifications
- Improving code comments
- Writing tutorials or guides
- Translating documentation

### 💻 Code Contributions

We love code contributions! Here's how to get started:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Write or update tests
5. Ensure all tests pass
6. Submit a pull request

---

## Development Setup

### Prerequisites

- **Go 1.25.1 or higher**
- **Make** (optional but recommended)
- **Git**

### Initial Setup

```bash
# Clone your fork
git clone https://github.com/YOUR_USERNAME/balance.git
cd balance

# Add upstream remote
git remote add upstream https://github.com/utkarsh5026/balance.git

# Install development tools
make install-tools

# Verify setup
make test
```

### Development Tools

The project uses several development tools:

- **golangci-lint** - Comprehensive linter
- **goimports** - Import formatting
- **staticcheck** - Static analysis
- **gosec** - Security scanner
- **govulncheck** - Vulnerability checker
- **gocyclo** - Complexity analyzer
- **gocognit** - Cognitive complexity

Install all tools at once:

```bash
make install-tools
```

---

## Development Workflow

### Creating a Feature Branch

```bash
# Update your local main branch
git checkout main
git pull upstream main

# Create a feature branch
git checkout -b feature/your-feature-name
```

### Making Changes

```bash
# Make your changes
# ... edit files ...

# Format code
make fmt

# Organize imports
make goimports

# Run tests
make test

# Check code quality
make check
```

### Committing Changes

We follow conventional commit messages:

```
type(scope): subject

body

footer
```

**Types**:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes (formatting, etc.)
- `refactor`: Code refactoring
- `test`: Adding or updating tests
- `chore`: Maintenance tasks

**Examples**:

```bash
git commit -m "feat(balancer): add weighted least connections algorithm"
git commit -m "fix(health): correct passive health check threshold logic"
git commit -m "docs(readme): add TLS configuration example"
```

### Before Pushing

Always run the pre-push checks:

```bash
make pre-push
```

This runs:
- Code formatting checks
- Linting
- All tests
- Security scans

---

## Coding Standards

### Go Code Style

- Follow the [Effective Go](https://golang.org/doc/effective_go.html) guidelines
- Use `gofmt` for formatting (done automatically with `make fmt`)
- Use meaningful variable and function names
- Keep functions small and focused
- Write comments for exported functions and types

### Code Organization

```
balance/
├── cmd/              # Application entry points
├── pkg/              # Public packages
│   ├── balance/      # Load balancing algorithms
│   ├── health/       # Health checking
│   ├── security/     # Security features
│   ├── proxy/        # Proxy implementations
│   └── ...
├── config/           # Configuration examples
├── docs/             # Documentation
└── scripts/          # Build and utility scripts
```

### Error Handling

- Always check errors
- Wrap errors with context using `fmt.Errorf`
- Use custom error types for domain-specific errors
- Log errors at appropriate levels

```go
// Good
if err != nil {
    return fmt.Errorf("failed to connect to backend %s: %w", addr, err)
}

// Bad
if err != nil {
    return err
}
```

### Logging

- Use structured logging with `log/slog`
- Use appropriate log levels
- Include relevant context

```go
slog.Info("Backend server connected",
    "address", server.Address,
    "weight", server.Weight)
```

---

## Testing Guidelines

### Writing Tests

- Write tests for new features
- Update tests for bug fixes
- Aim for high test coverage (>80%)
- Write both unit and integration tests

### Test Organization

```go
// filename_test.go

func TestFunctionName(t *testing.T) {
    // Arrange
    input := "test"
    expected := "expected"

    // Act
    result := FunctionName(input)

    // Assert
    if result != expected {
        t.Errorf("expected %s, got %s", expected, result)
    }
}
```

### Running Tests

```bash
# All tests
make test

# Short tests (unit tests only)
make test-short

# Integration tests
make test-integration

# With race detector
make test-race

# Specific package
go test ./pkg/balance/...

# Specific test
go test -run TestRoundRobin ./pkg/balance
```

### Benchmarks

Write benchmarks for performance-critical code:

```go
func BenchmarkRoundRobin(b *testing.B) {
    lb := NewRoundRobin(nodes)
    b.ResetTimer()

    for i := 0; i < b.N; i++ {
        lb.Next()
    }
}
```

Run benchmarks:

```bash
make bench
```

---

## Pull Request Process

### Before Submitting

1. **Update documentation** if needed
2. **Add tests** for new features
3. **Run full CI pipeline locally**: `make ci`
4. **Update CHANGELOG.md** with your changes
5. **Rebase on latest main** if needed

### Submitting a Pull Request

1. **Push your branch** to your fork
2. **Create a pull request** against `main`
3. **Fill out the PR template** completely
4. **Link related issues** using keywords (Fixes #123)
5. **Wait for review** and address feedback

### PR Title Format

Use conventional commit format:

```
feat(component): add new feature
fix(component): fix bug in feature
docs: update configuration guide
```

### PR Description Template

```markdown
## Description
Brief description of changes

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Breaking change
- [ ] Documentation update

## Testing
- [ ] Unit tests added/updated
- [ ] Integration tests added/updated
- [ ] Manual testing performed

## Checklist
- [ ] Code follows project style guidelines
- [ ] Self-review completed
- [ ] Comments added for complex code
- [ ] Documentation updated
- [ ] No new warnings generated
- [ ] Tests pass locally
- [ ] CI pipeline passes
```

### Review Process

- Maintainers will review your PR
- Address feedback and comments
- Keep the conversation professional and constructive
- Be patient - reviews may take a few days

### After Approval

- Maintainers will merge your PR
- Your contribution will be included in the next release
- You'll be added to the contributors list

---

## Project Structure

Understanding the codebase:

```
balance/
├── cmd/balance/          # Main application
│   └── main.go
│
├── pkg/
│   ├── balance/          # Load balancing algorithms
│   │   ├── lb.go         # Interface definitions
│   │   ├── rr.go         # Round robin
│   │   ├── leastconn.go  # Least connections
│   │   └── hash.go       # Consistent hashing
│   │
│   ├── health/           # Health checking
│   │   ├── active.go     # Active health checks
│   │   ├── passive.go    # Passive health checks
│   │   └── check.go      # Common interfaces
│   │
│   ├── security/         # Security features
│   │   ├── ratelimit.go  # Rate limiting
│   │   ├── ipblock.go    # IP filtering
│   │   └── manager.go    # Security manager
│   │
│   ├── proxy/            # Proxy implementations
│   │   ├── http.go       # HTTP proxy
│   │   ├── server.go     # TCP proxy
│   │   └── interface.go  # Common interface
│   │
│   ├── conf/             # Configuration
│   │   └── config.go
│   │
│   └── node/             # Backend node management
│       └── node.go
│
├── config/               # Configuration examples
├── docs/                 # Documentation
└── scripts/              # Utility scripts
```

---

## Getting Help

- **Questions**: Open a [GitHub Discussion](https://github.com/utkarsh5026/balance/discussions)
- **Bugs**: Open an [Issue](https://github.com/utkarsh5026/balance/issues)
- **Chat**: Join our community chat (coming soon)

---

## Recognition

Contributors are recognized in:

- [Contributors](https://github.com/utkarsh5026/balance/graphs/contributors) page
- Release notes
- README.md acknowledgments

---

## License

By contributing to Balance, you agree that your contributions will be licensed under the MIT License.

---

Thank you for contributing to Balance! 🎉⚖️
