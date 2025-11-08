package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
	"os/signal"
	"sync"
	"syscall"
	"time"
)

// Response represents a standard API response
type Response struct {
	Success bool        `json:"success"`
	Message string      `json:"message"`
	Data    interface{} `json:"data,omitempty"`
}

// Task represents a simple task item
type Task struct {
	ID        int       `json:"id"`
	Title     string    `json:"title"`
	Completed bool      `json:"completed"`
	CreatedAt time.Time `json:"created_at"`
}

// TaskStore manages tasks in memory
type TaskStore struct {
	mu     sync.RWMutex
	tasks  map[int]*Task
	nextID int
}

var store = &TaskStore{
	tasks:  make(map[int]*Task),
	nextID: 1,
}

// Middleware for logging requests
func loggingMiddleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		next.ServeHTTP(w, r)
		log.Printf("%s %s %s", r.Method, r.RequestURI, time.Since(start))
	})
}

// Middleware for CORS
func corsMiddleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type, Authorization")

		if r.Method == "OPTIONS" {
			w.WriteHeader(http.StatusOK)
			return
		}

		next.ServeHTTP(w, r)
	})
}

// Helper function to send JSON response
func sendJSON(w http.ResponseWriter, status int, data interface{}) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	json.NewEncoder(w).Encode(data)
}

// Home handler
func homeHandler(w http.ResponseWriter, r *http.Request) {
	response := Response{
		Success: true,
		Message: "Welcome to Simple Task API",
		Data: map[string]interface{}{
			"version": "1.0.0",
			"endpoints": map[string]string{
				"GET /":              "API information",
				"GET /health":        "Health check",
				"GET /tasks":         "Get all tasks",
				"POST /tasks":        "Create a new task",
				"GET /tasks/{id}":    "Get a specific task",
				"PUT /tasks/{id}":    "Update a task",
				"DELETE /tasks/{id}": "Delete a task",
			},
		},
	}
	sendJSON(w, http.StatusOK, response)
}

// Health check handler
func healthHandler(w http.ResponseWriter, r *http.Request) {
	response := Response{
		Success: true,
		Message: "Service is healthy",
		Data: map[string]interface{}{
			"status":    "ok",
			"timestamp": time.Now().Unix(),
			"uptime":    time.Since(startTime).String(),
		},
	}
	sendJSON(w, http.StatusOK, response)
}

// Get all tasks
func getTasksHandler(w http.ResponseWriter, r *http.Request) {
	store.mu.RLock()
	defer store.mu.RUnlock()

	tasks := make([]*Task, 0, len(store.tasks))
	for _, task := range store.tasks {
		tasks = append(tasks, task)
	}

	response := Response{
		Success: true,
		Message: "Tasks retrieved successfully",
		Data:    tasks,
	}
	sendJSON(w, http.StatusOK, response)
}

// Create a new task
func createTaskHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		sendJSON(w, http.StatusMethodNotAllowed, Response{
			Success: false,
			Message: "Method not allowed",
		})
		return
	}

	var input struct {
		Title string `json:"title"`
	}

	if err := json.NewDecoder(r.Body).Decode(&input); err != nil {
		sendJSON(w, http.StatusBadRequest, Response{
			Success: false,
			Message: "Invalid request body",
		})
		return
	}

	if input.Title == "" {
		sendJSON(w, http.StatusBadRequest, Response{
			Success: false,
			Message: "Title is required",
		})
		return
	}

	store.mu.Lock()
	task := &Task{
		ID:        store.nextID,
		Title:     input.Title,
		Completed: false,
		CreatedAt: time.Now(),
	}
	store.tasks[task.ID] = task
	store.nextID++
	store.mu.Unlock()

	response := Response{
		Success: true,
		Message: "Task created successfully",
		Data:    task,
	}
	sendJSON(w, http.StatusCreated, response)
}

// Get a specific task
func getTaskHandler(w http.ResponseWriter, r *http.Request) {
	// Simple ID extraction from path
	var id int
	fmt.Sscanf(r.URL.Path, "/tasks/%d", &id)

	if id == 0 {
		sendJSON(w, http.StatusBadRequest, Response{
			Success: false,
			Message: "Invalid task ID",
		})
		return
	}

	store.mu.RLock()
	task, exists := store.tasks[id]
	store.mu.RUnlock()

	if !exists {
		sendJSON(w, http.StatusNotFound, Response{
			Success: false,
			Message: "Task not found",
		})
		return
	}

	response := Response{
		Success: true,
		Message: "Task retrieved successfully",
		Data:    task,
	}
	sendJSON(w, http.StatusOK, response)
}

