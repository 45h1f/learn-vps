#!/bin/bash

################################################################################
# Comprehensive Database Backup Script
# Description: Backs up MySQL/PostgreSQL databases with compression and rotation
# Usage: ./backup-all-databases.sh
# Cron: 0 2 * * * /path/to/backup-all-databases.sh
################################################################################

set -e

# ============================================
# CONFIGURATION
# ============================================

# Backup directories
BACKUP_ROOT="/var/backups/databases"
MYSQL_BACKUP_DIR="$BACKUP_ROOT/mysql"
POSTGRES_BACKUP_DIR="$BACKUP_ROOT/postgresql"

# Retention (days)
RETENTION_DAYS=7

# Timestamp format
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
DATE_STAMP=$(date +%Y-%m-%d)

# Log file
LOG_FILE="/var/log/database-backup.log"

# Notification settings (optional)
ENABLE_EMAIL_NOTIFICATION=false
EMAIL_TO="admin@example.com"
EMAIL_SUBJECT="Database Backup Report - $DATE_STAMP"

# Compression
COMPRESSION_LEVEL=6  # 1-9, where 9 is maximum compression

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ============================================
# FUNCTIONS
# ============================================

# Logging function
log() {
    local level=$1
    shift
    local message="$@"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    case $level in
        INFO)
            echo -e "${GREEN}[INFO]${NC} $message"
            echo "[$timestamp] [INFO] $message" >> "$LOG_FILE"
            ;;
        ERROR)
            echo -e "${RED}[ERROR]${NC} $message"
            echo "[$timestamp] [ERROR] $message" >> "$LOG_FILE"
            ;;
        WARN)
            echo -e "${YELLOW}[WARN]${NC} $message"
            echo "[$timestamp] [WARN] $message" >> "$LOG_FILE"
            ;;
        *)
            echo "$message"
            echo "[$timestamp] $message" >> "$LOG_FILE"
            ;;
    esac
}

# Create backup directories
create_directories() {
    mkdir -p "$MYSQL_BACKUP_DIR"
    mkdir -p "$POSTGRES_BACKUP_DIR"
    mkdir -p "$(dirname "$LOG_FILE")"

    # Set secure permissions
    chmod 700 "$BACKUP_ROOT"
    chmod 700 "$MYSQL_BACKUP_DIR"
    chmod 700 "$POSTGRES_BACKUP_DIR"
}

# Check if MySQL is installed and running
check_mysql() {
    if command -v mysql &> /dev/null; then
        if systemctl is-active --quiet mysql || systemctl is-active --quiet mariadb; then
            return 0
        else
            log WARN "MySQL/MariaDB is installed but not running"
            return 1
        fi
    else
        return 1
    fi
}

# Check if PostgreSQL is installed and running
check_postgres() {
    if command -v psql &> /dev/null; then
        if systemctl is-active --quiet postgresql; then
            return 0
        else
            log WARN "PostgreSQL is installed but not running"
            return 1
        fi
    else
        return 1
    fi
}

