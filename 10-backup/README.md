# Backup Strategies and Scripts

This directory contains backup strategies, scripts, and documentation for protecting your VPS data.

## 📁 What Should Be Here

As you build your VPS setup, add backup scripts and documentation here:

- Database backup scripts
- File backup scripts
- Application backup procedures
- Backup verification scripts
- Restore procedures
- Off-site backup configurations

## 🔗 Available Backup Scripts

### Database Backups
Located in: `../04-database/backup-scripts/`

- **backup-all-databases.sh** - Comprehensive database backup script
  - Backs up MySQL/MariaDB and PostgreSQL
  - Automatic compression and rotation
  - Integrity verification
  - Email notifications (optional)

Usage:
```bash
# Run database backup manually
sudo /var/backups/databases/backup-all-databases.sh

# Or use the one from 04-database/
sudo bash ../04-database/backup-scripts/backup-all-databases.sh
```

### Automated Backups
Set up in cron for automatic execution:
```bash
# Edit crontab
sudo crontab -e

# Add this line for daily backups at 2 AM
0 2 * * * /usr/local/bin/mysql-backup.sh

# Or for comprehensive database backups
0 2 * * * /var/backups/databases/backup-all-databases.sh
```

## 📝 Backup Best Practices

### 1. Follow the 3-2-1 Rule
- **3** copies of your data
- **2** different storage media
- **1** copy off-site

### 2. What to Backup

#### Critical Data
- Databases (MySQL, PostgreSQL)
- Application code (if not in Git)
- Uploaded files (user content)
- Configuration files (.env, nginx configs)
- SSL certificates
- Custom scripts

#### Don't Backup
- Vendor directories (node_modules, vendor)
- Cache files
- Temporary files
- Log files (keep recent only)
- System files

### 3. Backup Frequency

| Data Type | Frequency | Retention |
|-----------|-----------|-----------|
| Database | Daily | 7 days locally, 30 days off-site |
| Files | Daily | 7 days |
| Configuration | On change | Forever (Git) |
| Full server | Weekly | 4 weeks |

## 🛠️ Sample Backup Scripts

### Application Files Backup

Create `backup-application.sh`:

```bash
#!/bin/bash
# Backup application files

APP_DIR="/var/www/myapp"
BACKUP_DIR="/var/backups/application"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

mkdir -p $BACKUP_DIR

# Backup application files
tar -czf $BACKUP_DIR/app_${TIMESTAMP}.tar.gz \
    --exclude=node_modules \
    --exclude=vendor \
    --exclude=storage/logs \
    --exclude=storage/framework/cache \
    $APP_DIR

# Keep only last 7 days
find $BACKUP_DIR -name "app_*.tar.gz" -mtime +7 -delete

echo "Backup completed: app_${TIMESTAMP}.tar.gz"
```

### Configuration Backup

Create `backup-configs.sh`:

```bash
#!/bin/bash
# Backup important configuration files

BACKUP_DIR="/var/backups/configs"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

mkdir -p $BACKUP_DIR

# Create backup archive
tar -czf $BACKUP_DIR/configs_${TIMESTAMP}.tar.gz \
    /etc/nginx/sites-available \
    /etc/nginx/sites-enabled \
    /etc/nginx/nginx.conf \
    /etc/nginx/conf.d \
    /etc/mysql \
    /etc/php \
    /etc/systemd/system/*.service

# Keep last 30 backups
ls -t $BACKUP_DIR/configs_*.tar.gz | tail -n +31 | xargs -r rm

echo "Configuration backup completed"
```

### Full Server Snapshot

For DigitalOcean, Vultr, Linode:
```bash
# Use provider's API or web interface
# Schedule weekly snapshots
# Keep 4 most recent snapshots
```

## 📤 Off-Site Backup Options

### 1. Cloud Storage

#### AWS S3
```bash
# Install AWS CLI
apt install awscli

# Configure
aws configure

# Sync backups to S3
aws s3 sync /var/backups/ s3://mybucket/backups/
```

#### Backblaze B2
```bash
# Install B2 CLI
pip install b2

# Authorize
b2 authorize-account <applicationKeyId> <applicationKey>

# Upload backup
b2 upload-file mybucket /var/backups/mysql/backup.sql.gz backup.sql.gz
```

#### Rsync to Remote Server
```bash
#!/bin/bash
# Sync backups to remote server

rsync -avz --delete \
    /var/backups/ \
    user@remote-server:/backups/myserver/
```

### 2. Backup Storage Services

- **Backblaze B2**: $5/TB/month
- **AWS S3**: Pay per use
- **Google Cloud Storage**: Various tiers
- **Wasabi**: $5.99/TB/month
- **DigitalOcean Spaces**: $5/month (250GB)

## 🔄 Restore Procedures

### Database Restore

#### MySQL
```bash
# Restore single database
gunzip < backup.sql.gz | mysql -u root -p database_name

# Restore all databases
gunzip < all_databases.sql.gz | mysql -u root -p
```

#### PostgreSQL
```bash
# Restore database
gunzip < backup.sql.gz | sudo -u postgres psql database_name

# Restore all databases
gunzip < all_databases.sql.gz | sudo -u postgres psql
```

