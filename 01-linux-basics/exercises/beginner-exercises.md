# Linux Basics - Beginner Exercises

Practice essential Linux commands and concepts through hands-on exercises.

## 🎯 How to Use These Exercises

1. **Practice in a safe environment** (Docker container or test VPS)
2. **Try to solve without looking at answers first**
3. **Check your work** with the provided solutions
4. **Repeat** until commands become second nature

---

## Exercise Set 1: File and Directory Operations

### Exercise 1.1: Basic Navigation
**Task:** Create the following directory structure in your home directory:
```
projects/
├── web/
│   ├── frontend/
│   └── backend/
└── mobile/
    ├── android/
    └── ios/
```

**Solution:**
```bash
cd ~
mkdir -p projects/web/frontend
mkdir -p projects/web/backend
mkdir -p projects/mobile/android
mkdir -p projects/mobile/ios

# Verify with:
tree projects/
# or
find projects/ -type d
```

### Exercise 1.2: File Creation
**Task:** 
1. Navigate to `projects/web/frontend`
2. Create files: `index.html`, `style.css`, `script.js`
3. Create a README.md file

**Solution:**
```bash
cd ~/projects/web/frontend
touch index.html style.css script.js README.md

# Verify with:
ls -l
```

### Exercise 1.3: File Content
**Task:** Add content to files using echo and redirection

**Solution:**
```bash
echo "<!DOCTYPE html>" > index.html
echo "body { margin: 0; }" > style.css
echo "console.log('Hello World');" > script.js
echo "# Frontend Project" > README.md

# Verify with:
cat index.html
```

### Exercise 1.4: Copying and Moving
**Task:**
1. Copy all files from frontend/ to backend/
2. Move README.md from backend/ to projects/
3. Create a copy of projects/ called projects-backup/

**Solution:**
```bash
# Copy files
cp ~/projects/web/frontend/* ~/projects/web/backend/

# Move README
mv ~/projects/web/backend/README.md ~/projects/

# Copy entire directory
cp -r ~/projects ~/projects-backup

# Verify
ls ~/projects/web/backend/
ls ~/projects/
ls ~/
```

### Exercise 1.5: Cleanup
**Task:** Remove all .html files from backend/ directory

**Solution:**
```bash
rm ~/projects/web/backend/*.html

# Verify no HTML files remain
ls ~/projects/web/backend/
```

---

## Exercise Set 2: File Permissions

### Exercise 2.1: Understanding Permissions
**Task:** Create a file and examine its permissions

**Solution:**
```bash
cd ~
touch testfile.txt
ls -l testfile.txt

# Output will show something like:
# -rw-rw-r-- 1 user user 0 Jan 1 12:00 testfile.txt
# Explanation:
# rw- (owner can read/write)
# rw- (group can read/write)
# r-- (others can only read)
```

### Exercise 2.2: Changing Permissions with Numbers
**Task:** 
1. Create a script file
2. Make it executable for owner only
3. Verify permissions

**Solution:**
```bash
cd ~
echo '#!/bin/bash' > myscript.sh
echo 'echo "Hello from script"' >> myscript.sh

# Make executable for owner only
chmod 700 myscript.sh

# Verify
ls -l myscript.sh
# Should show: -rwx------ (700)

# Test it
./myscript.sh
```

### Exercise 2.3: Changing Permissions with Symbols
**Task:** Practice using symbolic notation

**Solution:**
```bash
cd ~
touch demo.txt

# Add execute for owner
chmod u+x demo.txt

# Add read for group
chmod g+r demo.txt

# Remove write for others
chmod o-w demo.txt

# Verify
ls -l demo.txt
```

### Exercise 2.4: Ownership
**Task:** Change ownership of a file (requires sudo)

**Solution:**
```bash
cd ~
touch ownertest.txt

# Check current owner
ls -l ownertest.txt

# Change owner (replace 'newuser' with actual username)
sudo chown newuser ownertest.txt

# Change owner and group
sudo chown newuser:newgroup ownertest.txt

# Verify
ls -l ownertest.txt
```

---

## Exercise Set 3: Text Processing

### Exercise 3.1: Creating Test Data
**Task:** Create a file with sample data

**Solution:**
```bash
cd ~
cat > employees.txt << EOF
John Doe,Developer,50000
Jane Smith,Designer,55000
Bob Johnson,Manager,70000
Alice Williams,Developer,52000
Charlie Brown,Designer,53000
EOF

# Verify
cat employees.txt
```

