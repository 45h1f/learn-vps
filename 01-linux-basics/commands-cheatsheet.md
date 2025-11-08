# Linux Commands Cheatsheet

Essential Linux commands for VPS management and server administration.

## 📁 File and Directory Operations

### Navigation
```bash
pwd                     # Print working directory
ls                      # List files
ls -la                  # List all files with details (including hidden)
ls -lh                  # List with human-readable sizes
cd /path/to/directory   # Change directory
cd ~                    # Go to home directory
cd ..                   # Go up one directory
cd -                    # Go to previous directory
```

### File Operations
```bash
touch filename.txt      # Create empty file
cat filename.txt        # Display file content
less filename.txt       # View file with pagination
head -n 20 file.txt     # Show first 20 lines
tail -n 20 file.txt     # Show last 20 lines
tail -f /var/log/app.log # Follow log file in real-time

cp source.txt dest.txt  # Copy file
cp -r dir1/ dir2/       # Copy directory recursively
mv old.txt new.txt      # Move/rename file
rm file.txt             # Remove file
rm -rf directory/       # Remove directory recursively (CAREFUL!)

mkdir newdir            # Create directory
mkdir -p path/to/dir    # Create nested directories
rmdir emptydir          # Remove empty directory

find . -name "*.log"    # Find files by name
find . -type f -mtime -7 # Find files modified in last 7 days
find . -size +100M      # Find files larger than 100MB
```

### File Content & Search
```bash
grep "pattern" file.txt              # Search for pattern in file
grep -r "pattern" /path/             # Recursive search
grep -i "pattern" file.txt           # Case-insensitive search
grep -n "pattern" file.txt           # Show line numbers
grep -v "pattern" file.txt           # Invert match (exclude pattern)

cat file.txt | grep "error"          # Pipe and filter
awk '{print $1}' file.txt            # Print first column
sed 's/old/new/g' file.txt           # Replace text
wc -l file.txt                       # Count lines
sort file.txt                        # Sort lines
uniq file.txt                        # Remove duplicates
```

### Text Editors
```bash
nano file.txt           # Easy terminal editor
vim file.txt            # Powerful editor (i=insert, :wq=save&quit, :q!=quit)
```

---

## 👤 User Management

```bash
# User Operations
whoami                  # Current username
id                      # User ID and groups
users                   # List logged-in users
w                       # Who is logged in and what they're doing

# User Administration (requires sudo)
sudo adduser username   # Add new user (interactive)
sudo useradd -m -s /bin/bash username # Add user (manual)
sudo passwd username    # Set/change password
sudo usermod -aG sudo username # Add user to sudo group
sudo userdel username   # Delete user
sudo userdel -r username # Delete user and home directory

# Switch Users
su - username           # Switch to user
sudo -u username command # Run command as user
sudo -i                 # Switch to root shell
```

---

## 🔒 File Permissions

### Understanding Permissions
```
-rwxrwxrwx
 |||||||└─ Others - execute
 ||||||└── Others - write
 |||||└─── Others - read
 ||||└──── Group - execute
 |||└───── Group - write
 ||└────── Group - read
 |└─────── Owner - execute
 └──────── Owner - write
          Owner - read
```

### Permission Commands
```bash
# Numeric (octal) format: r=4, w=2, x=1
chmod 755 file.sh       # rwxr-xr-x (owner: all, group/others: read+execute)
chmod 644 file.txt      # rw-r--r-- (owner: rw, group/others: read)
chmod 600 secret.key    # rw------- (owner only)
chmod +x script.sh      # Add execute permission
chmod -R 755 directory/ # Recursive permission change

# Change ownership
chown user:group file.txt     # Change owner and group
chown -R user:group directory/ # Recursive ownership change
chown user file.txt           # Change owner only
chgrp group file.txt          # Change group only
```

### Common Permission Sets
```bash
# Web files
chmod 644 file.html     # Regular files
chmod 755 directory/    # Directories
chmod 600 .env          # Sensitive config

# Scripts
chmod 755 script.sh     # Executable scripts
chmod 700 private.sh    # Owner-only scripts
```

---

## 💻 Process Management

```bash
# Viewing Processes
ps                      # Show your processes
ps aux                  # Show all processes
ps aux | grep nginx     # Find specific process
top                     # Interactive process viewer
htop                    # Better interactive viewer (install first)
pstree                  # Tree view of processes

# Process Control
kill PID                # Terminate process (SIGTERM)
kill -9 PID             # Force kill (SIGKILL)
killall processname     # Kill all instances
pkill nginx             # Kill by name

# Background Jobs
command &               # Run in background
jobs                    # List background jobs
fg %1                   # Bring job 1 to foreground
bg %1                   # Resume job 1 in background
nohup command &         # Run immune to hangups

# Process Priority
nice -n 10 command      # Start with lower priority
renice -n 5 -p PID      # Change priority of running process
```

---

## 🖥️ System Information

