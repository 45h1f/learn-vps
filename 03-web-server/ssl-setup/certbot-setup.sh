#!/bin/bash

################################################################################
# SSL Certificate Setup Script with Certbot (Let's Encrypt)
# Description: Automates SSL certificate installation for domains
# Usage: sudo bash certbot-setup.sh
# Tested on: Ubuntu 22.04 LTS, Ubuntu 20.04 LTS
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Please run this script as root or with sudo${NC}"
    exit 1
fi

echo -e "${BLUE}================================${NC}"
echo -e "${BLUE}SSL Certificate Setup (Let's Encrypt)${NC}"
echo -e "${BLUE}================================${NC}"
echo ""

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

# Check if command was successful
check_result() {
    if [ $? -eq 0 ]; then
        print_success "$1"
    else
        print_error "$2"
        exit 1
    fi
}

################################################################################
# STEP 1: Check Prerequisites
################################################################################

echo ""
print_info "Step 1: Checking prerequisites..."

# Check if Nginx is installed
if ! command -v nginx &> /dev/null; then
    print_error "Nginx is not installed. Please install Nginx first."
    echo "Run: sudo apt install nginx"
    exit 1
fi
print_success "Nginx is installed"

# Check if Nginx is running
if ! systemctl is-active --quiet nginx; then
    print_error "Nginx is not running. Please start Nginx first."
    echo "Run: sudo systemctl start nginx"
    exit 1
fi
print_success "Nginx is running"

################################################################################
# STEP 2: Install Certbot
################################################################################

echo ""
print_info "Step 2: Installing Certbot..."

apt update
apt install -y certbot python3-certbot-nginx
check_result "Certbot installed successfully" "Failed to install Certbot"

# Verify installation
certbot --version
print_success "Certbot version: $(certbot --version 2>&1)"

################################################################################
# STEP 3: Get Domain Information
################################################################################

echo ""
print_info "Step 3: Domain configuration..."
echo ""

# Ask for domain
read -p "Enter your domain name (e.g., example.com): " DOMAIN

if [ -z "$DOMAIN" ]; then
    print_error "Domain name cannot be empty"
    exit 1
fi

# Ask if include www subdomain
read -p "Include www subdomain? (y/n): " INCLUDE_WWW

# Build domain list
if [[ "$INCLUDE_WWW" =~ ^[Yy]$ ]]; then
    DOMAINS="-d $DOMAIN -d www.$DOMAIN"
    print_info "Will obtain certificate for: $DOMAIN and www.$DOMAIN"
else
    DOMAINS="-d $DOMAIN"
    print_info "Will obtain certificate for: $DOMAIN"
fi

################################################################################
# STEP 4: Verify Domain Points to Server
################################################################################

echo ""
print_info "Step 4: Verifying DNS configuration..."

# Get server IP
SERVER_IP=$(curl -s ifconfig.me)
print_info "Server IP: $SERVER_IP"

# Check domain DNS
DOMAIN_IP=$(dig +short $DOMAIN | tail -n1)
print_info "Domain IP: $DOMAIN_IP"

if [ "$SERVER_IP" != "$DOMAIN_IP" ]; then
    print_error "WARNING: Domain does not point to this server!"
    echo "Domain $DOMAIN points to: $DOMAIN_IP"
    echo "This server IP: $SERVER_IP"
    echo ""
    read -p "Continue anyway? (y/n): " CONTINUE
    if [[ ! "$CONTINUE" =~ ^[Yy]$ ]]; then
        echo "Exiting. Please update your DNS records and try again."
        exit 1
    fi
else
    print_success "Domain correctly points to this server"
fi

################################################################################
# STEP 5: Check Nginx Configuration
################################################################################

echo ""
print_info "Step 5: Checking Nginx configuration for domain..."

