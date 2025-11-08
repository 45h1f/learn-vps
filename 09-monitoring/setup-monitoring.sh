#!/bin/bash

################################################################################
# Server Monitoring Setup Script
# Description: Installs and configures monitoring tools (Netdata, Prometheus, etc.)
# Usage: sudo bash setup-monitoring.sh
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
echo -e "${BLUE}Server Monitoring Setup${NC}"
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
# STEP 1: Choose Monitoring Solution
################################################################################

echo ""
print_info "Step 1: Choose monitoring solution..."
echo ""
echo "Available monitoring tools:"
echo ""
echo "1) Netdata (Recommended for beginners)"
echo "   - Real-time monitoring dashboard"
echo "   - Easy to install and use"
echo "   - Beautiful web interface"
echo "   - Low resource usage"
echo ""
echo "2) Prometheus + Grafana (Advanced)"
echo "   - Industry standard"
echo "   - Highly customizable"
echo "   - Better for multiple servers"
echo "   - More resource intensive"
echo ""
echo "3) Both (Netdata + Prometheus + Grafana)"
echo "   - Best of both worlds"
echo "   - More comprehensive monitoring"
echo ""
echo "4) Basic monitoring only (htop, iotop, nethogs)"
echo "   - Command-line tools only"
echo "   - No web interface"
echo ""
read -p "Enter choice (1-4): " MONITORING_CHOICE

################################################################################
# STEP 2: Update System
################################################################################

echo ""
print_info "Step 2: Updating system packages..."
apt update
check_result "System updated" "Failed to update system"

################################################################################
# STEP 3: Install Basic Monitoring Tools
################################################################################

echo ""
print_info "Step 3: Installing basic monitoring tools..."

# Essential monitoring tools
BASIC_TOOLS=(
    "htop"
    "iotop"
    "nethogs"
    "vnstat"
    "sysstat"
    "ncdu"
    "glances"
)

for tool in "${BASIC_TOOLS[@]}"; do
    if ! command -v $tool &> /dev/null; then
        apt install -y $tool
        check_result "$tool installed" "Failed to install $tool"
    else
        print_info "$tool already installed"
    fi
done

# Enable sysstat
systemctl enable sysstat
systemctl start sysstat
print_success "Basic monitoring tools installed"

################################################################################
# STEP 4: Install Netdata
################################################################################

