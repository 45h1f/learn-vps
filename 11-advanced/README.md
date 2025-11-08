# Advanced Topics and Optimization

This directory is for advanced VPS management topics, performance optimization, scaling strategies, and containerization.

## 📚 Topics Covered

As you progress through your VPS learning journey, this directory will contain resources for:

### 1. Performance Optimization
- Application profiling and tuning
- Database query optimization
- Caching strategies (Redis, Memcached)
- CDN integration
- HTTP/2 and HTTP/3
- Asset optimization

### 2. Scaling Strategies
- Horizontal vs Vertical scaling
- Load balancing with Nginx
- Database replication (Master-Slave)
- Redis clustering
- Session management across servers
- Microservices architecture

### 3. Containerization
- Docker basics and best practices
- Docker Compose for multi-container apps
- Container orchestration
- Kubernetes introduction
- Container security

### 4. High Availability
- Zero-downtime deployments
- Blue-green deployments
- Rolling updates
- Failover strategies
- Health checks and auto-recovery

### 5. Security Hardening
- Advanced firewall rules
- Intrusion detection (OSSEC, Tripwire)
- SELinux/AppArmor
- Rate limiting and DDoS protection
- Security scanning and auditing

## 🐳 Docker Basics

### Why Docker?

Benefits:
- **Consistency**: Same environment everywhere
- **Isolation**: Applications don't interfere
- **Portability**: Deploy anywhere
- **Efficiency**: Lightweight compared to VMs
- **Scalability**: Easy to scale containers

### Docker Installation

```bash
# Update system
sudo apt update

# Install dependencies
sudo apt install -y apt-transport-https ca-certificates curl software-properties-common

# Add Docker GPG key
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

# Add Docker repository
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install Docker
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io

# Add user to docker group
sudo usermod -aG docker $USER

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Verify installation
docker --version
docker-compose --version
```

### Quick Docker Commands

```bash
# Container Management
docker ps                          # List running containers
docker ps -a                       # List all containers
docker run -d nginx                # Run container in background
docker stop container_id           # Stop container
docker start container_id          # Start container
docker restart container_id        # Restart container
docker rm container_id             # Remove container
docker logs container_id           # View logs
docker exec -it container_id bash  # Access container shell

# Image Management
docker images                      # List images
docker pull image_name            # Download image
docker build -t name .            # Build image
docker rmi image_id               # Remove image
docker tag source target          # Tag image

# System Management
docker system df                  # Show disk usage
docker system prune               # Clean up unused resources
docker stats                      # Show resource usage
```

### Dockerizing Laravel

`Dockerfile`:
```dockerfile
FROM php:8.1-fpm

# Install dependencies
RUN apt-get update && apt-get install -y \
    git curl libpng-dev libonig-dev libxml2-dev zip unzip

# Install PHP extensions
RUN docker-php-ext-install pdo_mysql mbstring exif pcntl bcmath gd

# Install Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Set working directory
WORKDIR /var/www

# Copy application
COPY . .

# Install dependencies
RUN composer install --no-dev --optimize-autoloader

# Set permissions
RUN chown -R www-data:www-data /var/www

EXPOSE 9000
CMD ["php-fpm"]
```

`docker-compose.yml`:
```yaml
version: '3.8'

services:
  app:
    build: .
    container_name: laravel-app
    restart: unless-stopped
    volumes:
      - ./:/var/www
    networks:
      - laravel

  nginx:
    image: nginx:alpine
    container_name: laravel-nginx
    restart: unless-stopped
    ports:
      - "80:80"
    volumes:
      - ./:/var/www
      - ./nginx.conf:/etc/nginx/conf.d/default.conf
    networks:
      - laravel

  mysql:
    image: mysql:8.0
    container_name: laravel-mysql
    restart: unless-stopped
    environment:
      MYSQL_DATABASE: laravel
      MYSQL_ROOT_PASSWORD: secret
      MYSQL_USER: laravel
      MYSQL_PASSWORD: secret
    volumes:
      - mysql_data:/var/lib/mysql
    networks:
      - laravel

  redis:
    image: redis:alpine
    container_name: laravel-redis
    restart: unless-stopped
    networks:
      - laravel

networks:
  laravel:
    driver: bridge

volumes:
  mysql_data:
```

### Dockerizing Go Application

