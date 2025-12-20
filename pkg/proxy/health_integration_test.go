package proxy

import (
	"context"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/utkarsh5026/balance/pkg/conf"
)

// TestTCPProxyServer_HealthChecker_BasicIntegration tests basic health checker integration with TCP proxy
func TestTCPProxyServer_HealthChecker_BasicIntegration(t *testing.T) {
	// Start a backend server
	backend := startTCPBackend(t, "backend1")
	defer backend.Close()

	// Create proxy with health checks enabled
	cfg := &conf.Config{
		Mode:   "tcp",
		Listen: "localhost:0",
		Nodes: []conf.Node{
			{Name: "backend1", Address: backend.addr, Weight: 1},
		},
		LoadBalancer: conf.LoadBalancerConfig{
			Algorithm: "round-robin",
		},
		HealthCheck: &conf.HealthCheckConfig{
			Enabled:            true,
			Interval:           100 * time.Millisecond,
			Timeout:            50 * time.Millisecond,
			UnhealthyThreshold: 2,
			HealthyThreshold:   2,
			Type:               "tcp",
		},
		Timeouts: conf.TimeoutConfig{
			Connect: 1 * time.Second,
			Read:    5 * time.Second,
			Write:   5 * time.Second,
		},
	}

	proxy, err := NewTCPServer(cfg)
	if err != nil {
		t.Fatalf("Failed to create proxy: %v", err)
	}

	if proxy.healthChecker == nil {
		t.Fatal("Health checker should be initialized")
	}

	// Start proxy
	go proxy.Start()
	defer proxy.Shutdown()

	// Wait for listener to be ready
	time.Sleep(50 * time.Millisecond)

	// Get proxy address
	proxyAddr := proxy.listener.Addr().String()

	// Test connection through proxy
	conn, err := net.Dial("tcp", proxyAddr)
	if err != nil {
		t.Fatalf("Failed to connect to proxy: %v", err)
	}
	defer conn.Close()

	// Send data
	testData := "health check test"
	if _, err := conn.Write([]byte(testData)); err != nil {
		t.Fatalf("Failed to write: %v", err)
	}

	// Read response
	buf := make([]byte, 1024)
	n, err := conn.Read(buf)
	if err != nil {
		t.Fatalf("Failed to read: %v", err)
	}

	if string(buf[:n]) != testData {
		t.Errorf("Expected %q, got %q", testData, string(buf[:n]))
	}
}

// TestTCPProxyServer_HealthChecker_BackendFailure tests health checker detects backend failures
func TestTCPProxyServer_HealthChecker_BackendFailure(t *testing.T) {
	// Start two backend servers
	backend1 := startTCPBackend(t, "backend1")
	backend2 := startTCPBackend(t, "backend2")
	defer backend2.Close()

	cfg := &conf.Config{
		Mode:   "tcp",
		Listen: "localhost:0",
		Nodes: []conf.Node{
			{Name: "backend1", Address: backend1.addr, Weight: 1},
			{Name: "backend2", Address: backend2.addr, Weight: 1},
		},
		LoadBalancer: conf.LoadBalancerConfig{
			Algorithm: "round-robin",
		},
		HealthCheck: &conf.HealthCheckConfig{
			Enabled:            true,
			Interval:           50 * time.Millisecond,
			Timeout:            30 * time.Millisecond,
			UnhealthyThreshold: 2,
			HealthyThreshold:   2,
			Type:               "tcp",
		},
		Timeouts: conf.TimeoutConfig{
			Connect: 1 * time.Second,
			Read:    5 * time.Second,
			Write:   5 * time.Second,
		},
	}

	proxy, err := NewTCPServer(cfg)
	if err != nil {
		t.Fatalf("Failed to create proxy: %v", err)
	}

	// Start proxy
	go proxy.Start()
	defer proxy.Shutdown()

	// Wait for listener to be ready
	time.Sleep(50 * time.Millisecond)

	// Verify both backends are healthy initially
	node1 := proxy.pool.GetByName("backend1")
	node2 := proxy.pool.GetByName("backend2")

	if node1 == nil || node2 == nil {
		t.Fatal("Backends should exist in pool")
	}

	// Stop backend1
	backend1.Close()

	// Wait for health checks to detect failure (at least 2 failures with 50ms interval)
	time.Sleep(300 * time.Millisecond)

	// Backend1 should be marked unhealthy
	if node1.IsHealthy() {
		t.Error("Backend1 should be marked unhealthy after shutdown")
	}

	// Backend2 should still be healthy
	if !node2.IsHealthy() {
		t.Error("Backend2 should remain healthy")
	}
}