```bash
# System Info
uname -a                # System information
hostnamectl             # Hostname and OS info
lsb_release -a          # Distribution info
uptime                  # System uptime
date                    # Current date/time

# Hardware Info
lscpu                   # CPU information
free -h                 # Memory usage (human-readable)
df -h                   # Disk space usage
du -sh directory/       # Directory size
du -h --max-depth=1     # Size of subdirectories
lsblk                   # Block devices
fdisk -l                # Disk partitions

# Resource Monitoring
top                     # Process and resource monitor
htop                    # Interactive monitor
vmstat 1                # Virtual memory stats (1 sec interval)
iostat                  # CPU and I/O stats
iotop                   # I/O monitor (install first)
```

---

## 🌐 Networking

```bash
# Network Configuration
ip addr                 # Show IP addresses
ip a                    # Short version
ifconfig                # Legacy network config (may need install)
hostname -I             # Show all IP addresses

# Connectivity
ping google.com         # Test connectivity
ping -c 4 8.8.8.8       # Ping 4 times
curl ifconfig.me        # Get public IP
wget http://example.com/file.zip # Download file
curl -I https://site.com # Get HTTP headers

# Network Connections
netstat -tulpn          # Show listening ports (legacy)
ss -tulpn               # Show listening ports (modern)
ss -tupn                # Show established connections
lsof -i :80             # Show what's using port 80

# DNS
nslookup example.com    # DNS lookup
dig example.com         # Detailed DNS query
host example.com        # Simple DNS lookup

# Firewall (UFW)
sudo ufw status         # Check firewall status
sudo ufw enable         # Enable firewall
sudo ufw allow 22       # Allow SSH
sudo ufw allow 80/tcp   # Allow HTTP
sudo ufw allow from 192.168.1.0/24 # Allow from subnet
sudo ufw delete allow 80 # Remove rule
sudo ufw reset          # Reset all rules
```

---

## 📦 Package Management (Ubuntu/Debian)

```bash
# APT Commands
sudo apt update         # Update package lists
sudo apt upgrade        # Upgrade installed packages
sudo apt full-upgrade   # Upgrade with dependency changes
sudo apt install package # Install package
sudo apt remove package # Remove package
sudo apt purge package  # Remove package and config
sudo apt autoremove     # Remove unused dependencies
sudo apt search keyword # Search for packages
sudo apt show package   # Show package details

# Package Information
dpkg -l                 # List installed packages
dpkg -l | grep package  # Find installed package
dpkg -S /path/to/file   # Which package owns file
apt list --installed    # List installed packages
apt list --upgradable   # List upgradable packages
```

---

## 🔧 Service Management (systemd)

```bash
# Service Control
sudo systemctl start service    # Start service
sudo systemctl stop service     # Stop service
sudo systemctl restart service  # Restart service
sudo systemctl reload service   # Reload config
sudo systemctl status service   # Check status
sudo systemctl enable service   # Enable at boot
sudo systemctl disable service  # Disable at boot

# Common Services
sudo systemctl status nginx
sudo systemctl restart php8.1-fpm
sudo systemctl status mysql
sudo systemctl reload nginx     # Reload without downtime

# System Control
sudo systemctl reboot           # Reboot system
sudo systemctl poweroff         # Shutdown
sudo systemctl suspend          # Suspend system

# Logs
journalctl                      # View all logs
journalctl -u nginx             # View service logs
journalctl -f                   # Follow logs
journalctl --since "1 hour ago" # Recent logs
journalctl -p err               # Only errors
```

---

## 📝 Log Management

```bash
# Common Log Locations
/var/log/syslog         # System logs
/var/log/auth.log       # Authentication logs
/var/log/nginx/         # Nginx logs
/var/log/apache2/       # Apache logs
/var/log/mysql/         # MySQL logs

# Viewing Logs
tail -f /var/log/syslog              # Follow system log
tail -n 100 /var/log/nginx/error.log # Last 100 lines
grep "error" /var/log/syslog         # Search logs
journalctl -xe                       # View systemd logs

# Log Rotation (configure in /etc/logrotate.d/)
sudo logrotate -f /etc/logrotate.conf # Force log rotation
```

---

## ⏰ Scheduled Tasks (Cron)

```bash
# Cron Management
crontab -e              # Edit your crontab
crontab -l              # List your cron jobs
crontab -r              # Remove your crontab
sudo crontab -u user -e # Edit another user's crontab

# Cron Syntax
# * * * * * command
# │ │ │ │ │
# │ │ │ │ └── Day of week (0-7, 0=Sunday)
# │ │ │ └──── Month (1-12)
# │ │ └────── Day of month (1-31)
# │ └──────── Hour (0-23)
# └────────── Minute (0-59)

# Examples
0 2 * * * /path/to/backup.sh        # Daily at 2 AM
*/15 * * * * /path/to/script.sh     # Every 15 minutes
0 0 * * 0 /path/to/weekly.sh        # Weekly on Sunday
@reboot /path/to/startup.sh         # At system start
@daily /path/to/daily.sh            # Once a day
```

---

## 🔐 SSH Operations

