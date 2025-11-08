#!/bin/bash

################################################################################
# Laravel Application Deployment Script
# Description: Automates Laravel deployment process
# Usage: bash deploy-laravel.sh
# Tested on: Ubuntu 22.04 LTS, Ubuntu 20.04 LTS
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
APP_NAME="laravel"
APP_DIR="/var/www/${APP_NAME}"
BACKUP_DIR="/var/backups/${APP_NAME}"
PHP_VERSION="8.1"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# Function to print colored messages
print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}➜ $1${NC}"
}

print_header() {
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}================================${NC}"
}

# Check if running as appropriate user
check_user() {
    if [ "$EUID" -eq 0 ]; then
        print_error "Please don't run this script as root"
        print_info "Run as your deployment user: bash deploy-laravel.sh"
        exit 1
    fi
}

# Check prerequisites
check_prerequisites() {
    print_info "Checking prerequisites..."

    # Check if composer is installed
    if ! command -v composer &> /dev/null; then
        print_error "Composer is not installed"
        echo "Install with: curl -sS https://getcomposer.org/installer | php && sudo mv composer.phar /usr/local/bin/composer"
        exit 1
    fi

    # Check if PHP is installed
    if ! command -v php &> /dev/null; then
        print_error "PHP is not installed"
        exit 1
    fi

    # Check PHP version
    PHP_INSTALLED=$(php -r "echo PHP_VERSION;" | cut -d. -f1,2)
    print_info "PHP version: $PHP_INSTALLED"

    # Check if git is installed
    if ! command -v git &> /dev/null; then
        print_error "Git is not installed"
        exit 1
    fi

    print_success "All prerequisites met"
}

# Backup current installation
backup_current() {
    if [ -d "$APP_DIR" ]; then
        print_info "Creating backup of current installation..."

        mkdir -p "$BACKUP_DIR"

        cd "$APP_DIR"
        tar -czf "${BACKUP_DIR}/backup_${TIMESTAMP}.tar.gz" \
            --exclude=node_modules \
            --exclude=vendor \
            --exclude=storage/framework/cache \
            --exclude=storage/logs \
            .

        print_success "Backup created: backup_${TIMESTAMP}.tar.gz"

        # Keep only last 5 backups
        cd "$BACKUP_DIR"
        ls -t backup_*.tar.gz | tail -n +6 | xargs -r rm
        print_info "Old backups cleaned up"
    else
        print_info "No existing installation to backup"
    fi
}

# Put application in maintenance mode
enable_maintenance() {
    if [ -d "$APP_DIR" ] && [ -f "$APP_DIR/artisan" ]; then
        print_info "Enabling maintenance mode..."
        cd "$APP_DIR"
        php artisan down --message="Deployment in progress. We'll be back shortly!" --retry=60 || true
        print_success "Maintenance mode enabled"
    fi
}

# Disable maintenance mode
disable_maintenance() {
    if [ -d "$APP_DIR" ] && [ -f "$APP_DIR/artisan" ]; then
        print_info "Disabling maintenance mode..."
        cd "$APP_DIR"
        php artisan up
        print_success "Application is now live!"
    fi
}

# Pull latest code from repository
pull_code() {
    print_info "Pulling latest code..."

    if [ ! -d "$APP_DIR" ]; then
        print_error "Application directory not found: $APP_DIR"
        print_info "Please clone your repository first:"
        echo "git clone <your-repo-url> $APP_DIR"
        exit 1
    fi

    cd "$APP_DIR"

    # Fetch latest changes
    git fetch origin

    # Get current branch
    CURRENT_BRANCH=$(git branch --show-current)
    print_info "Current branch: $CURRENT_BRANCH"

    # Pull changes
    git pull origin "$CURRENT_BRANCH"

    print_success "Code updated successfully"
}

# Install/Update dependencies
install_dependencies() {
    print_info "Installing Composer dependencies..."

    cd "$APP_DIR"

    # Install PHP dependencies
    composer install \
        --no-interaction \
        --no-dev \
        --prefer-dist \
        --optimize-autoloader

    print_success "Composer dependencies installed"

    # Check if package.json exists
    if [ -f "package.json" ]; then
        print_info "Installing NPM dependencies..."

        if command -v npm &> /dev/null; then
            npm ci --production
            print_success "NPM dependencies installed"

            # Build assets if needed
            if grep -q "build" package.json; then
                print_info "Building assets..."
                npm run build
                print_success "Assets built successfully"
            fi
        else
            print_info "NPM not found, skipping frontend build"
        fi
    fi
}

# Run database migrations
run_migrations() {
    print_info "Running database migrations..."

    cd "$APP_DIR"

    # Check if .env file exists
    if [ ! -f ".env" ]; then
        print_error ".env file not found!"
        print_info "Please create .env file with database credentials"
        exit 1
    fi

    # Run migrations
    php artisan migrate --force

    print_success "Migrations completed"
}

# Clear and cache configurations
optimize_application() {
    print_info "Optimizing application..."

    cd "$APP_DIR"

    # Clear all caches
    print_info "Clearing caches..."
    php artisan config:clear
    php artisan cache:clear
    php artisan view:clear
    php artisan route:clear
    php artisan event:clear

    # Cache configurations
    print_info "Caching configurations..."
    php artisan config:cache
    php artisan route:cache
    php artisan view:cache
    php artisan event:cache

    # Optimize autoloader
    composer dump-autoload --optimize

    # Run Laravel optimization
    php artisan optimize

    print_success "Application optimized"
}