// TestTCPProxyServer_HealthChecker_PassiveChecks tests passive health monitoring
func TestTCPProxyServer_HealthChecker_PassiveChecks(t *testing.T) {
	backend := startTCPBackend(t, "backend1")
	defer backend.Close()

	cfg := &conf.Config{
		Mode:   "tcp",
		Listen: "localhost:0",
		Nodes: []conf.Node{
			{Name: "backend1", Address: backend.addr, Weight: 1},
		},
		LoadBalancer: conf.LoadBalancerConfig{
			Algorithm: "round-robin",
		},
		HealthCheck: &conf.HealthCheckConfig{
			Enabled:             true,
			Interval:            1 * time.Second, // Slow active checks
			Timeout:             500 * time.Millisecond,
			UnhealthyThreshold:  3,
			HealthyThreshold:    2,
			Type:                "tcp",
			EnablePassiveChecks: true,
			ConsecutiveFailures: 2,
			PassiveCheckWindow:  30 * time.Second,
		},
		Timeouts: conf.TimeoutConfig{
			Connect: 1 * time.Second,
			Read:    5 * time.Second,
			Write:   5 * time.Second,
		},
	}

	proxy, err := NewTCPServer(cfg)
	if err != nil {
		t.Fatalf("Failed to create proxy: %v", err)
	}

	// Start proxy
	go proxy.Start()
	defer proxy.Shutdown()

	// Wait for listener to be ready
	time.Sleep(50 * time.Millisecond)

	node := proxy.pool.GetByName("backend1")
	if !node.IsHealthy() {
		t.Fatal("Backend should start healthy")
	}

	// Make a successful connection
	proxyAddr := proxy.listener.Addr().String()
	conn, err := net.Dial("tcp", proxyAddr)
	if err != nil {
		t.Fatalf("Failed to connect: %v", err)
	}
	conn.Write([]byte("test"))
	conn.Close()

	// Backend should still be healthy
	if !node.IsHealthy() {
		t.Error("Backend should remain healthy after successful connection")
	}
}

// Helper: Start HTTP proxy server with health checker
func startHTTPProxyWithHealthCheck(t *testing.T, cfg *conf.Config) (*HttpProxyServer, string) {
	proxy, err := NewHttpProxyServer(cfg)
	if err != nil {
		t.Fatalf("Failed to create proxy: %v", err)
	}

	// Start health checker if present
	if proxy.healthChecker != nil {
		proxy.healthChecker.Start(proxy.ctx)
	}

	// Create listener to get actual address
	listener, err := net.Listen("tcp", cfg.Listen)
	if err != nil {
		t.Fatalf("Failed to create listener: %v", err)
	}
	proxyAddr := listener.Addr().String()

	// Start proxy in background
	go func() {
		_ = proxy.server.Serve(listener)
	}()

	// Give server time to start
	time.Sleep(100 * time.Millisecond)

	return proxy, proxyAddr
}

