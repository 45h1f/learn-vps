# Simple Task API - Go Sample Application

A simple RESTful API built with Go standard library for learning VPS deployment.

## Features

- ✅ RESTful API endpoints
- ✅ In-memory task storage
- ✅ CORS support
- ✅ Request logging middleware
- ✅ Graceful shutdown
- ✅ Health check endpoint
- ✅ No external dependencies (uses only Go standard library)

## API Endpoints

### General

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET    | `/`      | API information and available endpoints |
| GET    | `/health` | Health check endpoint |

### Tasks

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET    | `/tasks` | Get all tasks |
| POST   | `/tasks` | Create a new task |
| GET    | `/tasks/{id}` | Get a specific task |
| PUT    | `/tasks/{id}` | Update a task |
| DELETE | `/tasks/{id}` | Delete a task |

## Quick Start

### Local Development

```bash
# Clone or download this file
cd simple-api

# Initialize Go module (if not already done)
go mod init simple-api

# Run the application
go run main.go

# Or build and run
go build -o simple-api
./simple-api
```

The server will start on `http://127.0.0.1:8080`

### Environment Variables

```bash
HOST=127.0.0.1  # Default: 127.0.0.1
PORT=8080       # Default: 8080
```

Example:
```bash
HOST=0.0.0.0 PORT=3000 go run main.go
```

## API Usage Examples

### 1. Get API Information
```bash
curl http://localhost:8080/
```

Response:
```json
{
  "success": true,
  "message": "Welcome to Simple Task API",
  "data": {
    "version": "1.0.0",
    "endpoints": {
      "GET /": "API information",
      "GET /health": "Health check",
      "GET /tasks": "Get all tasks",
      "POST /tasks": "Create a new task",
      "GET /tasks/{id}": "Get a specific task",
      "PUT /tasks/{id}": "Update a task",
      "DELETE /tasks/{id}": "Delete a task"
    }
  }
}
```

### 2. Health Check
```bash
curl http://localhost:8080/health
```

Response:
```json
{
  "success": true,
  "message": "Service is healthy",
  "data": {
    "status": "ok",
    "timestamp": 1704067200,
    "uptime": "5m30s"
  }
}
```

### 3. Create a Task
```bash
curl -X POST http://localhost:8080/tasks \
  -H "Content-Type: application/json" \
  -d '{"title": "Learn Go deployment"}'
```

Response:
```json
{
  "success": true,
  "message": "Task created successfully",
  "data": {
    "id": 1,
    "title": "Learn Go deployment",
    "completed": false,
    "created_at": "2024-01-01T10:00:00Z"
  }
}
```

### 4. Get All Tasks
```bash
curl http://localhost:8080/tasks
```

Response:
```json
{
  "success": true,
  "message": "Tasks retrieved successfully",
  "data": [
    {
      "id": 1,
      "title": "Learn Go deployment",
      "completed": false,
      "created_at": "2024-01-01T10:00:00Z"
    }
  ]
}
```

### 5. Get a Specific Task
```bash
curl http://localhost:8080/tasks/1
```

Response:
```json
{
  "success": true,
  "message": "Task retrieved successfully",
  "data": {
    "id": 1,
    "title": "Learn Go deployment",
    "completed": false,
    "created_at": "2024-01-01T10:00:00Z"
  }
}
```

### 6. Update a Task
```bash
# Update title
curl -X PUT http://localhost:8080/tasks/1 \
  -H "Content-Type: application/json" \
  -d '{"title": "Master Go deployment"}'

# Mark as completed
curl -X PUT http://localhost:8080/tasks/1 \
  -H "Content-Type: application/json" \
  -d '{"completed": true}'

# Update both
curl -X PUT http://localhost:8080/tasks/1 \
  -H "Content-Type: application/json" \
  -d '{"title": "Master Go deployment", "completed": true}'
```

Response:
```json
{
  "success": true,
  "message": "Task updated successfully",
  "data": {
    "id": 1,
    "title": "Master Go deployment",
    "completed": true,
    "created_at": "2024-01-01T10:00:00Z"
  }
}
```

### 7. Delete a Task
```bash
curl -X DELETE http://localhost:8080/tasks/1
```

Response:
```json
{
  "success": true,
  "message": "Task deleted successfully"
}
```

## Building for Production

### Build Static Binary
```bash
# For Linux (on Linux or any OS)
CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -o simple-api

# With optimizations (smaller binary)
CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build \
  -a -installsuffix cgo \
  -ldflags="-s -w" \
  -o simple-api
```

### Build for Different Platforms
```bash
# For Windows
GOOS=windows GOARCH=amd64 go build -o simple-api.exe

# For macOS
GOOS=darwin GOARCH=amd64 go build -o simple-api

# For ARM (Raspberry Pi, etc.)
GOOS=linux GOARCH=arm GOARM=7 go build -o simple-api
```

## VPS Deployment

### Method 1: Manual Deployment

```bash
# 1. Build the binary on your local machine
CGO_ENABLED=0 GOOS=linux go build -o simple-api

# 2. Copy to VPS
scp simple-api user@your-vps-ip:/tmp/

# 3. SSH into VPS
ssh user@your-vps-ip

# 4. Move and setup
sudo mkdir -p /opt/simple-api
sudo mv /tmp/simple-api /opt/simple-api/
sudo chmod +x /opt/simple-api/simple-api

# 5. Create systemd service (see ../systemd-services/goapp.service)
sudo nano /etc/systemd/system/simple-api.service

# 6. Start service
sudo systemctl daemon-reload
sudo systemctl enable simple-api
sudo systemctl start simple-api
sudo systemctl status simple-api
```

