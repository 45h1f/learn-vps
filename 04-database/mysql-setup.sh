#!/bin/bash

################################################################################
# MySQL/MariaDB Setup and Configuration Script
# Description: Automates MySQL installation, security hardening, and setup
# Usage: sudo bash mysql-setup.sh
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
echo -e "${BLUE}MySQL/MariaDB Setup Script${NC}"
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
# STEP 1: Choose Database System
################################################################################

echo ""
print_info "Step 1: Choose database system..."
echo ""
echo "1) MySQL (Official Oracle version)"
echo "2) MariaDB (Community fork, recommended)"
echo ""
read -p "Enter choice (1-2): " DB_CHOICE

case $DB_CHOICE in
    1)
        DB_TYPE="mysql"
        DB_NAME="MySQL"
        SERVICE_NAME="mysql"
        ;;
    2)
        DB_TYPE="mariadb"
        DB_NAME="MariaDB"
        SERVICE_NAME="mariadb"
        ;;
    *)
        print_error "Invalid choice"
        exit 1
        ;;
esac

print_info "Selected: $DB_NAME"

################################################################################
# STEP 2: Update System
################################################################################

echo ""
print_info "Step 2: Updating system packages..."
apt update
check_result "System updated" "Failed to update system"

################################################################################
# STEP 3: Install Database Server
################################################################################

echo ""
print_info "Step 3: Installing $DB_NAME..."

if [ "$DB_TYPE" = "mysql" ]; then
    apt install -y mysql-server mysql-client
else
    apt install -y mariadb-server mariadb-client
fi

check_result "$DB_NAME installed successfully" "Failed to install $DB_NAME"

# Start and enable service
systemctl start $SERVICE_NAME
systemctl enable $SERVICE_NAME
check_result "$DB_NAME service started and enabled" "Failed to start $DB_NAME"

################################################################################
# STEP 4: Secure Installation
################################################################################

echo ""
print_info "Step 4: Securing $DB_NAME installation..."
echo ""

# Generate random root password
ROOT_PASSWORD=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-25)

# Secure installation steps
mysql --user=root <<EOF
-- Set root password
ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY '${ROOT_PASSWORD}';

-- Remove anonymous users
DELETE FROM mysql.user WHERE User='';

-- Disallow root login remotely
DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');

-- Remove test database
DROP DATABASE IF EXISTS test;
DELETE FROM mysql.db WHERE Db='test' OR Db='test\\_%';

-- Reload privilege tables
FLUSH PRIVILEGES;
EOF

check_result "MySQL secured successfully" "Failed to secure MySQL"

# Save root password
echo "$ROOT_PASSWORD" > /root/.mysql_root_password
chmod 600 /root/.mysql_root_password
print_success "Root password saved to /root/.mysql_root_password"

echo ""
echo -e "${GREEN}MySQL Root Password: ${YELLOW}$ROOT_PASSWORD${NC}"
echo -e "${RED}IMPORTANT: Save this password in a secure location!${NC}"
echo ""
read -p "Press Enter to continue after saving the password..."

################################################################################
# STEP 5: Create .my.cnf for Easy Access
################################################################################

echo ""
print_info "Step 5: Creating MySQL configuration for root user..."

cat > /root/.my.cnf <<EOF
[client]
user=root
password=$ROOT_PASSWORD
EOF

chmod 600 /root/.my.cnf
print_success "Configuration saved. You can now run 'mysql' without password prompt"

################################################################################
# STEP 6: Optimize MySQL Configuration
################################################################################

echo ""
print_info "Step 6: Optimizing MySQL configuration..."

# Detect available RAM
TOTAL_RAM=$(free -m | awk '/^Mem:/{print $2}')
print_info "Detected RAM: ${TOTAL_RAM}MB"

# Calculate buffer sizes based on RAM
if [ $TOTAL_RAM -lt 1024 ]; then
    # Less than 1GB RAM
    INNODB_BUFFER_POOL="128M"
    MAX_CONNECTIONS="50"
elif [ $TOTAL_RAM -lt 2048 ]; then
    # 1-2GB RAM
    INNODB_BUFFER_POOL="256M"
    MAX_CONNECTIONS="100"
elif [ $TOTAL_RAM -lt 4096 ]; then
    # 2-4GB RAM
    INNODB_BUFFER_POOL="512M"
    MAX_CONNECTIONS="150"
else
    # 4GB+ RAM
    INNODB_BUFFER_POOL="1G"
    MAX_CONNECTIONS="200"
fi

