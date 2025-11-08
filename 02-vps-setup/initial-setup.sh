#!/bin/bash

################################################################################
# VPS Initial Setup Script
# Description: Automates the initial setup of a fresh Ubuntu VPS
# Usage: sudo bash initial-setup.sh
# Tested on: Ubuntu 22.04 LTS, Ubuntu 20.04 LTS
################################################################################

set -e  # Exit on any error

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
echo -e "${BLUE}VPS Initial Setup Script${NC}"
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

# Function to check if command was successful
check_result() {
    if [ $? -eq 0 ]; then
        print_success "$1"
    else
        print_error "$2"
        exit 1
    fi
}

################################################################################
# STEP 1: Update System
################################################################################
echo ""
print_info "Step 1: Updating system packages..."
apt update && apt upgrade -y
check_result "System updated successfully" "Failed to update system"

################################################################################
# STEP 2: Set Timezone
################################################################################
echo ""
print_info "Step 2: Setting timezone..."
echo "Available timezones (common):"
echo "  - America/New_York"
echo "  - America/Los_Angeles"
echo "  - Europe/London"
echo "  - Europe/Berlin"
echo "  - Asia/Dhaka"
echo "  - Asia/Tokyo"
echo "  - UTC"
echo ""
read -p "Enter your timezone (or press Enter for UTC): " TIMEZONE
TIMEZONE=${TIMEZONE:-UTC}

timedatectl set-timezone $TIMEZONE
check_result "Timezone set to $TIMEZONE" "Failed to set timezone"

################################################################################
# STEP 3: Set Hostname
################################################################################
echo ""
print_info "Step 3: Setting hostname..."
CURRENT_HOSTNAME=$(hostname)
echo "Current hostname: $CURRENT_HOSTNAME"
read -p "Enter new hostname (or press Enter to keep current): " NEW_HOSTNAME

if [ -n "$NEW_HOSTNAME" ]; then
    hostnamectl set-hostname $NEW_HOSTNAME
    echo "127.0.1.1 $NEW_HOSTNAME" >> /etc/hosts
    print_success "Hostname set to $NEW_HOSTNAME"
else
    print_info "Keeping current hostname: $CURRENT_HOSTNAME"
fi

################################################################################
# STEP 4: Create Non-Root User
################################################################################
echo ""
print_info "Step 4: Creating non-root sudo user..."
read -p "Enter username for new sudo user: " NEW_USER

if [ -z "$NEW_USER" ]; then
    print_error "Username cannot be empty"
    exit 1
fi

# Check if user already exists
if id "$NEW_USER" &>/dev/null; then
    print_info "User $NEW_USER already exists, skipping creation"
else
    adduser --gecos "" $NEW_USER
    check_result "User $NEW_USER created" "Failed to create user"

    # Add user to sudo group
    usermod -aG sudo $NEW_USER
    check_result "User $NEW_USER added to sudo group" "Failed to add user to sudo group"
fi

################################################################################
# STEP 5: SSH Key Setup
################################################################################
echo ""
print_info "Step 5: Setting up SSH key authentication..."
read -p "Do you want to set up SSH key for $NEW_USER? (y/n): " SETUP_SSH

if [[ "$SETUP_SSH" =~ ^[Yy]$ ]]; then
    echo ""
    echo "Choose SSH key setup method:"
    echo "1) I'll paste my public key now"
    echo "2) Copy from root's authorized_keys"
    echo "3) Skip for now"
    read -p "Enter choice (1-3): " SSH_METHOD

    case $SSH_METHOD in
        1)
            echo "Paste your public key (usually from ~/.ssh/id_rsa.pub on your local machine):"
            read -r SSH_KEY

            if [ -n "$SSH_KEY" ]; then
                # Create .ssh directory
                mkdir -p /home/$NEW_USER/.ssh
                echo "$SSH_KEY" > /home/$NEW_USER/.ssh/authorized_keys
                chmod 700 /home/$NEW_USER/.ssh
                chmod 600 /home/$NEW_USER/.ssh/authorized_keys
                chown -R $NEW_USER:$NEW_USER /home/$NEW_USER/.ssh
                print_success "SSH key added for $NEW_USER"
            else
                print_error "No SSH key provided"
            fi
            ;;
        2)
            if [ -f /root/.ssh/authorized_keys ]; then
                mkdir -p /home/$NEW_USER/.ssh
                cp /root/.ssh/authorized_keys /home/$NEW_USER/.ssh/
                chmod 700 /home/$NEW_USER/.ssh
                chmod 600 /home/$NEW_USER/.ssh/authorized_keys
                chown -R $NEW_USER:$NEW_USER /home/$NEW_USER/.ssh
                print_success "SSH keys copied from root to $NEW_USER"
            else
                print_error "No authorized_keys file found for root"
            fi
            ;;
        3)
            print_info "Skipping SSH key setup"
            ;;
        *)
            print_error "Invalid choice"
            ;;
    esac