### Exercise 3.2: Searching with grep
**Task:** Find specific patterns in the file

**Solution:**
```bash
# Find all developers
grep "Developer" employees.txt

# Find entries with salary over 53000 (simple pattern)
grep "5[5-9]000\|[67]0000" employees.txt

# Case-insensitive search
grep -i "manager" employees.txt

# Show line numbers
grep -n "Designer" employees.txt

# Count matching lines
grep -c "Developer" employees.txt
```

### Exercise 3.3: Using awk
**Task:** Extract specific columns

**Solution:**
```bash
# Print only names (first column)
awk -F',' '{print $1}' employees.txt

# Print name and salary
awk -F',' '{print $1, $3}' employees.txt

# Print only salaries over 52000
awk -F',' '$3 > 52000 {print $0}' employees.txt

# Calculate average salary
awk -F',' '{sum+=$3; count++} END {print "Average:", sum/count}' employees.txt
```

### Exercise 3.4: Using sed
**Task:** Find and replace text

**Solution:**
```bash
# Replace Developer with Engineer
sed 's/Developer/Engineer/g' employees.txt

# Save changes to file
sed -i 's/Developer/Engineer/g' employees.txt

# Replace on specific line (line 2)
sed '2s/Designer/Artist/' employees.txt

# Delete lines containing 'Manager'
sed '/Manager/d' employees.txt
```

---

## Exercise Set 4: Process Management

### Exercise 4.1: Viewing Processes
**Task:** Explore running processes

**Solution:**
```bash
# View your processes
ps

# View all processes with details
ps aux

# View processes in tree format
ps auxf

# Interactive process viewer
top
# Press 'q' to quit

# Better interactive viewer (if installed)
htop
```

### Exercise 4.2: Finding Processes
**Task:** Find specific processes

**Solution:**
```bash
# Find all bash processes
ps aux | grep bash

# Find processes using pgrep
pgrep bash

# Find with details
pgrep -a bash

# Find by user
ps -u $USER
```

### Exercise 4.3: Background Jobs
**Task:** Run commands in background

**Solution:**
```bash
# Start a long-running process in background
sleep 100 &

# List background jobs
jobs

# Bring job to foreground
fg %1

# Suspend current job (Ctrl+Z)
# Then send it to background
bg %1

# Kill background job
kill %1
```

### Exercise 4.4: Creating a Test Process
**Task:** Create and manage a simple background script

**Solution:**
```bash
# Create a simple counter script
cat > counter.sh << 'EOF'
#!/bin/bash
count=1
while true; do
    echo "Count: $count"
    sleep 2
    ((count++))
done
EOF

chmod +x counter.sh

# Run in background
./counter.sh &

# Note the PID
jobs -l

# View output
tail -f /dev/stdout

# Kill the process
kill %1
# or
kill PID_NUMBER
```

---

## Exercise Set 5: File Search and Find

### Exercise 5.1: Finding Files
**Task:** Practice different find commands

**Solution:**
```bash
# Find all .txt files in home directory
find ~ -name "*.txt"

# Find files modified in last 24 hours
find ~ -type f -mtime -1

# Find files larger than 1MB
find ~ -type f -size +1M

# Find empty files
find ~ -type f -empty

# Find and delete empty files (be careful!)
find ~/projects -type f -empty -delete
```

### Exercise 5.2: Complex Find Operations
**Task:** Combine find with other commands

**Solution:**
```bash
# Find and list with details
find ~/projects -name "*.js" -exec ls -lh {} \;

# Find and count total size
find ~/projects -name "*.txt" -exec du -ch {} + | tail -1

# Find and copy to another location
mkdir ~/backup
find ~/projects -name "*.md" -exec cp {} ~/backup/ \;

# Find files and change permissions
find ~/projects -name "*.sh" -exec chmod +x {} \;
```

---

## Exercise Set 6: Archives and Compression

### Exercise 6.1: Creating Archives
**Task:** Create tar archives

**Solution:**
```bash
cd ~

# Create tar archive
tar -cf projects.tar projects/

# Create compressed tar.gz archive
tar -czf projects.tar.gz projects/

# Create compressed tar.bz2 archive (better compression)
tar -cjf projects.tar.bz2 projects/

# List files in archive without extracting
tar -tzf projects.tar.gz

# Verify
ls -lh *.tar*
```