install_netdata() {
    echo ""
    print_info "Step 4: Installing Netdata..."

    # Install dependencies
    apt install -y curl wget gnupg

    # Install Netdata using official installer
    wget -O /tmp/netdata-kickstart.sh https://my-netdata.io/kickstart.sh
    sh /tmp/netdata-kickstart.sh --stable-channel --dont-wait

    check_result "Netdata installed" "Failed to install Netdata"

    # Configure Netdata
    print_info "Configuring Netdata..."

    # Get server IP
    SERVER_IP=$(curl -s ifconfig.me)

    # Security: Configure access restrictions
    cat > /etc/netdata/netdata.conf <<EOF
[global]
    # Run as netdata user
    run as user = netdata

    # Default memory mode
    memory mode = ram

    # History settings
    history = 3600

    # Update every second
    update every = 1

[web]
    # Default port
    default port = 19999

    # Bind to localhost only (access via Nginx proxy)
    bind to = 127.0.0.1

    # Allow connections from
    allow connections from = localhost 127.0.0.1

    # Enable gzip compression
    enable gzip compression = yes

[plugins]
    # Enable all plugins
    enable running new plugins = yes
    check for new plugins every = 60
EOF

    # Restart Netdata
    systemctl restart netdata
    check_result "Netdata configured and restarted" "Failed to configure Netdata"

    # Create Nginx configuration for Netdata
    print_info "Creating Nginx proxy configuration..."

    if command -v nginx &> /dev/null; then
        cat > /etc/nginx/sites-available/netdata <<'NGINXCONF'
server {
    listen 19999;
    server_name _;

    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;

    # Authentication (optional - uncomment and configure)
    # auth_basic "Netdata Monitoring";
    # auth_basic_user_file /etc/nginx/.htpasswd;

    location / {
        proxy_pass http://127.0.0.1:19999;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        # WebSocket support
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
NGINXCONF

        # Enable site
        ln -sf /etc/nginx/sites-available/netdata /etc/nginx/sites-enabled/
        nginx -t && systemctl reload nginx
        print_success "Nginx proxy configured for Netdata"

        # Configure firewall
        if command -v ufw &> /dev/null; then
            read -p "Allow Netdata port (19999) through firewall? (y/n): " ALLOW_PORT
            if [[ "$ALLOW_PORT" =~ ^[Yy]$ ]]; then
                ufw allow 19999/tcp comment 'Netdata'
                print_success "Firewall rule added for Netdata"
            fi
        fi
    fi

    echo ""
    echo -e "${GREEN}Netdata Installation Complete!${NC}"
    echo ""
    echo "Access Netdata at: http://$SERVER_IP:19999"
    echo ""
    echo "Netdata Features:"
    echo "  - Real-time system monitoring"
    echo "  - CPU, Memory, Disk, Network metrics"
    echo "  - Application monitoring"
    echo "  - Alerts and notifications"
    echo ""
    echo "Configuration file: /etc/netdata/netdata.conf"
    echo "Service control:"
    echo "  - Status: systemctl status netdata"
    echo "  - Restart: systemctl restart netdata"
    echo "  - Logs: journalctl -u netdata -f"
    echo ""
}

################################################################################
# STEP 5: Install Prometheus
################################################################################

install_prometheus() {
    echo ""
    print_info "Step 5: Installing Prometheus..."

    # Create prometheus user
    useradd --no-create-home --shell /bin/false prometheus || true

    # Download and install Prometheus
    PROM_VERSION="2.47.0"
    cd /tmp
    wget https://github.com/prometheus/prometheus/releases/download/v${PROM_VERSION}/prometheus-${PROM_VERSION}.linux-amd64.tar.gz
    tar -xzf prometheus-${PROM_VERSION}.linux-amd64.tar.gz

    # Copy binaries
    cp prometheus-${PROM_VERSION}.linux-amd64/prometheus /usr/local/bin/
    cp prometheus-${PROM_VERSION}.linux-amd64/promtool /usr/local/bin/
    chown prometheus:prometheus /usr/local/bin/prometheus
    chown prometheus:prometheus /usr/local/bin/promtool

    # Create directories
    mkdir -p /etc/prometheus
    mkdir -p /var/lib/prometheus
    chown prometheus:prometheus /etc/prometheus
    chown prometheus:prometheus /var/lib/prometheus

    # Copy configuration files
    cp -r prometheus-${PROM_VERSION}.linux-amd64/consoles /etc/prometheus
    cp -r prometheus-${PROM_VERSION}.linux-amd64/console_libraries /etc/prometheus
    chown -R prometheus:prometheus /etc/prometheus/consoles
    chown -R prometheus:prometheus /etc/prometheus/console_libraries

    # Create Prometheus configuration
    cat > /etc/prometheus/prometheus.yml <<EOF
global:
  scrape_interval: 15s
  evaluation_interval: 15s

alerting:
  alertmanagers:
    - static_configs:
        - targets: []

rule_files:
  # - "alerts.yml"

scrape_configs:
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']

  - job_name: 'node_exporter'
    static_configs:
      - targets: ['localhost:9100']
EOF

    chown prometheus:prometheus /etc/prometheus/prometheus.yml

    # Create systemd service
    cat > /etc/systemd/system/prometheus.service <<EOF
[Unit]
Description=Prometheus
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus \\
    --config.file=/etc/prometheus/prometheus.yml \\
    --storage.tsdb.path=/var/lib/prometheus/ \\
    --web.console.templates=/etc/prometheus/consoles \\
    --web.console.libraries=/etc/prometheus/console_libraries \\
    --web.listen-address=127.0.0.1:9090

Restart=always

[Install]
WantedBy=multi-user.target
EOF

    # Start Prometheus
    systemctl daemon-reload
    systemctl enable prometheus
    systemctl start prometheus

    check_result "Prometheus installed and started" "Failed to install Prometheus"

    # Install Node Exporter
    print_info "Installing Node Exporter..."

    NODE_VERSION="1.6.1"
    cd /tmp
    wget https://github.com/prometheus/node_exporter/releases/download/v${NODE_VERSION}/node_exporter-${NODE_VERSION}.linux-amd64.tar.gz
    tar -xzf node_exporter-${NODE_VERSION}.linux-amd64.tar.gz
    cp node_exporter-${NODE_VERSION}.linux-amd64/node_exporter /usr/local/bin/
    chown prometheus:prometheus /usr/local/bin/node_exporter

    # Create Node Exporter service
    cat > /etc/systemd/system/node_exporter.service <<EOF
[Unit]
Description=Node Exporter
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/node_exporter

Restart=always

[Install]
WantedBy=multi-user.target
EOF

    systemctl daemon-reload
    systemctl enable node_exporter
    systemctl start node_exporter

    check_result "Node Exporter installed and started" "Failed to install Node Exporter"

    print_success "Prometheus installation complete"
}

################################################################################
# STEP 6: Install Grafana
################################################################################

install_grafana() {
    echo ""
    print_info "Step 6: Installing Grafana..."

    # Add Grafana repository
    apt install -y software-properties-common
    wget -q -O - https://packages.grafana.com/gpg.key | apt-key add -
    echo "deb https://packages.grafana.com/oss/deb stable main" | tee /etc/apt/sources.list.d/grafana.list

    # Install Grafana
    apt update
    apt install -y grafana

    # Start Grafana
    systemctl daemon-reload
    systemctl enable grafana-server
    systemctl start grafana-server

    check_result "Grafana installed and started" "Failed to install Grafana"

    # Get server IP
    SERVER_IP=$(curl -s ifconfig.me)

    echo ""
    echo -e "${GREEN}Grafana Installation Complete!${NC}"
    echo ""
    echo "Access Grafana at: http://$SERVER_IP:3000"
    echo "Default credentials:"
    echo "  Username: admin"
    echo "  Password: admin"
    echo ""
    echo "Next steps:"
    echo "  1. Login and change default password"
    echo "  2. Add Prometheus as data source (http://localhost:9090)"
    echo "  3. Import dashboards from grafana.com"
    echo ""
}

################################################################################
# STEP 7: Create Monitoring Scripts
################################################################################

create_monitoring_scripts() {
    echo ""
    print_info "Creating monitoring helper scripts..."

    # System health check script
    cat > /usr/local/bin/system-health <<'HEALTHSCRIPT'
#!/bin/bash

echo "================================"
echo "System Health Check"
echo "================================"
echo ""

# CPU Usage
echo "CPU Usage:"
top -bn1 | grep "Cpu(s)" | sed "s/.*, *\([0-9.]*\)%* id.*/\1/" | awk '{print "  Usage: " 100 - $1"%"}'

# Memory Usage
echo ""
echo "Memory Usage:"
free -h | awk 'NR==2{printf "  Total: %s\n  Used: %s (%.2f%%)\n  Free: %s\n", $2,$3,$3*100/$2,$4}'

# Disk Usage
echo ""
echo "Disk Usage:"
df -h / | awk 'NR==2{printf "  Total: %s\n  Used: %s (%s)\n  Free: %s\n", $2,$3,$5,$4}'

# Load Average
echo ""
echo "Load Average:"
uptime | awk -F'load average:' '{print "  " $2}'

# Network Statistics
echo ""
echo "Network Statistics:"
if command -v vnstat &> /dev/null; then
    vnstat --oneline | awk -F';' '{print "  Today: " $4 " downloaded, " $5 " uploaded"}'
fi

# Top Processes by CPU
echo ""
echo "Top 5 Processes (CPU):"
ps aux --sort=-%cpu | awk 'NR<=6{printf "  %-8s %-8s %s\n", $2, $3"%", $11}'

# Top Processes by Memory
echo ""
echo "Top 5 Processes (Memory):"
ps aux --sort=-%mem | awk 'NR<=6{printf "  %-8s %-8s %s\n", $2, $4"%", $11}'

# Service Status
echo ""
echo "Service Status:"
for service in nginx mysql postgresql php8.1-fpm redis; do
    if systemctl list-units --full --all | grep -q "${service}.service"; then
        if systemctl is-active --quiet $service; then
            echo "  ✓ $service is running"
        else
            echo "  ✗ $service is not running"
        fi
    fi
done

echo ""
echo "================================"
HEALTHSCRIPT

    chmod +x /usr/local/bin/system-health
    print_success "Created: /usr/local/bin/system-health"

    # Disk usage alert script
    cat > /usr/local/bin/disk-usage-alert <<'DISKSCRIPT'
#!/bin/bash

THRESHOLD=80
EMAIL="admin@example.com"

df -h | grep -vE '^Filesystem|tmpfs|cdrom' | awk '{ print $5 " " $1 }' | while read output; do
    usage=$(echo $output | awk '{ print $1}' | cut -d'%' -f1)
    partition=$(echo $output | awk '{ print $2 }')

    if [ $usage -ge $THRESHOLD ]; then
        echo "WARNING: Disk usage on $partition is ${usage}%"
        # Uncomment to send email
        # echo "Disk usage on $partition is ${usage}%" | mail -s "Disk Usage Alert" $EMAIL
    fi
done
DISKSCRIPT

    chmod +x /usr/local/bin/disk-usage-alert
    print_success "Created: /usr/local/bin/disk-usage-alert"

    # Process monitor script
    cat > /usr/local/bin/process-monitor <<'PROCSCRIPT'
#!/bin/bash

PROCESSES=("nginx" "mysql" "php-fpm")

echo "Process Monitor"
echo "================================"
echo ""

for proc in "${PROCESSES[@]}"; do
    if pgrep -x "$proc" > /dev/null; then
        pid=$(pgrep -x "$proc" | head -1)
        cpu=$(ps -p $pid -o %cpu | tail -1)
        mem=$(ps -p $pid -o %mem | tail -1)
        echo "✓ $proc (PID: $pid)"
        echo "  CPU: ${cpu}%"
        echo "  Memory: ${mem}%"
    else
        echo "✗ $proc is not running"
    fi
    echo ""
done
PROCSCRIPT

    chmod +x /usr/local/bin/process-monitor
    print_success "Created: /usr/local/bin/process-monitor"
}

################################################################################
# STEP 8: Setup Alerts
################################################################################

setup_alerts() {
    echo ""
    print_info "Setting up monitoring alerts..."

    # Create alert check script
    cat > /usr/local/bin/monitoring-alerts <<'ALERTSCRIPT'
#!/bin/bash

LOG_FILE="/var/log/monitoring-alerts.log"

log_alert() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> $LOG_FILE
}

# Check disk usage
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | cut -d'%' -f1)
if [ $DISK_USAGE -gt 80 ]; then
    log_alert "CRITICAL: Disk usage is ${DISK_USAGE}%"
fi

# Check memory usage
MEM_USAGE=$(free | awk 'NR==2 {printf "%.0f", $3*100/$2}')
if [ $MEM_USAGE -gt 90 ]; then
    log_alert "WARNING: Memory usage is ${MEM_USAGE}%"
fi

# Check CPU load
CPU_LOAD=$(uptime | awk -F'load average:' '{print $2}' | awk '{print $1}' | cut -d',' -f1)
CPU_CORES=$(nproc)
if (( $(echo "$CPU_LOAD > $CPU_CORES" | bc -l) )); then
    log_alert "WARNING: High CPU load: $CPU_LOAD"
fi

# Check if critical services are running
SERVICES=("nginx" "mysql")
for service in "${SERVICES[@]}"; do
    if systemctl list-units --full --all | grep -q "${service}.service"; then
        if ! systemctl is-active --quiet $service; then
            log_alert "CRITICAL: $service is not running"
        fi
    fi
done
ALERTSCRIPT

    chmod +x /usr/local/bin/monitoring-alerts
    print_success "Created: /usr/local/bin/monitoring-alerts"

    # Schedule alerts check
    read -p "Schedule alerts check every 5 minutes? (y/n): " SCHEDULE_ALERTS
    if [[ "$SCHEDULE_ALERTS" =~ ^[Yy]$ ]]; then
        CRON_CMD="*/5 * * * * /usr/local/bin/monitoring-alerts"
        (crontab -l 2>/dev/null | grep -v monitoring-alerts; echo "$CRON_CMD") | crontab -
        print_success "Alerts scheduled to run every 5 minutes"
    fi
}