# Set proper permissions
set_permissions() {
    print_info "Setting file permissions..."

    cd "$APP_DIR"

    # Set ownership
    sudo chown -R $USER:www-data "$APP_DIR"

    # Set directory permissions
    find "$APP_DIR" -type d -exec chmod 755 {} \;

    # Set file permissions
    find "$APP_DIR" -type f -exec chmod 644 {} \;

    # Set storage and bootstrap/cache permissions
    sudo chmod -R 775 "$APP_DIR/storage"
    sudo chmod -R 775 "$APP_DIR/bootstrap/cache"

    # Ensure www-data can write to storage
    sudo chown -R www-data:www-data "$APP_DIR/storage"
    sudo chown -R www-data:www-data "$APP_DIR/bootstrap/cache"

    print_success "Permissions set correctly"
}

# Restart services
restart_services() {
    print_info "Restarting services..."

    # Restart PHP-FPM
    if systemctl list-units --full --all | grep -q "php${PHP_VERSION}-fpm.service"; then
        sudo systemctl reload "php${PHP_VERSION}-fpm"
        print_success "PHP-FPM reloaded"
    fi

    # Restart queue workers if service exists
    if systemctl list-units --full --all | grep -q "laravel-queue.service"; then
        print_info "Restarting queue workers..."
        php artisan queue:restart
        sudo systemctl restart laravel-queue
        print_success "Queue workers restarted"
    fi

    # Restart Horizon if installed
    if [ -f "$APP_DIR/artisan" ] && php artisan list | grep -q horizon; then
        if systemctl list-units --full --all | grep -q "laravel-horizon.service"; then
            sudo systemctl restart laravel-horizon
            print_success "Horizon restarted"
        fi
    fi

    # Reload Nginx
    if command -v nginx &> /dev/null; then
        sudo nginx -t && sudo systemctl reload nginx
        print_success "Nginx reloaded"
    fi
}

# Health check
health_check() {
    print_info "Running health checks..."

    cd "$APP_DIR"

    # Check if Laravel is accessible
    if php artisan --version &> /dev/null; then
        print_success "Laravel is responding"
        php artisan --version
    else
        print_error "Laravel health check failed"
        return 1
    fi

    # Check database connection
    if php artisan migrate:status &> /dev/null; then
        print_success "Database connection OK"
    else
        print_error "Database connection failed"
        return 1
    fi

    # Check if storage is writable
    if [ -w "$APP_DIR/storage" ]; then
        print_success "Storage is writable"
    else
        print_error "Storage is not writable"
        return 1
    fi

    print_success "All health checks passed"
}

# Rollback to previous version
rollback() {
    print_info "Rolling back to previous version..."

    LATEST_BACKUP=$(ls -t "${BACKUP_DIR}"/backup_*.tar.gz 2>/dev/null | head -1)

    if [ -z "$LATEST_BACKUP" ]; then
        print_error "No backup found to rollback"
        exit 1
    fi

    print_info "Restoring from: $LATEST_BACKUP"

    # Enable maintenance mode
    enable_maintenance

    # Extract backup
    cd "$APP_DIR"
    tar -xzf "$LATEST_BACKUP"

    # Set permissions
    set_permissions

    # Restart services
    restart_services

    # Disable maintenance mode
    disable_maintenance

    print_success "Rollback completed successfully"
}

# Main deployment function
deploy() {
    print_header "Laravel Deployment Started"
    echo ""

    # Check user
    check_user

    # Check prerequisites
    check_prerequisites

    # Create backup
    backup_current

    # Enable maintenance mode
    enable_maintenance

    # Pull latest code
    pull_code

    # Install dependencies
    install_dependencies

    # Run migrations
    run_migrations

    # Optimize application
    optimize_application

    # Set permissions
    set_permissions

    # Restart services
    restart_services

    # Run health checks
    if health_check; then
        # Disable maintenance mode
        disable_maintenance

        echo ""
        print_header "Deployment Completed Successfully!"
        echo ""
        print_success "Application is live and healthy"
        print_info "Backup saved to: ${BACKUP_DIR}/backup_${TIMESTAMP}.tar.gz"
    else
        print_error "Health checks failed!"
        print_info "Application remains in maintenance mode"
        echo ""
        read -p "Do you want to rollback? (y/n): " ROLLBACK
        if [[ "$ROLLBACK" =~ ^[Yy]$ ]]; then
            rollback
        fi
        exit 1
    fi
}

# Script execution
case "${1:-deploy}" in
    deploy)
        deploy
        ;;
    rollback)
        rollback
        ;;
    health)
        health_check
        ;;
    maintenance:enable)
        enable_maintenance
        ;;
    maintenance:disable)
        disable_maintenance
        ;;
    *)
        echo "Usage: $0 {deploy|rollback|health|maintenance:enable|maintenance:disable}"
        echo ""
        echo "Commands:"
        echo "  deploy              - Deploy latest code (default)"
        echo "  rollback            - Rollback to previous version"
        echo "  health              - Run health checks"
        echo "  maintenance:enable  - Enable maintenance mode"
        echo "  maintenance:disable - Disable maintenance mode"
        exit 1
        ;;
esac