# Check if server block exists
if [ ! -f "/etc/nginx/sites-available/$DOMAIN" ] && [ ! -f "/etc/nginx/sites-enabled/$DOMAIN" ]; then
    print_error "No Nginx configuration found for $DOMAIN"
    echo ""
    echo "You need to create an Nginx server block first."
    echo "Create: /etc/nginx/sites-available/$DOMAIN"
    echo ""
    read -p "Would you like to create a basic configuration now? (y/n): " CREATE_CONFIG

    if [[ "$CREATE_CONFIG" =~ ^[Yy]$ ]]; then
        read -p "Enter web root path (e.g., /var/www/$DOMAIN/public): " WEB_ROOT
        if [ -z "$WEB_ROOT" ]; then
            WEB_ROOT="/var/www/$DOMAIN"
        fi

        # Create web root if doesn't exist
        mkdir -p "$WEB_ROOT"
        echo "<h1>Welcome to $DOMAIN</h1>" > "$WEB_ROOT/index.html"
        chown -R www-data:www-data "$WEB_ROOT"

        # Create basic Nginx config
        cat > /etc/nginx/sites-available/$DOMAIN <<EOF
server {
    listen 80;
    listen [::]:80;

    server_name $DOMAIN www.$DOMAIN;

    root $WEB_ROOT;
    index index.html index.htm index.php;

    location / {
        try_files \$uri \$uri/ =404;
    }

    location ~ /\.ht {
        deny all;
    }
}
EOF

        # Enable site
        ln -sf /etc/nginx/sites-available/$DOMAIN /etc/nginx/sites-enabled/

        # Test and reload
        nginx -t
        systemctl reload nginx

        print_success "Basic Nginx configuration created"
    else
        echo "Please create Nginx configuration and run this script again."
        exit 1
    fi
else
    print_success "Nginx configuration found for $DOMAIN"
fi

# Test Nginx configuration
nginx -t
check_result "Nginx configuration is valid" "Nginx configuration has errors"

################################################################################
# STEP 6: Choose Certificate Method
################################################################################

echo ""
print_info "Step 6: Choose certificate installation method..."
echo ""
echo "1) Automatic - Let Certbot modify Nginx config (Recommended)"
echo "2) Manual - Webroot authentication only"
echo ""
read -p "Enter choice (1-2): " METHOD

################################################################################
# STEP 7: Obtain Certificate
################################################################################

echo ""
print_info "Step 7: Obtaining SSL certificate..."
echo ""

# Ask for email
read -p "Enter email for urgent renewal and security notices: " EMAIL

if [ -z "$EMAIL" ]; then
    print_error "Email is required"
    exit 1
fi

# Get certificate based on method
case $METHOD in
    1)
        print_info "Using automatic method (Certbot will modify Nginx config)..."
        certbot --nginx $DOMAINS --non-interactive --agree-tos --email $EMAIL --redirect
        check_result "Certificate obtained and Nginx configured!" "Failed to obtain certificate"
        ;;
    2)
        print_info "Using webroot method..."
        read -p "Enter webroot path: " WEBROOT
        if [ -z "$WEBROOT" ]; then
            WEBROOT="/var/www/html"
        fi

        certbot certonly --webroot -w $WEBROOT $DOMAINS --non-interactive --agree-tos --email $EMAIL
        check_result "Certificate obtained!" "Failed to obtain certificate"

        print_info "You need to manually configure Nginx to use the certificate"
        echo ""
        echo "Add these lines to your Nginx server block:"
        echo ""
        echo "listen 443 ssl http2;"
        echo "listen [::]:443 ssl http2;"
        echo "ssl_certificate /etc/letsencrypt/live/$DOMAIN/fullchain.pem;"
        echo "ssl_certificate_key /etc/letsencrypt/live/$DOMAIN/privkey.pem;"
        echo ""
        ;;
    *)
        print_error "Invalid choice"
        exit 1
        ;;
esac

################################################################################
# STEP 8: Test Certificate
################################################################################

echo ""
print_info "Step 8: Testing certificate..."

# Test renewal
certbot renew --dry-run
check_result "Certificate renewal test passed" "Certificate renewal test failed"

################################################################################
# STEP 9: Setup Auto-Renewal
################################################################################

echo ""
print_info "Step 9: Setting up automatic renewal..."

# Certbot automatically sets up a systemd timer
if systemctl list-timers | grep -q certbot; then
    print_success "Certbot renewal timer is active"
else
    # Create cron job as fallback
    CRON_CMD="0 0,12 * * * /usr/bin/certbot renew --quiet --post-hook 'systemctl reload nginx'"
    (crontab -l 2>/dev/null | grep -v certbot; echo "$CRON_CMD") | crontab -
    print_success "Cron job created for automatic renewal"