### Method 2: Deploy Script

Create `deploy.sh`:
```bash
#!/bin/bash
set -e

# Configuration
APP_NAME="simple-api"
VPS_USER="your-username"
VPS_HOST="your-vps-ip"
VPS_PATH="/opt/$APP_NAME"

echo "Building application..."
CGO_ENABLED=0 GOOS=linux go build -o $APP_NAME

echo "Copying to VPS..."
scp $APP_NAME $VPS_USER@$VPS_HOST:/tmp/

echo "Deploying on VPS..."
ssh $VPS_USER@$VPS_HOST << EOF
  sudo systemctl stop $APP_NAME
  sudo cp /tmp/$APP_NAME $VPS_PATH/
  sudo chmod +x $VPS_PATH/$APP_NAME
  sudo systemctl start $APP_NAME
  sudo systemctl status $APP_NAME
EOF

echo "Deployment complete!"
```

Make it executable:
```bash
chmod +x deploy.sh
./deploy.sh
```

## Systemd Service Configuration

Create `/etc/systemd/system/simple-api.service`:

```ini
[Unit]
Description=Simple Task API
After=network.target

[Service]
Type=simple
User=goapp
WorkingDirectory=/opt/simple-api
ExecStart=/opt/simple-api/simple-api
Restart=always
RestartSec=5s

Environment="HOST=127.0.0.1"
Environment="PORT=8080"

[Install]
WantedBy=multi-user.target
```

## Nginx Configuration

Create `/etc/nginx/sites-available/simple-api`:

```nginx
upstream simple_api {
    server 127.0.0.1:8080;
    keepalive 32;
}

server {
    listen 80;
    server_name api.example.com;

    location / {
        proxy_pass http://simple_api;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location /health {
        proxy_pass http://simple_api;
        access_log off;
    }
}
```

Enable and reload:
```bash
sudo ln -s /etc/nginx/sites-available/simple-api /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

## Monitoring

### Check Service Status
```bash
sudo systemctl status simple-api
```

### View Logs
```bash
# Follow logs in real-time
journalctl -u simple-api -f

# Last 100 lines
journalctl -u simple-api -n 100

# Since 1 hour ago
journalctl -u simple-api --since "1 hour ago"

# With timestamps
journalctl -u simple-api -o short-iso
```

### Check if Port is Listening
```bash
sudo netstat -tlpn | grep 8080
# or
sudo ss -tlpn | grep 8080
```

### Test Backend Directly
```bash
curl http://127.0.0.1:8080/health
```

## Testing

### Manual Testing
```bash
# Create multiple tasks
for i in {1..5}; do
  curl -X POST http://localhost:8080/tasks \
    -H "Content-Type: application/json" \
    -d "{\"title\": \"Task $i\"}"
done

# Get all tasks
curl http://localhost:8080/tasks

# Update a task
curl -X PUT http://localhost:8080/tasks/1 \
  -H "Content-Type: application/json" \
  -d '{"completed": true}'

# Delete a task
curl -X DELETE http://localhost:8080/tasks/1
```

### Load Testing with Apache Bench
```bash
# Install Apache Bench
sudo apt install apache2-utils

# Test 1000 requests, 10 concurrent
ab -n 1000 -c 10 http://localhost:8080/

# Test POST endpoint
ab -n 100 -c 5 -p post_data.json -T application/json http://localhost:8080/tasks
```

## Troubleshooting

### Application won't start
```bash
# Check if port is already in use
sudo netstat -tlpn | grep 8080

# Check logs
journalctl -u simple-api -n 50

# Try running manually
sudo -u goapp /opt/simple-api/simple-api
```

### Can't connect through Nginx
```bash
# Test backend directly
curl http://127.0.0.1:8080/health

# Check Nginx logs
sudo tail -f /var/log/nginx/error.log

# Test Nginx config
sudo nginx -t

# Check if Nginx is running
sudo systemctl status nginx
```

### Permission issues
```bash
# Ensure binary is executable
sudo chmod +x /opt/simple-api/simple-api

# Check ownership
sudo chown -R goapp:goapp /opt/simple-api
```

## Improvements for Production

1. **Add Database**: Replace in-memory storage with PostgreSQL/MySQL
2. **Add Authentication**: Implement JWT or OAuth2
3. **Add Validation**: Use validator library for input validation
4. **Add Rate Limiting**: Prevent API abuse
5. **Add Caching**: Use Redis for frequently accessed data
6. **Add Metrics**: Expose Prometheus metrics
7. **Add Tests**: Write unit and integration tests
8. **Add Documentation**: Use Swagger/OpenAPI
9. **Add Logging**: Use structured logging (zap, logrus)
10. **Add Configuration**: Use config files or environment management

## Learn More

- [Go Documentation](https://golang.org/doc/)
- [Go Web Programming](https://golang.org/doc/articles/wiki/)
- [Effective Go](https://golang.org/doc/effective_go)
- [Go by Example](https://gobyexample.com/)

## License

This is a sample application for educational purposes. Feel free to use and modify as needed.