# Backup MySQL databases
backup_mysql() {
    log INFO "Starting MySQL backup..."

    local backup_count=0
    local failed_count=0

    # Get list of databases
    DATABASES=$(mysql -N -e "SHOW DATABASES;" 2>/dev/null | grep -Ev "(information_schema|performance_schema|mysql|sys)")

    if [ -z "$DATABASES" ]; then
        log WARN "No MySQL databases found to backup"
        return
    fi

    # Backup each database individually
    for DB in $DATABASES; do
        local backup_file="$MYSQL_BACKUP_DIR/${DB}_${TIMESTAMP}.sql"

        log INFO "Backing up MySQL database: $DB"

        if mysqldump \
            --single-transaction \
            --quick \
            --lock-tables=false \
            --routines \
            --triggers \
            --events \
            "$DB" > "$backup_file" 2>/dev/null; then

            # Compress the backup
            gzip -$COMPRESSION_LEVEL "$backup_file"

            # Set secure permissions
            chmod 600 "${backup_file}.gz"

            # Get file size
            local file_size=$(du -h "${backup_file}.gz" | cut -f1)

            log INFO "✓ MySQL backup completed: $DB ($file_size)"
            ((backup_count++))
        else
            log ERROR "✗ MySQL backup failed: $DB"
            ((failed_count++))
            rm -f "$backup_file"
        fi
    done

    # Create a full backup of all databases
    log INFO "Creating MySQL full backup (all databases)..."
    local full_backup="$MYSQL_BACKUP_DIR/all_databases_${TIMESTAMP}.sql"

    if mysqldump \
        --all-databases \
        --single-transaction \
        --quick \
        --lock-tables=false \
        --routines \
        --triggers \
        --events > "$full_backup" 2>/dev/null; then

        gzip -$COMPRESSION_LEVEL "$full_backup"
        chmod 600 "${full_backup}.gz"

        local full_size=$(du -h "${full_backup}.gz" | cut -f1)
        log INFO "✓ MySQL full backup completed ($full_size)"
    else
        log ERROR "✗ MySQL full backup failed"
        rm -f "$full_backup"
    fi

    log INFO "MySQL backup summary: $backup_count successful, $failed_count failed"
}

# Backup PostgreSQL databases
backup_postgres() {
    log INFO "Starting PostgreSQL backup..."

    local backup_count=0
    local failed_count=0

    # Switch to postgres user and get database list
    DATABASES=$(sudo -u postgres psql -t -c "SELECT datname FROM pg_database WHERE datistemplate = false AND datname != 'postgres';" 2>/dev/null | grep -v '^$' | xargs)

    if [ -z "$DATABASES" ]; then
        log WARN "No PostgreSQL databases found to backup"
        return
    fi

    # Backup each database individually
    for DB in $DATABASES; do
        local backup_file="$POSTGRES_BACKUP_DIR/${DB}_${TIMESTAMP}.sql"

        log INFO "Backing up PostgreSQL database: $DB"

        if sudo -u postgres pg_dump -Fp "$DB" > "$backup_file" 2>/dev/null; then
            # Compress the backup
            gzip -$COMPRESSION_LEVEL "$backup_file"

            # Set secure permissions
            chmod 600 "${backup_file}.gz"

            # Get file size
            local file_size=$(du -h "${backup_file}.gz" | cut -f1)

            log INFO "✓ PostgreSQL backup completed: $DB ($file_size)"
            ((backup_count++))
        else
            log ERROR "✗ PostgreSQL backup failed: $DB"
            ((failed_count++))
            rm -f "$backup_file"
        fi
    done

    # Create a full cluster backup
    log INFO "Creating PostgreSQL full backup (all databases)..."
    local full_backup="$POSTGRES_BACKUP_DIR/all_databases_${TIMESTAMP}.sql"

    if sudo -u postgres pg_dumpall > "$full_backup" 2>/dev/null; then
        gzip -$COMPRESSION_LEVEL "$full_backup"
        chmod 600 "${full_backup}.gz"

        local full_size=$(du -h "${full_backup}.gz" | cut -f1)
        log INFO "✓ PostgreSQL full backup completed ($full_size)"
    else
        log ERROR "✗ PostgreSQL full backup failed"
        rm -f "$full_backup"
    fi

    log INFO "PostgreSQL backup summary: $backup_count successful, $failed_count failed"
}

# Remove old backups
cleanup_old_backups() {
    log INFO "Cleaning up backups older than $RETENTION_DAYS days..."

    local removed_count=0

    # Remove old MySQL backups
    if [ -d "$MYSQL_BACKUP_DIR" ]; then
        removed_count=$(find "$MYSQL_BACKUP_DIR" -name "*.sql.gz" -type f -mtime +$RETENTION_DAYS -delete -print | wc -l)
        if [ $removed_count -gt 0 ]; then
            log INFO "Removed $removed_count old MySQL backup(s)"
        fi
    fi

    # Remove old PostgreSQL backups
    if [ -d "$POSTGRES_BACKUP_DIR" ]; then
        removed_count=$(find "$POSTGRES_BACKUP_DIR" -name "*.sql.gz" -type f -mtime +$RETENTION_DAYS -delete -print | wc -l)
        if [ $removed_count -gt 0 ]; then
            log INFO "Removed $removed_count old PostgreSQL backup(s)"
        fi
    fi

    log INFO "Cleanup completed"
}