# Backup original configuration
if [ -f /etc/mysql/mysql.conf.d/mysqld.cnf ]; then
    cp /etc/mysql/mysql.conf.d/mysqld.cnf /etc/mysql/mysql.conf.d/mysqld.cnf.backup.$(date +%F)
    MYSQL_CNF="/etc/mysql/mysql.conf.d/mysqld.cnf"
elif [ -f /etc/mysql/mariadb.conf.d/50-server.cnf ]; then
    cp /etc/mysql/mariadb.conf.d/50-server.cnf /etc/mysql/mariadb.conf.d/50-server.cnf.backup.$(date +%F)
    MYSQL_CNF="/etc/mysql/mariadb.conf.d/50-server.cnf"
else
    MYSQL_CNF="/etc/mysql/my.cnf"
fi

# Create custom configuration
cat > /etc/mysql/conf.d/custom.cnf <<EOF
[mysqld]
# Connection Settings
max_connections = $MAX_CONNECTIONS
connect_timeout = 10
wait_timeout = 600
max_allowed_packet = 64M

# InnoDB Settings
innodb_buffer_pool_size = $INNODB_BUFFER_POOL
innodb_log_file_size = 128M
innodb_flush_log_at_trx_commit = 2
innodb_flush_method = O_DIRECT

# Query Cache (disabled in MySQL 8.0+)
query_cache_type = 0
query_cache_size = 0

# Logging
slow_query_log = 1
slow_query_log_file = /var/log/mysql/mysql-slow.log
long_query_time = 2
log_error = /var/log/mysql/error.log

# Character Set
character_set_server = utf8mb4
collation_server = utf8mb4_unicode_ci

# Binary Logging (for replication and point-in-time recovery)
log_bin = /var/log/mysql/mysql-bin.log
expire_logs_days = 7
max_binlog_size = 100M

# Performance Schema
performance_schema = ON

# Security
local_infile = 0
EOF

print_success "Custom MySQL configuration created"

# Restart MySQL to apply changes
systemctl restart $SERVICE_NAME
check_result "MySQL restarted with new configuration" "Failed to restart MySQL"

################################################################################
# STEP 7: Create Application Databases and Users
################################################################################

echo ""
print_info "Step 7: Create application databases and users..."
echo ""
read -p "Do you want to create a database and user now? (y/n): " CREATE_DB

if [[ "$CREATE_DB" =~ ^[Yy]$ ]]; then
    echo ""
    read -p "Enter database name: " DB_NAME_APP
    read -p "Enter username: " DB_USER

    # Generate password
    DB_PASSWORD=$(openssl rand -base64 20 | tr -d "=+/" | cut -c1-16)

    echo ""
    print_info "Creating database and user..."

    mysql --user=root <<EOF