fi

################################################################################
# STEP 10: Security Enhancements
################################################################################

echo ""
print_info "Step 10: Applying security enhancements..."

# Generate Diffie-Hellman parameters if not exists
if [ ! -f /etc/ssl/certs/dhparam.pem ]; then
    print_info "Generating Diffie-Hellman parameters (this may take a few minutes)..."
    openssl dhparam -out /etc/ssl/certs/dhparam.pem 2048
    check_result "DH parameters generated" "Failed to generate DH parameters"
fi

# Create SSL configuration snippet
cat > /etc/nginx/snippets/ssl-params.conf <<'EOF'
# SSL Configuration
ssl_protocols TLSv1.2 TLSv1.3;
ssl_prefer_server_ciphers on;
ssl_ciphers ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:DHE-RSA-AES128-GCM-SHA256:DHE-RSA-AES256-GCM-SHA384;
ssl_session_cache shared:SSL:10m;
ssl_session_timeout 10m;
ssl_session_tickets off;

# Diffie-Hellman parameter
ssl_dhparam /etc/ssl/certs/dhparam.pem;

# OCSP Stapling
ssl_stapling on;
ssl_stapling_verify on;
resolver 8.8.8.8 8.8.4.4 valid=300s;
resolver_timeout 5s;

# Security Headers
add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
add_header X-Frame-Options "SAMEORIGIN" always;
add_header X-Content-Type-Options "nosniff" always;
add_header X-XSS-Protection "1; mode=block" always;
EOF

print_success "SSL security parameters configured"

################################################################################
# FINAL STEPS
################################################################################

echo ""
echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}SSL Certificate Setup Complete!${NC}"
echo -e "${GREEN}================================${NC}"
echo ""
echo -e "${YELLOW}Certificate Information:${NC}"
echo ""
certbot certificates
echo ""
echo -e "${YELLOW}Next Steps:${NC}"
echo ""
echo "1. Test your website: https://$DOMAIN"
echo "2. Check SSL rating: https://www.ssllabs.com/ssltest/analyze.html?d=$DOMAIN"
echo "3. Verify auto-renewal: sudo certbot renew --dry-run"
echo ""
echo -e "${YELLOW}Certificate Locations:${NC}"
echo "  - Certificate: /etc/letsencrypt/live/$DOMAIN/fullchain.pem"
echo "  - Private Key: /etc/letsencrypt/live/$DOMAIN/privkey.pem"
echo "  - Chain: /etc/letsencrypt/live/$DOMAIN/chain.pem"
echo ""
echo -e "${YELLOW}Renewal Information:${NC}"
echo "  - Certificates auto-renew 30 days before expiration"
echo "  - Check renewal timer: sudo systemctl list-timers | grep certbot"
echo "  - Manual renewal: sudo certbot renew"
echo ""
echo -e "${YELLOW}Useful Commands:${NC}"
echo "  - List certificates: sudo certbot certificates"
echo "  - Renew all: sudo certbot renew"
echo "  - Revoke certificate: sudo certbot revoke --cert-path /etc/letsencrypt/live/$DOMAIN/cert.pem"
echo "  - Delete certificate: sudo certbot delete --cert-name $DOMAIN"
echo ""
echo -e "${YELLOW}To use SSL parameters in your Nginx config:${NC}"
echo "  include snippets/ssl-params.conf;"
echo ""
echo -e "${GREEN}Congratulations! Your site is now secured with HTTPS! 🔒${NC}"
echo ""

# Save certificate info
cat > /root/ssl-setup-$DOMAIN.txt <<EOF
SSL Certificate Setup - $(date)
================================
Domain: $DOMAIN
Email: $EMAIL
Method: $METHOD
Certificate Path: /etc/letsencrypt/live/$DOMAIN/
Server IP: $SERVER_IP

Certificate Details:
$(certbot certificates | grep -A 20 $DOMAIN)

Next Renewal: $(certbot certificates | grep "Expiry Date" | head -1)
================================
EOF

print_success "Setup information saved to /root/ssl-setup-$DOMAIN.txt"