# Calculate backup statistics
calculate_stats() {
    log INFO "Calculating backup statistics..."

    if [ -d "$MYSQL_BACKUP_DIR" ]; then
        local mysql_count=$(find "$MYSQL_BACKUP_DIR" -name "*.sql.gz" -type f | wc -l)
        local mysql_size=$(du -sh "$MYSQL_BACKUP_DIR" 2>/dev/null | cut -f1)
        log INFO "MySQL backups: $mysql_count files, $mysql_size total"
    fi

    if [ -d "$POSTGRES_BACKUP_DIR" ]; then
        local pg_count=$(find "$POSTGRES_BACKUP_DIR" -name "*.sql.gz" -type f | wc -l)
        local pg_size=$(du -sh "$POSTGRES_BACKUP_DIR" 2>/dev/null | cut -f1)
        log INFO "PostgreSQL backups: $pg_count files, $pg_size total"
    fi

    local total_size=$(du -sh "$BACKUP_ROOT" 2>/dev/null | cut -f1)
    log INFO "Total backup size: $total_size"
}

# Send email notification
send_notification() {
    if [ "$ENABLE_EMAIL_NOTIFICATION" = true ]; then
        if command -v mail &> /dev/null; then
            tail -n 50 "$LOG_FILE" | mail -s "$EMAIL_SUBJECT" "$EMAIL_TO"
            log INFO "Email notification sent to $EMAIL_TO"
        else
            log WARN "mail command not found, skipping email notification"
        fi
    fi
}

# Verify backup integrity
verify_backups() {
    log INFO "Verifying backup integrity..."

    local corrupt_count=0

    # Check MySQL backups
    for backup in $(find "$MYSQL_BACKUP_DIR" -name "*.sql.gz" -type f -mtime -1 2>/dev/null); do
        if ! gzip -t "$backup" 2>/dev/null; then
            log ERROR "Corrupt backup detected: $backup"
            ((corrupt_count++))
        fi
    done

    # Check PostgreSQL backups
    for backup in $(find "$POSTGRES_BACKUP_DIR" -name "*.sql.gz" -type f -mtime -1 2>/dev/null); do
        if ! gzip -t "$backup" 2>/dev/null; then
            log ERROR "Corrupt backup detected: $backup"
            ((corrupt_count++))
        fi
    done

    if [ $corrupt_count -eq 0 ]; then
        log INFO "All recent backups verified successfully"
    else
        log ERROR "$corrupt_count corrupt backup(s) detected!"
    fi
}

# Main execution
main() {
    local start_time=$(date +%s)

    log INFO "================================"
    log INFO "Database Backup Started"
    log INFO "================================"

    # Create necessary directories
    create_directories

    # Backup MySQL databases
    if check_mysql; then
        backup_mysql
    else
        log INFO "MySQL/MariaDB not available, skipping..."
    fi

    # Backup PostgreSQL databases
    if check_postgres; then
        backup_postgres
    else
        log INFO "PostgreSQL not available, skipping..."
    fi

    # Verify backups
    verify_backups

    # Cleanup old backups
    cleanup_old_backups

    # Calculate statistics
    calculate_stats

    # Calculate duration
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))

    log INFO "================================"
    log INFO "Backup completed in ${duration} seconds"
    log INFO "================================"

    # Send notification
    send_notification
}

# ============================================
# SCRIPT EXECUTION
# ============================================

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo "This script should be run as root for full access to databases"
    echo "Run with: sudo $0"
    exit 1
fi

# Run main function
main

# Exit with success
exit 0