-- Create database
CREATE DATABASE IF NOT EXISTS \`${DB_NAME_APP}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Create user
CREATE USER IF NOT EXISTS '${DB_USER}'@'localhost' IDENTIFIED BY '${DB_PASSWORD}';

-- Grant privileges
GRANT ALL PRIVILEGES ON \`${DB_NAME_APP}\`.* TO '${DB_USER}'@'localhost';

-- Apply changes
FLUSH PRIVILEGES;
EOF

    check_result "Database and user created" "Failed to create database/user"

    # Save credentials
    cat > /root/mysql_${DB_NAME_APP}_credentials.txt <<EOF
Database Credentials - $(date)
================================
Database: ${DB_NAME_APP}
Username: ${DB_USER}
Password: ${DB_PASSWORD}
Host: localhost

Connection String Examples:
---------------------------
MySQL CLI:
  mysql -u ${DB_USER} -p${DB_PASSWORD} ${DB_NAME_APP}

Laravel .env:
  DB_CONNECTION=mysql
  DB_HOST=127.0.0.1
  DB_PORT=3306
  DB_DATABASE=${DB_NAME_APP}
  DB_USERNAME=${DB_USER}
  DB_PASSWORD=${DB_PASSWORD}

Go:
  "${DB_USER}:${DB_PASSWORD}@tcp(127.0.0.1:3306)/${DB_NAME_APP}?charset=utf8mb4&parseTime=True&loc=Local"

PHP:
  mysqli_connect("localhost", "${DB_USER}", "${DB_PASSWORD}", "${DB_NAME_APP}");
================================
EOF

    chmod 600 /root/mysql_${DB_NAME_APP}_credentials.txt

    echo ""
    echo -e "${GREEN}Database: ${YELLOW}${DB_NAME_APP}${NC}"
    echo -e "${GREEN}Username: ${YELLOW}${DB_USER}${NC}"
    echo -e "${GREEN}Password: ${YELLOW}${DB_PASSWORD}${NC}"
    echo ""
    print_success "Credentials saved to /root/mysql_${DB_NAME_APP}_credentials.txt"
fi

################################################################################
# STEP 8: Setup Backup Directory
################################################################################

echo ""
print_info "Step 8: Setting up backup directory..."

mkdir -p /var/backups/mysql
chmod 700 /var/backups/mysql
print_success "Backup directory created: /var/backups/mysql"

################################################################################
# STEP 9: Create Backup Script
################################################################################

echo ""
print_info "Step 9: Creating backup script..."

cat > /usr/local/bin/mysql-backup.sh <<'BACKUP_SCRIPT'
#!/bin/bash

################################################################################
# MySQL Backup Script
# Description: Backs up all MySQL databases
# Usage: /usr/local/bin/mysql-backup.sh
################################################################################

# Configuration
BACKUP_DIR="/var/backups/mysql"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=7
LOG_FILE="/var/log/mysql-backup.log"

# Create backup directory if not exists
mkdir -p "$BACKUP_DIR"

# Function to log messages
log_message() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

log_message "Starting MySQL backup..."

# Get list of all databases
DATABASES=$(mysql -e "SHOW DATABASES;" | grep -Ev "(Database|information_schema|performance_schema|mysql|sys)")

# Backup each database
for DB in $DATABASES; do
    BACKUP_FILE="$BACKUP_DIR/${DB}_${TIMESTAMP}.sql"

    log_message "Backing up database: $DB"

    if mysqldump --single-transaction --quick --lock-tables=false "$DB" > "$BACKUP_FILE"; then
        # Compress backup
        gzip "$BACKUP_FILE"
        log_message "✓ Backup completed: ${BACKUP_FILE}.gz"

        # Set permissions
        chmod 600 "${BACKUP_FILE}.gz"
    else
        log_message "✗ Backup failed for database: $DB"
    fi
done

# Backup all databases in one file (optional)
log_message "Creating full backup of all databases..."
mysqldump --all-databases --single-transaction --quick --lock-tables=false > "$BACKUP_DIR/all_databases_${TIMESTAMP}.sql"
gzip "$BACKUP_DIR/all_databases_${TIMESTAMP}.sql"
chmod 600 "$BACKUP_DIR/all_databases_${TIMESTAMP}.sql.gz"
log_message "✓ Full backup completed"

# Remove old backups
log_message "Removing backups older than $RETENTION_DAYS days..."
find "$BACKUP_DIR" -name "*.sql.gz" -type f -mtime +$RETENTION_DAYS -delete
log_message "✓ Old backups removed"

# Calculate backup directory size
BACKUP_SIZE=$(du -sh "$BACKUP_DIR" | cut -f1)
log_message "Backup directory size: $BACKUP_SIZE"

log_message "Backup process completed successfully!"
BACKUP_SCRIPT

chmod +x /usr/local/bin/mysql-backup.sh
print_success "Backup script created: /usr/local/bin/mysql-backup.sh"

# Test backup script
echo ""
read -p "Do you want to run a test backup now? (y/n): " RUN_BACKUP
if [[ "$RUN_BACKUP" =~ ^[Yy]$ ]]; then
    /usr/local/bin/mysql-backup.sh
    check_result "Test backup completed" "Backup failed"
fi

################################################################################
# STEP 10: Schedule Automatic Backups
################################################################################

echo ""
print_info "Step 10: Scheduling automatic backups..."
echo ""
read -p "Do you want to schedule daily backups at 2 AM? (y/n): " SCHEDULE_BACKUP

if [[ "$SCHEDULE_BACKUP" =~ ^[Yy]$ ]]; then
    # Add to crontab
    CRON_CMD="0 2 * * * /usr/local/bin/mysql-backup.sh"
    (crontab -l 2>/dev/null | grep -v mysql-backup.sh; echo "$CRON_CMD") | crontab -
    print_success "Backup scheduled for daily at 2 AM"
fi

################################################################################
# STEP 11: Install MySQL Tuner (Performance Analysis)
################################################################################

echo ""
print_info "Step 11: Installing MySQL Tuner..."

wget -O /usr/local/bin/mysqltuner.pl https://raw.githubusercontent.com/major/MySQLTuner-perl/master/mysqltuner.pl
chmod +x /usr/local/bin/mysqltuner.pl
print_success "MySQL Tuner installed: /usr/local/bin/mysqltuner.pl"

echo ""
print_info "Run 'mysqltuner.pl' after your database has been running for 24+ hours for recommendations"

################################################################################
# FINAL STEPS
################################################################################

echo ""
echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}MySQL/MariaDB Setup Complete!${NC}"
echo -e "${GREEN}================================${NC}"
echo ""

echo -e "${YELLOW}Important Information:${NC}"
echo ""
echo "MySQL Status:"
systemctl status $SERVICE_NAME --no-pager -l | head -10
echo ""

echo -e "${YELLOW}Configuration Files:${NC}"
echo "  - Root credentials: /root/.my.cnf"
echo "  - Root password: /root/.mysql_root_password"
echo "  - Custom config: /etc/mysql/conf.d/custom.cnf"
if [ -n "$DB_NAME_APP" ]; then
    echo "  - App credentials: /root/mysql_${DB_NAME_APP}_credentials.txt"
fi
echo ""

echo -e "${YELLOW}Useful Commands:${NC}"
echo "  - Connect to MySQL: mysql"
echo "  - Show databases: mysql -e 'SHOW DATABASES;'"
echo "  - Check status: systemctl status $SERVICE_NAME"
echo "  - View logs: tail -f /var/log/mysql/error.log"
echo "  - Performance analysis: mysqltuner.pl"
echo "  - Manual backup: /usr/local/bin/mysql-backup.sh"
echo ""

echo -e "${YELLOW}Database Management:${NC}"
echo "  - Create database:"
echo "    mysql -e \"CREATE DATABASE dbname;\""
echo ""
echo "  - Create user with privileges:"
echo "    mysql -e \"CREATE USER 'username'@'localhost' IDENTIFIED BY 'password';\""
echo "    mysql -e \"GRANT ALL PRIVILEGES ON dbname.* TO 'username'@'localhost';\""
echo "    mysql -e \"FLUSH PRIVILEGES;\""
echo ""
echo "  - Import SQL file:"
echo "    mysql dbname < backup.sql"
echo ""
echo "  - Export database:"
echo "    mysqldump dbname > backup.sql"
echo ""

echo -e "${YELLOW}Backup Information:${NC}"
echo "  - Backup directory: /var/backups/mysql"
echo "  - Backup script: /usr/local/bin/mysql-backup.sh"
echo "  - Backup log: /var/log/mysql-backup.log"
if [[ "$SCHEDULE_BACKUP" =~ ^[Yy]$ ]]; then
    echo "  - Scheduled: Daily at 2 AM"
fi
echo "  - Retention: 7 days"
echo ""

echo -e "${YELLOW}Security Recommendations:${NC}"
echo "  ✓ Root password is set and saved securely"
echo "  ✓ Anonymous users removed"
echo "  ✓ Remote root login disabled"
echo "  ✓ Test database removed"
echo "  ✓ Binary logging enabled (for recovery)"
echo ""
echo "  Additional security:"
echo "  - Never commit passwords to version control"
echo "  - Use strong, unique passwords for each database user"
echo "  - Regular backups are essential"
echo "  - Monitor slow query log: /var/log/mysql/mysql-slow.log"
echo ""

echo -e "${YELLOW}Performance Tuning:${NC}"
echo "  - InnoDB Buffer Pool: $INNODB_BUFFER_POOL"
echo "  - Max Connections: $MAX_CONNECTIONS"
echo "  - Run 'mysqltuner.pl' after 24 hours for recommendations"
echo ""

echo -e "${YELLOW}Next Steps:${NC}"
echo "  1. Save all credentials in a secure password manager"
echo "  2. Test database connection from your application"
echo "  3. Configure your application with database credentials"
echo "  4. Monitor logs for any issues"
echo "  5. Test backup restoration procedure"
echo ""

# Save setup summary
cat > /root/mysql-setup-summary.txt <<EOF
MySQL/MariaDB Setup Summary - $(date)
================================

Database Type: $DB_NAME
Service Name: $SERVICE_NAME
Root Password File: /root/.mysql_root_password
Configuration: /root/.my.cnf

Optimizations Applied:
- InnoDB Buffer Pool: $INNODB_BUFFER_POOL
- Max Connections: $MAX_CONNECTIONS
- Slow Query Log: Enabled
- Binary Logging: Enabled

Backup:
- Directory: /var/backups/mysql
- Script: /usr/local/bin/mysql-backup.sh
- Schedule: Daily at 2 AM
- Retention: 7 days

Tools Installed:
- mysqltuner.pl

Configuration Files:
$(ls -lh /etc/mysql/conf.d/custom.cnf 2>/dev/null)

Service Status:
$(systemctl status $SERVICE_NAME --no-pager -l | head -5)

================================
EOF

print_success "Setup summary saved to /root/mysql-setup-summary.txt"

echo ""
echo -e "${GREEN}MySQL is ready for use! 🚀${NC}"
echo ""