```bash
# SSH Connection
ssh user@hostname       # Connect to server
ssh -p 2222 user@host   # Connect on custom port
ssh -i key.pem user@host # Connect with key

# SSH Key Management
ssh-keygen -t rsa -b 4096 -C "email@example.com" # Generate key
ssh-copy-id user@host   # Copy key to server
ssh-add ~/.ssh/id_rsa   # Add key to agent

# SCP (Secure Copy)
scp file.txt user@host:/path/      # Copy to remote
scp user@host:/path/file.txt .     # Copy from remote
scp -r directory/ user@host:/path/ # Copy directory

# SFTP
sftp user@host          # Interactive file transfer
```

---

## 🗜️ Archive & Compression

```bash
# Tar Archives
tar -czf archive.tar.gz directory/  # Create gzip archive
tar -xzf archive.tar.gz             # Extract gzip archive
tar -cjf archive.tar.bz2 directory/ # Create bzip2 archive
tar -xjf archive.tar.bz2            # Extract bzip2 archive
tar -tzf archive.tar.gz             # List contents

# Zip
zip -r archive.zip directory/       # Create zip archive
unzip archive.zip                   # Extract zip archive
unzip -l archive.zip                # List contents

# Other
gzip file.txt           # Compress file (creates file.txt.gz)
gunzip file.txt.gz      # Decompress
```

---

## 🔍 System Monitoring

```bash
# Disk Usage
df -h                   # Disk space
du -sh directory/       # Directory size
du -h --max-depth=1 | sort -hr # Sort by size
ncdu /path              # Interactive disk usage (install first)

# Memory
free -h                 # Memory usage
vmstat 1 5              # Virtual memory stats (1s interval, 5 times)

# Network
iftop                   # Network bandwidth monitor (install first)
nethogs                 # Network usage by process (install first)
iptraf-ng               # Network monitoring (install first)

# General
dmesg                   # Kernel messages
dmesg | tail            # Recent kernel messages
watch -n 1 'command'    # Run command every second
```

---

## 🛡️ Security & Firewall

```bash
# User Security
sudo passwd             # Change root password
passwd                  # Change your password
sudo passwd -l username # Lock user account
sudo passwd -u username # Unlock user account
last                    # Show last logins
lastlog                 # Show last login of all users

# File Security
sudo chattr +i file     # Make file immutable
sudo chattr -i file     # Remove immutable flag
lsattr file             # List file attributes

# Firewall (UFW)
sudo ufw status verbose # Detailed status
sudo ufw app list       # List application profiles
sudo ufw allow 'Nginx Full' # Allow Nginx profile
sudo ufw deny from 192.168.1.100 # Block IP

# Fail2Ban
sudo fail2ban-client status         # Check status
sudo fail2ban-client status sshd    # Check SSH jail
sudo fail2ban-client set sshd unbanip 1.2.3.4 # Unban IP
```

---

## 💡 Useful Commands

```bash
# System
sudo shutdown -h now    # Shutdown immediately
sudo shutdown -r now    # Reboot now
sudo shutdown -h +10    # Shutdown in 10 minutes
history                 # Command history
history | grep command  # Search history
!!                      # Run last command
!n                      # Run command number n from history
clear                   # Clear screen (or Ctrl+L)

# Aliases (add to ~/.bashrc)
alias ll='ls -lah'
alias update='sudo apt update && sudo apt upgrade'
alias ports='netstat -tuln'

# Shortcuts
Ctrl+C                  # Cancel current command
Ctrl+Z                  # Suspend current command
Ctrl+D                  # Exit/logout
Ctrl+L                  # Clear screen
Ctrl+R                  # Search command history
Ctrl+A                  # Move to line start
Ctrl+E                  # Move to line end
Tab                     # Auto-complete
```

---

## 📊 Performance Testing

```bash
# Speed Tests
dd if=/dev/zero of=testfile bs=1M count=1000 # Write speed test
dd if=testfile of=/dev/null bs=1M            # Read speed test

# Network Speed
wget -O /dev/null http://speedtest.wdc01.softlayer.com/downloads/test10.zip

# Load Testing (Apache Bench)
ab -n 1000 -c 10 http://example.com/  # 1000 requests, 10 concurrent
```

---

## 🚨 Emergency Commands

```bash
# When Server is Unresponsive
Ctrl+Alt+F1             # Switch to TTY1
ps aux | grep nginx     # Find problematic process
kill -9 PID             # Force kill process

# Disk Full
du -sh /* | sort -rh | head -10  # Find large directories
find /var/log -type f -name "*.log" -mtime +30 -delete # Delete old logs

# Memory Issues
free -h                 # Check memory
ps aux --sort=-%mem | head # Top memory consumers
sync; echo 3 > /proc/sys/vm/drop_caches # Clear cache (careful!)
```

---

## 📚 References

- `man command` - Manual page for any command
- `command --help` - Quick help for command
- `which command` - Show command location
- `whereis command` - Show binary, source, and manual locations
- `type command` - Show command type

---

**Pro Tips:**
- Use Tab for auto-completion
- Use Ctrl+R to search command history
- Use `sudo !!` to run last command with sudo
- Use `| less` to paginate long output
- Use `| grep pattern` to filter output
- Chain commands with `&&` (run if previous succeeds) or `;` (run regardless)