################################################################################
# MAIN EXECUTION
################################################################################

case $MONITORING_CHOICE in
    1)
        install_netdata
        ;;
    2)
        install_prometheus
        install_grafana
        ;;
    3)
        install_netdata
        install_prometheus
        install_grafana
        ;;
    4)
        print_info "Basic monitoring tools already installed"
        ;;
    *)
        print_error "Invalid choice"
        exit 1
        ;;
esac

# Create monitoring scripts
create_monitoring_scripts

# Setup alerts
setup_alerts

################################################################################
# FINAL SUMMARY
################################################################################

echo ""
echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}Monitoring Setup Complete!${NC}"
echo -e "${GREEN}================================${NC}"
echo ""

echo -e "${YELLOW}Installed Tools:${NC}"
echo "  - htop, iotop, nethogs (terminal monitoring)"
echo "  - glances (comprehensive terminal dashboard)"
echo "  - vnstat (network statistics)"

if [[ "$MONITORING_CHOICE" =~ ^[13]$ ]]; then
    SERVER_IP=$(curl -s ifconfig.me)
    echo "  - Netdata (http://$SERVER_IP:19999)"
fi

if [[ "$MONITORING_CHOICE" =~ ^[23]$ ]]; then
    SERVER_IP=$(curl -s ifconfig.me)
    echo "  - Prometheus (http://$SERVER_IP:9090)"
    echo "  - Grafana (http://$SERVER_IP:3000)"