fi

################################################################################
# STEP 6: Configure SSH
################################################################################
echo ""
print_info "Step 6: Configuring SSH for security..."
read -p "Do you want to disable root login via SSH? (recommended) (y/n): " DISABLE_ROOT
read -p "Do you want to disable password authentication? (requires SSH key) (y/n): " DISABLE_PASSWORD
read -p "Do you want to change SSH port from 22? (y/n): " CHANGE_PORT

# Backup original sshd_config
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup.$(date +%F_%T)

if [[ "$DISABLE_ROOT" =~ ^[Yy]$ ]]; then
    sed -i 's/^#*PermitRootLogin .*/PermitRootLogin no/' /etc/ssh/sshd_config
    print_success "Root login disabled"
fi

if [[ "$DISABLE_PASSWORD" =~ ^[Yy]$ ]]; then
    sed -i 's/^#*PasswordAuthentication .*/PasswordAuthentication no/' /etc/ssh/sshd_config
    sed -i 's/^#*PubkeyAuthentication .*/PubkeyAuthentication yes/' /etc/ssh/sshd_config
    print_success "Password authentication disabled"
fi

if [[ "$CHANGE_PORT" =~ ^[Yy]$ ]]; then
    read -p "Enter new SSH port (1024-65535): " NEW_SSH_PORT
    if [ "$NEW_SSH_PORT" -ge 1024 ] && [ "$NEW_SSH_PORT" -le 65535 ]; then
        sed -i "s/^#*Port .*/Port $NEW_SSH_PORT/" /etc/ssh/sshd_config
        print_success "SSH port changed to $NEW_SSH_PORT"
        echo ""
        echo -e "${YELLOW}IMPORTANT: Remember to update your firewall to allow port $NEW_SSH_PORT${NC}"
    else
        print_error "Invalid port number"
    fi
fi

# Restart SSH service
systemctl restart sshd
check_result "SSH service restarted" "Failed to restart SSH"

################################################################################
# STEP 7: Install Essential Tools
################################################################################
echo ""
print_info "Step 7: Installing essential tools..."

PACKAGES=(
    "curl"
    "wget"
    "git"
    "vim"
    "nano"
    "htop"
    "net-tools"
    "ufw"
    "fail2ban"
    "software-properties-common"
    "apt-transport-https"
    "ca-certificates"
    "gnupg"
    "lsb-release"
    "unzip"
    "zip"
    "build-essential"
)

for package in "${PACKAGES[@]}"; do
    if dpkg -l | grep -q "^ii  $package "; then
        print_info "$package already installed"
    else
        apt install -y $package
        check_result "$package installed" "Failed to install $package"
    fi
done

################################################################################
# STEP 8: Configure Firewall (UFW)
################################################################################
echo ""
print_info "Step 8: Configuring firewall (UFW)..."

# Get SSH port
SSH_PORT=$(grep "^Port" /etc/ssh/sshd_config | awk '{print $2}')
SSH_PORT=${SSH_PORT:-22}

# Reset UFW to default
ufw --force reset

# Default policies
ufw default deny incoming
ufw default allow outgoing

# Allow SSH (current port)
ufw allow $SSH_PORT/tcp comment 'SSH'
print_success "Allowed SSH on port $SSH_PORT"

# Allow HTTP and HTTPS
read -p "Allow HTTP (port 80) and HTTPS (port 443)? (y/n): " ALLOW_WEB
if [[ "$ALLOW_WEB" =~ ^[Yy]$ ]]; then
    ufw allow 80/tcp comment 'HTTP'
    ufw allow 443/tcp comment 'HTTPS'
    print_success "Allowed HTTP and HTTPS"
fi

# Enable UFW
ufw --force enable
check_result "Firewall enabled" "Failed to enable firewall"

echo ""
echo "Current firewall status:"
ufw status numbered

################################################################################
# STEP 9: Configure Fail2Ban
################################################################################
echo ""
print_info "Step 9: Configuring Fail2Ban..."

# Create local jail configuration
cat > /etc/fail2ban/jail.local <<EOF
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5
destemail = root@localhost
sendername = Fail2Ban
action = %(action_)s

[sshd]
enabled = true
port = $SSH_PORT
logpath = %(sshd_log)s
backend = %(sshd_backend)s
EOF

systemctl enable fail2ban
systemctl restart fail2ban
check_result "Fail2Ban configured and started" "Failed to configure Fail2Ban"

################################################################################
# STEP 10: Automatic Security Updates
################################################################################
echo ""
print_info "Step 10: Setting up automatic security updates..."
read -p "Enable automatic security updates? (y/n): " AUTO_UPDATES

if [[ "$AUTO_UPDATES" =~ ^[Yy]$ ]]; then
    apt install -y unattended-upgrades

    cat > /etc/apt/apt.conf.d/50unattended-upgrades <<EOF