### Application Restore
```bash
# Stop application
sudo systemctl stop myapp

# Restore files
cd /var/www
sudo tar -xzf /var/backups/application/app_TIMESTAMP.tar.gz

# Fix permissions
sudo chown -R www-data:www-data myapp

# Restart application
sudo systemctl start myapp
```

### Configuration Restore
```bash
# Extract configs
sudo tar -xzf /var/backups/configs/configs_TIMESTAMP.tar.gz -C /

# Test nginx config
sudo nginx -t

# Reload services
sudo systemctl reload nginx
sudo systemctl restart php8.1-fpm
```

## ✅ Backup Checklist

### Daily Tasks
- [ ] Verify database backups completed
- [ ] Check backup logs for errors
- [ ] Monitor backup storage space

### Weekly Tasks
- [ ] Test restore procedure
- [ ] Verify off-site backups
- [ ] Review backup retention policy
- [ ] Clean up old backups

### Monthly Tasks
- [ ] Full server snapshot
- [ ] Document any configuration changes
- [ ] Review and update backup scripts
- [ ] Test disaster recovery plan

## 🧪 Testing Backups

**CRITICAL**: Backups are useless if you can't restore them!

### Test Restore Process

1. **Create test environment**
   ```bash
   # Use Docker or separate VPS
   docker run -d --name test-restore ubuntu:22.04
   ```

2. **Restore backup to test environment**
   ```bash
   # Copy backup to test environment
   docker cp backup.sql.gz test-restore:/tmp/
   
   # Restore and verify
   docker exec -it test-restore bash
   ```

3. **Verify data integrity**
   - Check database records
   - Test application functionality
   - Verify file permissions
   - Check configurations

4. **Document the process**
   - Time taken to restore
   - Issues encountered
   - Steps for improvement

### Automated Backup Testing

Create `test-backup.sh`:
```bash
#!/bin/bash
# Test backup integrity

LATEST_BACKUP=$(ls -t /var/backups/mysql/*.sql.gz | head -1)

echo "Testing backup: $LATEST_BACKUP"

# Test if file can be decompressed
if gunzip -t $LATEST_BACKUP; then
    echo "✓ Backup file is valid"
else
    echo "✗ Backup file is corrupted!"
    exit 1
fi

# Test SQL syntax (for MySQL backups)
gunzip -c $LATEST_BACKUP | head -100 | grep -q "CREATE TABLE"
if [ $? -eq 0 ]; then
    echo "✓ SQL syntax appears valid"
else
    echo "✗ SQL syntax check failed"
    exit 1
fi

echo "Backup test completed successfully"
```

## 📊 Monitoring Backups

### Check Backup Status
```bash
#!/bin/bash
# Check if backups are current

BACKUP_DIR="/var/backups/mysql"
HOURS=25  # Alert if backup older than 25 hours

LATEST=$(find $BACKUP_DIR -name "*.sql.gz" -type f -mtime -1 | wc -l)

if [ $LATEST -eq 0 ]; then
    echo "WARNING: No backups in last 24 hours!"
    # Send alert
else
    echo "✓ Backups are current"
fi
```

### Backup Size Monitoring
```bash
# Monitor backup directory size
du -sh /var/backups/*

# Alert if backup size unusual
# (too small might indicate failure)
# (too large might indicate issue)
```

## 🚨 Disaster Recovery Plan

### Step-by-Step Recovery

1. **Provision new VPS**
   - Same OS version
   - Same resources (RAM, CPU, disk)

2. **Run initial setup**
   ```bash
   bash initial-setup.sh
   ```

3. **Restore configurations**
   ```bash
   # Download from off-site backup
   # Restore nginx, php, mysql configs
   ```

4. **Restore databases**
   ```bash
   # Latest backup from off-site
   gunzip < backup.sql.gz | mysql -u root -p
   ```

5. **Restore application files**
   ```bash
   # From Git repository or backup
   git clone repo
   # Or restore from backup
   ```

6. **Verify and test**
   - Check all services running
   - Test application functionality
   - Verify data integrity

7. **Update DNS** (if IP changed)
   ```bash
   # Point domain to new server
   # Update A records
   ```

8. **Monitor closely**
   - Watch logs
   - Check performance
   - Verify backups working

## 📚 Additional Resources

- [DigitalOcean Backup Guide](https://www.digitalocean.com/community/tutorials/how-to-choose-an-effective-backup-strategy-for-your-vps)
- [Database Backup Best Practices](https://dev.mysql.com/doc/refman/8.0/en/backup-types.html)
- [Disaster Recovery Planning](https://www.redhat.com/en/topics/data-storage/what-is-disaster-recovery)

## 🔗 Related Directories

- `../04-database/` - Database setup and backup scripts
- `../09-monitoring/` - Monitoring and alerts
- `../02-vps-setup/` - Initial VPS configuration

## 📝 Next Steps

1. Set up automated database backups
2. Configure off-site storage
3. Test restore procedure
4. Document your backup strategy
5. Schedule regular backup tests

Remember: **The best backup is the one you've tested restoring!**