// TestHTTPProxyServer_HealthChecker_BasicIntegration tests basic health checker integration with HTTP proxy
func TestHTTPProxyServer_HealthChecker_BasicIntegration(t *testing.T) {
	// Start backend server
	backend := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/health" {
			w.WriteHeader(http.StatusOK)
			return
		}
		w.WriteHeader(http.StatusOK)
		w.Write([]byte("Hello from backend"))
	}))
	defer backend.Close()

	backendAddr := strings.TrimPrefix(backend.URL, "http://")

	cfg := &conf.Config{
		Mode:   "http",
		Listen: "localhost:0",
		Nodes: []conf.Node{
			{Name: "backend1", Address: backendAddr, Weight: 1},
		},
		LoadBalancer: conf.LoadBalancerConfig{
			Algorithm: "round-robin",
		},
		HealthCheck: &conf.HealthCheckConfig{
			Enabled:            true,
			Interval:           100 * time.Millisecond,
			Timeout:            50 * time.Millisecond,
			UnhealthyThreshold: 2,
			HealthyThreshold:   2,
			Type:               "http",
			Path:               "/health",
		},
		Timeouts: conf.TimeoutConfig{
			Connect: 1 * time.Second,
			Read:    5 * time.Second,
			Write:   5 * time.Second,
			Idle:    90 * time.Second,
		},
		HTTP: &conf.HTTPConfig{
			MaxIdleConnsPerHost: 10,
			IdleConnTimeout:     90 * time.Second,
		},
	}

	proxy, proxyAddr := startHTTPProxyWithHealthCheck(t, cfg)
	defer proxy.Shutdown()

	if proxy.healthChecker == nil {
		t.Fatal("Health checker should be initialized")
	}

	// Make request through proxy
	proxyURL := fmt.Sprintf("http://%s", proxyAddr)
	resp, err := http.Get(proxyURL)
	if err != nil {
		t.Fatalf("Failed to make request: %v", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		t.Errorf("Expected status 200, got %d", resp.StatusCode)
	}

	body, _ := io.ReadAll(resp.Body)
	if string(body) != "Hello from backend" {
		t.Errorf("Expected 'Hello from backend', got %q", string(body))
	}
}

// TestHTTPProxyServer_HealthChecker_ActiveChecks tests HTTP active health checks
func TestHTTPProxyServer_HealthChecker_ActiveChecks(t *testing.T) {
	healthCheckCount := 0
	var mu sync.Mutex

	backend := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/health" {
			mu.Lock()
			healthCheckCount++
			mu.Unlock()
			w.WriteHeader(http.StatusOK)
			return
		}
		w.WriteHeader(http.StatusOK)
	}))
	defer backend.Close()

	backendAddr := strings.TrimPrefix(backend.URL, "http://")

	cfg := &conf.Config{
		Mode:   "http",
		Listen: "localhost:0",
		Nodes: []conf.Node{
			{Name: "backend1", Address: backendAddr, Weight: 1},
		},
		LoadBalancer: conf.LoadBalancerConfig{
			Algorithm: "round-robin",
		},
		HealthCheck: &conf.HealthCheckConfig{
			Enabled:            true,
			Interval:           50 * time.Millisecond,
			Timeout:            30 * time.Millisecond,
			UnhealthyThreshold: 2,
			HealthyThreshold:   2,
			Type:               "http",
			Path:               "/health",
		},
		Timeouts: conf.TimeoutConfig{
			Connect: 1 * time.Second,
			Read:    5 * time.Second,
			Write:   5 * time.Second,
			Idle:    90 * time.Second,
		},
		HTTP: &conf.HTTPConfig{},
	}

	proxy, _ := startHTTPProxyWithHealthCheck(t, cfg)
	defer proxy.Shutdown()

	// Wait for multiple health checks
	time.Sleep(250 * time.Millisecond)

	mu.Lock()
	count := healthCheckCount
	mu.Unlock()

	// Should have received multiple health checks (at least 3-4 in 250ms with 50ms interval)
	if count < 3 {
		t.Errorf("Expected at least 3 health checks, got %d", count)
	}
}