### Exercise 6.2: Extracting Archives
**Task:** Extract archives

**Solution:**
```bash
# Extract tar archive
tar -xf projects.tar

# Extract tar.gz to specific directory
mkdir ~/restored
tar -xzf projects.tar.gz -C ~/restored/

# Extract only specific files
tar -xzf projects.tar.gz projects/README.md

# Extract with verbose output
tar -xzvf projects.tar.gz
```

### Exercise 6.3: Using zip
**Task:** Work with zip archives

**Solution:**
```bash
# Create zip archive
zip -r projects.zip projects/

# Add file to existing zip
zip projects.zip newfile.txt

# List contents
unzip -l projects.zip

# Extract
unzip projects.zip

# Extract to specific directory
unzip projects.zip -d ~/extracted/
```

---

## Exercise Set 7: Networking Basics

### Exercise 7.1: Network Information
**Task:** Check network configuration

**Solution:**
```bash
# Show IP addresses
ip addr
# or older command
ifconfig

# Show routing table
ip route

# Show hostname
hostname

# Show all network interfaces
ip link show

# Get public IP address
curl ifconfig.me
```

### Exercise 7.2: Testing Connectivity
**Task:** Test network connections

**Solution:**
```bash
# Ping a server (Ctrl+C to stop)
ping -c 4 google.com

# Test if port is open
telnet google.com 80
# or better:
nc -zv google.com 80

# Check DNS resolution
nslookup google.com
dig google.com

# Show active connections
netstat -tulpn
# or modern version:
ss -tulpn
```

### Exercise 7.3: Downloading Files
**Task:** Download files from the internet

**Solution:**
```bash
# Download with wget
wget https://example.com/file.txt

# Download with custom name
wget -O myfile.txt https://example.com/file.txt

# Download with curl
curl -O https://example.com/file.txt

# Download and show output
curl https://example.com/file.txt

# Download with progress bar
curl -# -O https://example.com/file.txt
```

---

## Exercise Set 8: System Information

### Exercise 8.1: Disk Usage
**Task:** Check disk space and usage

**Solution:**
```bash
# Show disk usage for all filesystems
df -h

# Show disk usage for current directory
du -sh .

# Show size of subdirectories
du -h --max-depth=1 ~/projects

# Find largest files in home directory
du -ah ~ | sort -rh | head -20

# Show disk usage with percentage
df -h | awk '{print $5, $6}'
```

### Exercise 8.2: Memory and CPU
**Task:** Check system resources

**Solution:**
```bash
# Show memory usage
free -h

# Show CPU information
lscpu

# Show system uptime
uptime

# Show load average
cat /proc/loadavg

# Show memory details
cat /proc/meminfo | head -10
```

### Exercise 8.3: System Monitoring
**Task:** Monitor system in real-time

**Solution:**
```bash
# Monitor all resources (press q to quit)
top

# Monitor with better interface
htop

# Monitor disk I/O
sudo iotop

# Monitor network traffic
sudo nethogs

# Watch command output (updates every 2 seconds)
watch -n 2 'df -h'
```

---

## Challenge Exercises

### Challenge 1: Log Analysis
**Task:** Create a fake log file and analyze it

**Solution:**
```bash
# Create fake log
cat > app.log << 'EOF'
2024-01-01 10:00:00 INFO Application started
2024-01-01 10:01:15 ERROR Database connection failed
2024-01-01 10:01:20 INFO Retrying connection
2024-01-01 10:01:25 INFO Database connected
2024-01-01 10:05:30 WARNING High memory usage detected
2024-01-01 10:10:00 ERROR User authentication failed
2024-01-01 10:15:00 INFO User logged in successfully
2024-01-01 10:20:00 ERROR File not found: config.xml
2024-01-01 10:25:00 INFO Processing completed
EOF

# Count errors
grep -c "ERROR" app.log

# Show only error lines
grep "ERROR" app.log

# Show errors with line numbers
grep -n "ERROR" app.log

# Count each log level
echo "INFO: $(grep -c INFO app.log)"
echo "ERROR: $(grep -c ERROR app.log)"
echo "WARNING: $(grep -c WARNING app.log)"

# Show last 5 log entries
tail -5 app.log

# Follow log in real-time (if it's being written to)
tail -f app.log
```