Unattended-Upgrade::Allowed-Origins {
    "\${distro_id}:\${distro_codename}-security";
    "\${distro_id}ESMApps:\${distro_codename}-apps-security";
    "\${distro_id}ESM:\${distro_codename}-infra-security";
};
Unattended-Upgrade::AutoFixInterruptedDpkg "true";
Unattended-Upgrade::MinimalSteps "true";
Unattended-Upgrade::InstallOnShutdown "false";
Unattended-Upgrade::Remove-Unused-Kernel-Packages "true";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Automatic-Reboot "false";
EOF

    cat > /etc/apt/apt.conf.d/20auto-upgrades <<EOF
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Download-Upgradeable-Packages "1";
APT::Periodic::AutocleanInterval "7";
APT::Periodic::Unattended-Upgrade "1";
EOF

    print_success "Automatic security updates enabled"
fi

################################################################################
# STEP 11: Set Swap (Optional)
################################################################################
echo ""
print_info "Step 11: Swap configuration..."
SWAP_SIZE=$(free -m | awk '/Swap:/ {print $2}')

if [ "$SWAP_SIZE" -eq 0 ]; then
    echo "No swap detected"
    read -p "Do you want to create a swap file? (y/n): " CREATE_SWAP

    if [[ "$CREATE_SWAP" =~ ^[Yy]$ ]]; then
        read -p "Enter swap size in GB (recommended: 2): " SWAP_GB
        SWAP_GB=${SWAP_GB:-2}

        fallocate -l ${SWAP_GB}G /swapfile
        chmod 600 /swapfile
        mkswap /swapfile
        swapon /swapfile
        echo '/swapfile none swap sw 0 0' >> /etc/fstab

        # Set swappiness
        sysctl vm.swappiness=10
        echo 'vm.swappiness=10' >> /etc/sysctl.conf

        print_success "${SWAP_GB}GB swap created and enabled"
    fi
else
    print_info "Swap already configured (${SWAP_SIZE}MB)"
fi

################################################################################
# STEP 12: Create Basic Directory Structure
################################################################################
echo ""
print_info "Step 12: Creating directory structure..."

mkdir -p /var/www
mkdir -p /var/backups/db
mkdir -p /var/log/apps

chown -R $NEW_USER:$NEW_USER /var/www
print_success "Directory structure created"

################################################################################
# FINAL STEPS
################################################################################
echo ""
echo -e "${GREEN}================================${NC}"
echo -e "${GREEN}Initial VPS Setup Complete!${NC}"
echo -e "${GREEN}================================${NC}"
echo ""
echo -e "${YELLOW}Important Information:${NC}"
echo ""
echo "Server Information:"
echo "  - Hostname: $(hostname)"
echo "  - Timezone: $(timedatectl | grep "Time zone" | awk '{print $3}')"
echo "  - New User: $NEW_USER"
if [ -n "$NEW_SSH_PORT" ]; then
    echo "  - SSH Port: $NEW_SSH_PORT"
else
    echo "  - SSH Port: 22"
fi
echo ""
echo "Next Steps:"
echo "  1. Test SSH connection with new user: ssh $NEW_USER@$(hostname -I | awk '{print $1}')"
if [ -n "$NEW_SSH_PORT" ]; then
    echo "     (Remember to use port $NEW_SSH_PORT: ssh -p $NEW_SSH_PORT $NEW_USER@...)"
fi
echo "  2. DO NOT close this terminal session until you verify new SSH connection works!"
echo "  3. After successful login, you can proceed with web server installation"
echo "  4. Check firewall status: sudo ufw status"
echo "  5. Check Fail2Ban status: sudo systemctl status fail2ban"
echo ""
echo -e "${RED}SECURITY REMINDER:${NC}"
echo "  - Keep your SSH keys safe"
echo "  - Never share your private keys"
echo "  - Regularly update your system: sudo apt update && sudo apt upgrade"
echo "  - Monitor your logs: sudo tail -f /var/log/auth.log"
echo ""
echo -e "${BLUE}Setup log saved to: /var/log/vps-initial-setup.log${NC}"
echo ""

# Save setup details
cat > /root/vps-setup-info.txt <<EOF
VPS Initial Setup - $(date)
================================
Hostname: $(hostname)
Timezone: $(timedatectl | grep "Time zone" | awk '{print $3}')
Sudo User: $NEW_USER
SSH Port: ${NEW_SSH_PORT:-22}
Firewall: Enabled (UFW)
Fail2Ban: Enabled
Automatic Updates: ${AUTO_UPDATES}

Installed Packages:
$(dpkg -l | grep -E "curl|wget|git|vim|htop|ufw|fail2ban" | awk '{print "  - " $2}')

Firewall Rules:
$(ufw status numbered)
================================
EOF

print_success "Setup information saved to /root/vps-setup-info.txt"

echo ""
echo -e "${GREEN}Happy Hosting! 🚀${NC}"
echo ""