// TestHTTPProxyServer_HealthChecker_PassiveChecks tests HTTP passive health monitoring
func TestHTTPProxyServer_HealthChecker_PassiveChecks(t *testing.T) {
	requestCount := 0
	var mu sync.Mutex

	backend := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		mu.Lock()
		requestCount++
		count := requestCount
		mu.Unlock()

		if r.URL.Path == "/health" {
			w.WriteHeader(http.StatusOK)
			return
		}

		// Return 500 error for first 3 requests to trigger passive health check
		if count <= 3 {
			w.WriteHeader(http.StatusInternalServerError)
		} else {
			w.WriteHeader(http.StatusOK)
		}
	}))
	defer backend.Close()

	backendAddr := strings.TrimPrefix(backend.URL, "http://")

	cfg := &conf.Config{
		Mode:   "http",
		Listen: "localhost:0",
		Nodes: []conf.Node{
			{Name: "backend1", Address: backendAddr, Weight: 1},
		},
		LoadBalancer: conf.LoadBalancerConfig{
			Algorithm: "round-robin",
		},
		HealthCheck: &conf.HealthCheckConfig{
			Enabled:             true,
			Interval:            1 * time.Second, // Slow active checks
			Timeout:             500 * time.Millisecond,
			UnhealthyThreshold:  3,
			HealthyThreshold:    2,
			Type:                "http",
			Path:                "/health",
			EnablePassiveChecks: true,
			ConsecutiveFailures: 3,
			ErrorRateThreshold:  0.5,
			PassiveCheckWindow:  30 * time.Second,
		},
		Timeouts: conf.TimeoutConfig{
			Connect: 1 * time.Second,
			Read:    5 * time.Second,
			Write:   5 * time.Second,
			Idle:    90 * time.Second,
		},
		HTTP: &conf.HTTPConfig{},
	}

	proxy, proxyAddr := startHTTPProxyWithHealthCheck(t, cfg)
	defer proxy.Shutdown()

	proxyURL := fmt.Sprintf("http://%s", proxyAddr)

	// Make requests that will fail
	for i := 0; i < 3; i++ {
		resp, err := http.Get(proxyURL + "/test")
		if err != nil {
			t.Fatalf("Request failed: %v", err)
		}
		resp.Body.Close()
	}

	// Give passive checker time to process
	time.Sleep(100 * time.Millisecond)

	// Node should be marked unhealthy due to passive checks
	node := proxy.pool.GetByName("backend1")
	if node.IsHealthy() {
		t.Error("Backend should be marked unhealthy after consecutive failures")
	}
}

// TestHTTPProxyServer_HealthChecker_BackendRecovery tests backend recovery
func TestHTTPProxyServer_HealthChecker_BackendRecovery(t *testing.T) {
	serverRunning := true
	var mu sync.Mutex

	backend := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		mu.Lock()
		running := serverRunning
		mu.Unlock()

		if !running {
			// Simulate server being down
			time.Sleep(100 * time.Millisecond)
			return
		}

		w.WriteHeader(http.StatusOK)
	}))
	defer backend.Close()

	backendAddr := strings.TrimPrefix(backend.URL, "http://")

	cfg := &conf.Config{
		Mode:   "http",
		Listen: "localhost:0",
		Nodes: []conf.Node{
			{Name: "backend1", Address: backendAddr, Weight: 1},
		},
		LoadBalancer: conf.LoadBalancerConfig{
			Algorithm: "round-robin",
		},
		HealthCheck: &conf.HealthCheckConfig{
			Enabled:            true,
			Interval:           50 * time.Millisecond,
			Timeout:            30 * time.Millisecond,
			UnhealthyThreshold: 2,
			HealthyThreshold:   2,
			Type:               "http",
			Path:               "/health",
		},
		Timeouts: conf.TimeoutConfig{
			Connect: 100 * time.Millisecond,
			Read:    5 * time.Second,
			Write:   5 * time.Second,
			Idle:    90 * time.Second,
		},
		HTTP: &conf.HTTPConfig{},
	}

	proxy, _ := startHTTPProxyWithHealthCheck(t, cfg)
	defer proxy.Shutdown()

	node := proxy.pool.GetByName("backend1")
	if !node.IsHealthy() {
		t.Fatal("Backend should start healthy")
	}

	// Simulate backend going down
	mu.Lock()
	serverRunning = false
	mu.Unlock()

	// Wait for health checks to detect failure
	time.Sleep(200 * time.Millisecond)

	if node.IsHealthy() {
		t.Error("Backend should be marked unhealthy")
	}

	// Simulate backend recovery
	mu.Lock()
	serverRunning = true
	mu.Unlock()

	// Wait for health checks to detect recovery
	time.Sleep(200 * time.Millisecond)

	if !node.IsHealthy() {
		t.Error("Backend should be marked healthy after recovery")
	}
}