### Challenge 2: Batch File Processing
**Task:** Rename all .txt files in a directory to .bak

**Solution:**
```bash
# Create test files
mkdir ~/test-rename
cd ~/test-rename
touch file1.txt file2.txt file3.txt

# Method 1: Using for loop
for file in *.txt; do
    mv "$file" "${file%.txt}.bak"
done

# Method 2: Using rename command (if available)
rename 's/\.txt$/.bak/' *.txt

# Verify
ls
```

### Challenge 3: System Health Check Script
**Task:** Create a script to check system health

**Solution:**
```bash
cat > health_check.sh << 'EOF'
#!/bin/bash

echo "=== System Health Check ==="
echo ""

echo "1. Disk Usage:"
df -h / | tail -1 | awk '{print "   Root: " $5 " used"}'

echo ""
echo "2. Memory Usage:"
free -h | grep Mem | awk '{print "   Total: " $2 "\n   Used: " $3 "\n   Free: " $4}'

echo ""
echo "3. Load Average:"
uptime | awk -F'load average:' '{print "   " $2}'

echo ""
echo "4. Top 5 Processes (CPU):"
ps aux --sort=-%cpu | head -6 | tail -5 | awk '{printf "   %-20s %5s%%\n", $11, $3}'

echo ""
echo "=== Health Check Complete ==="
EOF

chmod +x health_check.sh
./health_check.sh
```

### Challenge 4: Automated Backup Script
**Task:** Create a simple backup script

**Solution:**
```bash
cat > simple_backup.sh << 'EOF'
#!/bin/bash

# Configuration
SOURCE_DIR="$HOME/projects"
BACKUP_DIR="$HOME/backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="backup_${TIMESTAMP}.tar.gz"

# Create backup directory
mkdir -p "$BACKUP_DIR"

# Create backup
echo "Creating backup of $SOURCE_DIR..."
tar -czf "${BACKUP_DIR}/${BACKUP_NAME}" "$SOURCE_DIR" 2>/dev/null

# Check if successful
if [ $? -eq 0 ]; then
    echo "Backup created successfully: $BACKUP_NAME"
    
    # Show backup size
    du -h "${BACKUP_DIR}/${BACKUP_NAME}"
    
    # Keep only last 5 backups
    cd "$BACKUP_DIR"
    ls -t backup_*.tar.gz | tail -n +6 | xargs -r rm
    echo "Old backups cleaned up"
else
    echo "Backup failed!"
    exit 1
fi
EOF

chmod +x simple_backup.sh
./simple_backup.sh
```

---

## 📝 Practice Tips

1. **Type commands manually** - Don't copy/paste. Muscle memory is important.
2. **Use Tab completion** - Press Tab to auto-complete file names.
3. **Use Up/Down arrows** - Navigate command history.
4. **Read error messages** - They often tell you what's wrong.
5. **Use `man` command** - Learn more about any command: `man ls`
6. **Experiment safely** - Use a test directory, not production files.
7. **Google is your friend** - Search for "linux how to [task]"

## 🎯 Next Steps

After completing these exercises:
1. ✅ Move to intermediate exercises
2. ✅ Practice on a real VPS
3. ✅ Try the examples in `../commands-cheatsheet.md`
4. ✅ Build small automation scripts
5. ✅ Continue with VPS setup (02-vps-setup/)

## ✨ Bonus Exercise

Create a script that combines multiple concepts learned:

```bash
#!/bin/bash
# Multi-purpose utility script

show_menu() {
    echo "=== System Utility ==="
    echo "1. Check disk space"
    echo "2. Show running processes"
    echo "3. Create backup"
    echo "4. Show system info"
    echo "5. Exit"
    echo "======================"
}

while true; do
    show_menu
    read -p "Enter choice: " choice
    
    case $choice in
        1) df -h ;;
        2) ps aux | head -10 ;;
        3) echo "Creating backup..."; tar -czf backup.tar.gz ~ 2>/dev/null ;;
        4) uname -a; uptime ;;
        5) echo "Goodbye!"; exit 0 ;;
        *) echo "Invalid choice" ;;
    esac
    
    echo ""
    read -p "Press Enter to continue..."
    clear
done
```

**Great job completing these exercises! You're building a solid Linux foundation! 🚀**