`Dockerfile`:
```dockerfile
# Build stage
FROM golang:1.21-alpine AS builder

WORKDIR /app

# Copy go mod files
COPY go.mod go.sum ./
RUN go mod download

# Copy source code
COPY . .

# Build binary
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o main .

# Final stage
FROM alpine:latest

RUN apk --no-cache add ca-certificates

WORKDIR /root/

# Copy binary from builder
COPY --from=builder /app/main .

EXPOSE 8080

CMD ["./main"]
```

`docker-compose.yml`:
```yaml
version: '3.8'

services:
  app:
    build: .
    container_name: go-app
    restart: unless-stopped
    ports:
      - "8080:8080"
    environment:
      - GO_ENV=production
      - DATABASE_URL=postgres://user:pass@postgres:5432/dbname
    depends_on:
      - postgres
      - redis
    networks:
      - goapp

  postgres:
    image: postgres:15-alpine
    container_name: go-postgres
    restart: unless-stopped
    environment:
      POSTGRES_DB: appdb
      POSTGRES_USER: user
      POSTGRES_PASSWORD: password
    volumes:
      - postgres_data:/var/lib/postgresql/data
    networks:
      - goapp

  redis:
    image: redis:alpine
    container_name: go-redis
    restart: unless-stopped
    networks:
      - goapp

networks:
  goapp:
    driver: bridge

volumes:
  postgres_data:
```

## ⚡ Performance Optimization

### Nginx Optimization

```nginx
# Worker optimization
worker_processes auto;
worker_rlimit_nofile 65535;

events {
    worker_connections 4096;
    use epoll;
    multi_accept on;
}

# FastCGI Cache for Laravel
fastcgi_cache_path /var/cache/nginx levels=1:2 keys_zone=laravel:100m inactive=60m;
fastcgi_cache_key "$scheme$request_method$host$request_uri";

# Gzip compression
gzip on;
gzip_comp_level 6;
gzip_min_length 256;
gzip_types text/plain text/css application/json application/javascript;

# Browser caching
location ~* \.(jpg|jpeg|png|gif|ico|css|js)$ {
    expires 365d;
    add_header Cache-Control "public, immutable";
}
```

### Database Optimization

```sql
-- MySQL Query Optimization
EXPLAIN SELECT * FROM users WHERE email = 'test@example.com';

-- Add indexes
CREATE INDEX idx_email ON users(email);
CREATE INDEX idx_created_at ON posts(created_at);

-- Optimize tables
OPTIMIZE TABLE users;
ANALYZE TABLE posts;
```

### Redis Caching

```php
// Laravel Cache
Cache::remember('users', 3600, function() {
    return User::all();
});

// Session in Redis
// .env
SESSION_DRIVER=redis
CACHE_DRIVER=redis
```

```go
// Go with Redis
import "github.com/go-redis/redis/v8"

rdb := redis.NewClient(&redis.Options{
    Addr: "localhost:6379",
})

// Cache data
rdb.Set(ctx, "key", "value", time.Hour)

// Get data
val, err := rdb.Get(ctx, "key").Result()
```

## 🔄 Load Balancing

### Nginx Load Balancer

```nginx
upstream backend {
    least_conn;  # Load balancing method
    
    server 192.168.1.10:8080 weight=3;
    server 192.168.1.11:8080 weight=2;
    server 192.168.1.12:8080 weight=1;
    
    # Health checks
    server 192.168.1.13:8080 backup;
}

server {
    listen 80;
    server_name example.com;
    
    location / {
        proxy_pass http://backend;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

### Database Replication

**Master-Slave Setup (MySQL)**:

```sql
-- On Master
CREATE USER 'replicator'@'%' IDENTIFIED BY 'password';
GRANT REPLICATION SLAVE ON *.* TO 'replicator'@'%';
FLUSH PRIVILEGES;
SHOW MASTER STATUS;

-- On Slave
CHANGE MASTER TO
    MASTER_HOST='master-ip',
    MASTER_USER='replicator',
    MASTER_PASSWORD='password',
    MASTER_LOG_FILE='mysql-bin.000001',
    MASTER_LOG_POS=154;

START SLAVE;
SHOW SLAVE STATUS\G
```

## 🛡️ Advanced Security

### Fail2Ban Custom Filters

```ini
# /etc/fail2ban/filter.d/nginx-limit-req.conf
[Definition]
failregex = limiting requests, excess: .* by zone .* client: <HOST>
ignoreregex =
```

```ini
# /etc/fail2ban/jail.local
[nginx-limit-req]
enabled = true
filter = nginx-limit-req
logpath = /var/log/nginx/error.log
maxretry = 5
findtime = 600
bantime = 7200
```

### WAF with ModSecurity

```bash
# Install ModSecurity for Nginx
sudo apt install libnginx-mod-security