fi

echo ""
echo -e "${YELLOW}Quick Commands:${NC}"
echo "  - System health: system-health"
echo "  - Disk usage alert: disk-usage-alert"
echo "  - Process monitor: process-monitor"
echo "  - Interactive monitoring: glances"
echo "  - CPU/Memory: htop"
echo "  - Network: nethogs"
echo "  - Disk I/O: iotop"
echo ""

echo -e "${YELLOW}Service Management:${NC}"
if [[ "$MONITORING_CHOICE" =~ ^[13]$ ]]; then
    echo "  - Netdata: systemctl status netdata"
fi
if [[ "$MONITORING_CHOICE" =~ ^[23]$ ]]; then
    echo "  - Prometheus: systemctl status prometheus"
    echo "  - Node Exporter: systemctl status node_exporter"
    echo "  - Grafana: systemctl status grafana-server"
fi

echo ""
echo -e "${YELLOW}Logs:${NC}"
echo "  - Alert log: /var/log/monitoring-alerts.log"
if [[ "$MONITORING_CHOICE" =~ ^[13]$ ]]; then
    echo "  - Netdata: journalctl -u netdata -f"
fi
if [[ "$MONITORING_CHOICE" =~ ^[23]$ ]]; then
    echo "  - Prometheus: journalctl -u prometheus -f"
    echo "  - Grafana: journalctl -u grafana-server -f"