// TestHTTPProxyServer_HealthChecker_MultipleBackends tests health checking with multiple backends
func TestHTTPProxyServer_HealthChecker_MultipleBackends(t *testing.T) {
	backend1 := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		w.Write([]byte("backend1"))
	}))
	defer backend1.Close()

	backend2 := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		w.Write([]byte("backend2"))
	}))
	defer backend2.Close()

	cfg := &conf.Config{
		Mode:   "http",
		Listen: "localhost:0",
		Nodes: []conf.Node{
			{Name: "backend1", Address: strings.TrimPrefix(backend1.URL, "http://"), Weight: 1},
			{Name: "backend2", Address: strings.TrimPrefix(backend2.URL, "http://"), Weight: 1},
		},
		LoadBalancer: conf.LoadBalancerConfig{
			Algorithm: "round-robin",
		},
		HealthCheck: &conf.HealthCheckConfig{
			Enabled:            true,
			Interval:           50 * time.Millisecond,
			Timeout:            30 * time.Millisecond,
			UnhealthyThreshold: 2,
			HealthyThreshold:   2,
			Type:               "http",
		},
		Timeouts: conf.TimeoutConfig{
			Connect: 1 * time.Second,
			Read:    5 * time.Second,
			Write:   5 * time.Second,
			Idle:    90 * time.Second,
		},
		HTTP: &conf.HTTPConfig{},
	}

	proxy, proxyAddr := startHTTPProxyWithHealthCheck(t, cfg)
	defer proxy.Shutdown()

	// Both backends should be healthy
	node1 := proxy.pool.GetByName("backend1")
	node2 := proxy.pool.GetByName("backend2")

	if !node1.IsHealthy() || !node2.IsHealthy() {
		t.Error("Both backends should be healthy")
	}

	// Close backend1
	backend1.Close()

	// Wait for health checks
	time.Sleep(200 * time.Millisecond)

	// Backend1 should be unhealthy, backend2 should be healthy
	if node1.IsHealthy() {
		t.Error("Backend1 should be unhealthy")
	}
	if !node2.IsHealthy() {
		t.Error("Backend2 should remain healthy")
	}

	// Requests should still work (going to backend2)
	proxyURL := fmt.Sprintf("http://%s", proxyAddr)
	resp, err := http.Get(proxyURL)
	if err != nil {
		t.Fatalf("Request failed: %v", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		t.Errorf("Expected status 200, got %d", resp.StatusCode)
	}

	body, _ := io.ReadAll(resp.Body)
	if string(body) != "backend2" {
		t.Errorf("Expected request to go to backend2, got %q", string(body))
	}
}

// Helper: TCP backend server
type tcpBackend struct {
	listener net.Listener
	addr     string
	closed   chan struct{}
}

func startTCPBackend(t *testing.T, name string) *tcpBackend {
	listener, err := net.Listen("tcp", "localhost:0")
	if err != nil {
		t.Fatalf("Failed to start backend: %v", err)
	}

	backend := &tcpBackend{
		listener: listener,
		addr:     listener.Addr().String(),
		closed:   make(chan struct{}),
	}

	go func() {
		for {
			conn, err := listener.Accept()
			if err != nil {
				close(backend.closed)
				return
			}

			go func(c net.Conn) {
				defer c.Close()
				buf := make([]byte, 1024)
				n, err := c.Read(buf)
				if err != nil {
					return
				}
				c.Write(buf[:n]) // Echo back
			}(conn)
		}
	}()

	return backend
}

func (b *tcpBackend) Close() {
	b.listener.Close()
	<-b.closed
}

// TestTCPProxyServer_HealthChecker_Disabled tests that health checker is not initialized when disabled
func TestTCPProxyServer_HealthChecker_Disabled(t *testing.T) {
	cfg := &conf.Config{
		Mode:   "tcp",
		Listen: "localhost:0",
		Nodes: []conf.Node{
			{Name: "backend1", Address: "localhost:9999", Weight: 1},
		},
		LoadBalancer: conf.LoadBalancerConfig{
			Algorithm: "round-robin",
		},
		// Health check not configured or disabled
		Timeouts: conf.TimeoutConfig{
			Connect: 1 * time.Second,
		},
	}

	proxy, err := NewTCPServer(cfg)
	if err != nil {
		t.Fatalf("Failed to create proxy: %v", err)
	}

	if proxy.healthChecker != nil {
		t.Error("Health checker should not be initialized when disabled")
	}
}