# Configure OWASP rules
cd /etc/nginx/modsec
git clone https://github.com/coreruleset/coreruleset
```

### Rate Limiting

```nginx
# Define zones
limit_req_zone $binary_remote_addr zone=general:10m rate=10r/s;
limit_req_zone $binary_remote_addr zone=api:10m rate=5r/s;

# Apply limits
location /api/ {
    limit_req zone=api burst=20 nodelay;
    limit_req_status 429;
}
```

## 📊 APM (Application Performance Monitoring)

### Options:
1. **New Relic** - Full-featured APM
2. **Datadog** - Infrastructure + APM
3. **Sentry** - Error tracking
4. **Elastic APM** - Open source
5. **Prometheus + Grafana** - Metrics

### Laravel with Telescope

```bash
composer require laravel/telescope
php artisan telescope:install
php artisan migrate
```

### Go with Prometheus

```go
import (
    "github.com/prometheus/client_golang/prometheus"
    "github.com/prometheus/client_golang/prometheus/promhttp"
)

// Define metrics
var (
    requestDuration = prometheus.NewHistogramVec(
        prometheus.HistogramOpts{
            Name: "http_request_duration_seconds",
            Help: "HTTP request duration",
        },
        []string{"method", "endpoint"},
    )
)

// Expose metrics
http.Handle("/metrics", promhttp.Handler())
```

## 📈 Scaling Checklist

- [ ] Implement caching (Redis)
- [ ] Set up CDN for static assets
- [ ] Optimize database queries
- [ ] Add database indexes
- [ ] Enable database connection pooling
- [ ] Implement queue workers
- [ ] Set up load balancer
- [ ] Configure database replication
- [ ] Implement auto-scaling
- [ ] Set up monitoring and alerts
- [ ] Optimize images and assets
- [ ] Enable HTTP/2 or HTTP/3
- [ ] Implement rate limiting
- [ ] Use background jobs for heavy tasks
- [ ] Consider microservices architecture

## 🎯 Performance Benchmarks

### Apache Bench
```bash
ab -n 10000 -c 100 https://example.com/
```

### wrk
```bash
wrk -t4 -c100 -d30s https://example.com/
```

### siege
```bash
siege -c 50 -t 1M https://example.com/
```

## 📚 Learning Resources

### Books
- "Designing Data-Intensive Applications" by Martin Kleppmann
- "Web Scalability for Startup Engineers" by Artur Ejsmont
- "Docker Deep Dive" by Nigel Poulton
- "Kubernetes in Action" by Marko Lukša

### Online Courses
- Docker Mastery (Udemy)
- Kubernetes for Absolute Beginners (Udemy)
- AWS Certified Solutions Architect
- Performance Engineering on Web

### Websites
- [12factor.net](https://12factor.net/) - Best practices for web apps
- [Docker Documentation](https://docs.docker.com/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Nginx Performance Tuning](https://www.nginx.com/blog/tuning-nginx/)

## 🔗 Related Directories

- `../03-web-server/` - Basic web server configuration
- `../09-monitoring/` - Monitoring setup
- `../10-backup/` - Backup strategies
- `../08-cicd/` - Deployment automation

## 📝 Next Steps

Once you've mastered the basics:

1. **Week 9-10**: Performance optimization
   - Implement caching
   - Optimize database
   - Set up CDN

2. **Week 11-12**: Docker and containers
   - Containerize applications
   - Learn Docker Compose
   - Deploy with containers

3. **Week 13-14**: Scaling
   - Set up load balancer
   - Implement replication
   - Plan for horizontal scaling

4. **Week 15-16**: Advanced topics
   - Kubernetes basics
   - Microservices
   - Advanced security

## 💡 Pro Tips

1. **Start Simple**: Don't over-engineer early
2. **Measure First**: Profile before optimizing
3. **Automate Everything**: Use scripts and CI/CD
4. **Monitor Constantly**: Know what's happening
5. **Plan for Failure**: Build resilient systems
6. **Document Changes**: Future you will thank you
7. **Test Thoroughly**: Especially performance changes
8. **Security First**: Always consider security implications

---

**Remember**: Advanced doesn't mean complicated. It means understanding deeply and implementing thoughtfully.

Keep learning, keep building! 🚀