fi

echo ""
echo -e "${YELLOW}Next Steps:${NC}"

if [[ "$MONITORING_CHOICE" =~ ^[13]$ ]]; then
    echo "  1. Access Netdata dashboard"
    echo "  2. Configure alerts in Netdata"
fi

if [[ "$MONITORING_CHOICE" =~ ^[23]$ ]]; then
    echo "  1. Login to Grafana (admin/admin)"
    echo "  2. Change default Grafana password"
    echo "  3. Add Prometheus data source in Grafana"
    echo "  4. Import dashboards:"
    echo "     - Node Exporter Full: 1860"
    echo "     - Node Exporter: 11074"
fi

echo "  - Run 'system-health' to see current status"
echo "  - Check alert log regularly"
echo "  - Configure email notifications"

echo ""
echo -e "${GREEN}Happy Monitoring! 📊${NC}"
echo ""

# Save setup summary
cat > /root/monitoring-setup-summary.txt <<EOF
Monitoring Setup Summary - $(date)
================================

Monitoring Choice: $MONITORING_CHOICE

Basic Tools Installed:
- htop, iotop, nethogs
- glances, vnstat, sysstat

Custom Scripts:
- /usr/local/bin/system-health
- /usr/local/bin/disk-usage-alert
- /usr/local/bin/process-monitor
- /usr/local/bin/monitoring-alerts

Services:
$(systemctl list-units --type=service | grep -E 'netdata|prometheus|grafana' || echo "None")

Configuration Files:
- Alert log: /var/log/monitoring-alerts.log

================================
EOF

print_success "Setup summary saved to /root/monitoring-setup-summary.txt"