// TestHTTPProxyServer_HealthChecker_Disabled tests that health checker is not initialized when disabled
func TestHTTPProxyServer_HealthChecker_Disabled(t *testing.T) {
	cfg := &conf.Config{
		Mode:   "http",
		Listen: "localhost:0",
		Nodes: []conf.Node{
			{Name: "backend1", Address: "localhost:9999", Weight: 1},
		},
		LoadBalancer: conf.LoadBalancerConfig{
			Algorithm: "round-robin",
		},
		Timeouts: conf.TimeoutConfig{
			Connect: 1 * time.Second,
			Read:    5 * time.Second,
			Write:   5 * time.Second,
			Idle:    90 * time.Second,
		},
		HTTP: &conf.HTTPConfig{},
	}

	proxy, _ := startHTTPProxyWithHealthCheck(t, cfg)
	defer proxy.Shutdown()

	if proxy.healthChecker != nil {
		t.Error("Health checker should not be initialized when disabled")
	}
}

// TestHTTPProxyServer_HealthChecker_WebSocket tests health recording for WebSocket connections
func TestHTTPProxyServer_HealthChecker_WebSocket(t *testing.T) {
	// This is a basic test - WebSocket health recording happens on connection establishment
	backend := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
	}))
	defer backend.Close()

	cfg := &conf.Config{
		Mode:   "http",
		Listen: "localhost:0",
		Nodes: []conf.Node{
			{Name: "backend1", Address: strings.TrimPrefix(backend.URL, "http://"), Weight: 1},
		},
		LoadBalancer: conf.LoadBalancerConfig{
			Algorithm: "round-robin",
		},
		HealthCheck: &conf.HealthCheckConfig{
			Enabled:             true,
			Interval:            100 * time.Millisecond,
			Timeout:             50 * time.Millisecond,
			UnhealthyThreshold:  2,
			HealthyThreshold:    2,
			Type:                "http",
			EnablePassiveChecks: true,
			ConsecutiveFailures: 3,
		},
		Timeouts: conf.TimeoutConfig{
			Connect: 1 * time.Second,
			Read:    5 * time.Second,
			Write:   5 * time.Second,
			Idle:    90 * time.Second,
		},
		HTTP: &conf.HTTPConfig{
			EnableWebSocket: true,
		},
	}

	proxy, _ := startHTTPProxyWithHealthCheck(t, cfg)
	defer proxy.Shutdown()

	if proxy.healthChecker == nil {
		t.Fatal("Health checker should be initialized")
	}

	// Verify backend starts healthy
	node := proxy.pool.GetByName("backend1")
	if !node.IsHealthy() {
		t.Error("Backend should start healthy")
	}
}

// TestProxyServer_HealthChecker_Shutdown tests that health checker is properly closed on shutdown
func TestProxyServer_HealthChecker_Shutdown(t *testing.T) {
	backend := startTCPBackend(t, "backend1")
	defer backend.Close()

	cfg := &conf.Config{
		Mode:   "tcp",
		Listen: "localhost:0",
		Nodes: []conf.Node{
			{Name: "backend1", Address: backend.addr, Weight: 1},
		},
		LoadBalancer: conf.LoadBalancerConfig{
			Algorithm: "round-robin",
		},
		HealthCheck: &conf.HealthCheckConfig{
			Enabled:            true,
			Interval:           100 * time.Millisecond,
			Timeout:            50 * time.Millisecond,
			UnhealthyThreshold: 2,
			HealthyThreshold:   2,
			Type:               "tcp",
		},
		Timeouts: conf.TimeoutConfig{
			Connect: 1 * time.Second,
			Read:    5 * time.Second,
			Write:   5 * time.Second,
		},
	}

	proxy, err := NewTCPServer(cfg)
	if err != nil {
		t.Fatalf("Failed to create proxy: %v", err)
	}

	time.Sleep(100 * time.Millisecond)

	// Shutdown should close health checker without error
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()

	done := make(chan error, 1)
	go func() {
		done <- proxy.Shutdown()
	}()

	select {
	case err := <-done:
		if err != nil {
			t.Errorf("Shutdown failed: %v", err)
		}
	case <-ctx.Done():
		t.Error("Shutdown timed out")
	}
}