// Update a task
func updateTaskHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPut {
		sendJSON(w, http.StatusMethodNotAllowed, Response{
			Success: false,
			Message: "Method not allowed",
		})
		return
	}

	var id int
	fmt.Sscanf(r.URL.Path, "/tasks/%d", &id)

	if id == 0 {
		sendJSON(w, http.StatusBadRequest, Response{
			Success: false,
			Message: "Invalid task ID",
		})
		return
	}

	var input struct {
		Title     *string `json:"title"`
		Completed *bool   `json:"completed"`
	}

	if err := json.NewDecoder(r.Body).Decode(&input); err != nil {
		sendJSON(w, http.StatusBadRequest, Response{
			Success: false,
			Message: "Invalid request body",
		})
		return
	}

	store.mu.Lock()
	defer store.mu.Unlock()

	task, exists := store.tasks[id]
	if !exists {
		sendJSON(w, http.StatusNotFound, Response{
			Success: false,
			Message: "Task not found",
		})
		return
	}

	if input.Title != nil {
		task.Title = *input.Title
	}
	if input.Completed != nil {
		task.Completed = *input.Completed
	}

	response := Response{
		Success: true,
		Message: "Task updated successfully",
		Data:    task,
	}
	sendJSON(w, http.StatusOK, response)
}

// Delete a task
func deleteTaskHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodDelete {
		sendJSON(w, http.StatusMethodNotAllowed, Response{
			Success: false,
			Message: "Method not allowed",
		})
		return
	}

	var id int
	fmt.Sscanf(r.URL.Path, "/tasks/%d", &id)

	if id == 0 {
		sendJSON(w, http.StatusBadRequest, Response{
			Success: false,
			Message: "Invalid task ID",
		})
		return
	}

	store.mu.Lock()
	_, exists := store.tasks[id]
	if exists {
		delete(store.tasks, id)
	}
	store.mu.Unlock()

	if !exists {
		sendJSON(w, http.StatusNotFound, Response{
			Success: false,
			Message: "Task not found",
		})
		return
	}

	response := Response{
		Success: true,
		Message: "Task deleted successfully",
	}
	sendJSON(w, http.StatusOK, response)
}

// Router to handle task-related routes
func taskRouter(w http.ResponseWriter, r *http.Request) {
	// Match exact /tasks endpoint
	if r.URL.Path == "/tasks" {
		switch r.Method {
		case http.MethodGet:
			getTasksHandler(w, r)
		case http.MethodPost:
			createTaskHandler(w, r)
		default:
			sendJSON(w, http.StatusMethodNotAllowed, Response{
				Success: false,
				Message: "Method not allowed",
			})
		}
		return
	}

	// Match /tasks/{id} endpoints
	if len(r.URL.Path) > len("/tasks/") && r.URL.Path[:len("/tasks/")] == "/tasks/" {
		switch r.Method {
		case http.MethodGet:
			getTaskHandler(w, r)
		case http.MethodPut:
			updateTaskHandler(w, r)
		case http.MethodDelete:
			deleteTaskHandler(w, r)
		default:
			sendJSON(w, http.StatusMethodNotAllowed, Response{
				Success: false,
				Message: "Method not allowed",
			})
		}
		return
	}

	// No match
	sendJSON(w, http.StatusNotFound, Response{
		Success: false,
		Message: "Endpoint not found",
	})
}

var startTime time.Time

func main() {
	startTime = time.Now()

	// Get configuration from environment
	host := os.Getenv("HOST")
	if host == "" {
		host = "127.0.0.1"
	}

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	addr := fmt.Sprintf("%s:%s", host, port)

	// Setup routes
	mux := http.NewServeMux()
	mux.HandleFunc("/", homeHandler)
	mux.HandleFunc("/health", healthHandler)
	mux.HandleFunc("/tasks", taskRouter)
	mux.HandleFunc("/tasks/", taskRouter)

	// Apply middleware
	handler := loggingMiddleware(corsMiddleware(mux))

	// Create server
	srv := &http.Server{
		Addr:         addr,
		Handler:      handler,
		ReadTimeout:  15 * time.Second,
		WriteTimeout: 15 * time.Second,
		IdleTimeout:  60 * time.Second,
	}

	// Channel to listen for errors coming from the listener.
	serverErrors := make(chan error, 1)

	// Start the server
	go func() {
		log.Printf("Starting server on %s", addr)
		serverErrors <- srv.ListenAndServe()
	}()

	// Channel to listen for an interrupt or terminate signal from the OS.
	shutdown := make(chan os.Signal, 1)
	signal.Notify(shutdown, os.Interrupt, syscall.SIGTERM)

	// Block until we receive our signal.
	select {
	case err := <-serverErrors:
		log.Fatalf("Error starting server: %v", err)

	case sig := <-shutdown:
		log.Printf("Received signal %v, starting graceful shutdown", sig)

		// Give outstanding requests 30 seconds to complete.
		ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
		defer cancel()

		// Asking listener to shut down and shed load.
		if err := srv.Shutdown(ctx); err != nil {
			log.Printf("Graceful shutdown did not complete in 30s: %v", err)
			if err := srv.Close(); err != nil {
				log.Fatalf("Could not stop server gracefully: %v", err)
			}
		}

		log.Println("Server stopped gracefully")
	}
}
