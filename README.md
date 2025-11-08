# VPS Setup Learning Plan
Complete guide to master VPS setup for hosting Laravel & Go applications

## 🎯 Learning Objectives
- Understand VPS fundamentals and Linux server management
- Configure secure production-ready servers
- Deploy Laravel and Go applications
- Implement CI/CD pipelines
- Master monitoring and maintenance

## 📚 Learning Path

### Phase 1: Linux Fundamentals (Week 1-2)
**Goal:** Master essential Linux commands and system administration

#### 1.1 Basic Commands
- [ ] File operations (ls, cd, pwd, mkdir, rm, cp, mv)
- [ ] File permissions (chmod, chown, umask)
- [ ] Text manipulation (cat, grep, sed, awk, nano, vim)
- [ ] Process management (ps, top, htop, kill, systemctl)
- [ ] User management (useradd, usermod, passwd, sudo)

#### 1.2 System Administration
- [ ] Package management (apt, dpkg)
- [ ] System monitoring (df, du, free, vmstat, iostat)
- [ ] Networking basics (ping, netstat, ss, ip, curl)
- [ ] Logs management (journalctl, /var/log/)
- [ ] Cron jobs and scheduling

**Practice:**
- [ ] Create practice scripts in `01-linux-basics/`
- [ ] Document common commands in cheatsheet

---

### Phase 2: VPS Setup & Security (Week 2-3)
**Goal:** Configure a secure, production-ready VPS

#### 2.1 Initial Server Setup
- [ ] Choose VPS provider (DigitalOcean, Linode, Vultr, AWS EC2)
- [ ] Create Ubuntu 22.04 LTS server
- [ ] SSH key generation and configuration
- [ ] Initial login and root setup
- [ ] Create sudo user (non-root)
- [ ] Configure SSH config file

#### 2.2 Security Hardening
- [ ] Disable root login
- [ ] Change default SSH port
- [ ] Configure UFW firewall
  - Allow SSH, HTTP (80), HTTPS (443)
- [ ] Install and configure Fail2Ban
- [ ] Set up automatic security updates
- [ ] Configure logwatch/logrotate
- [ ] Implement SSH two-factor authentication (optional)

#### 2.3 Essential Tools Installation
- [ ] Git
- [ ] Build essentials (gcc, make)
- [ ] Curl, wget
- [ ] Certbot (Let's Encrypt SSL)
- [ ] Monitoring tools (htop, iotop, nethogs)

**Practice:**
- [ ] Setup script in `02-vps-setup/initial-setup.sh`
- [ ] Security checklist document
- [ ] Firewall configuration examples

---

### Phase 3: Web Server Setup (Week 3-4)
**Goal:** Install and configure web servers for Laravel and Go

#### 3.1 Nginx Installation & Configuration
- [ ] Install Nginx
- [ ] Understand Nginx architecture
- [ ] Configure virtual hosts (server blocks)
- [ ] Set up reverse proxy
- [ ] Configure SSL/TLS with Let's Encrypt
- [ ] Optimize Nginx (gzip, caching, rate limiting)
- [ ] Configure for Laravel (PHP-FPM)
- [ ] Configure for Go applications

#### 3.2 Alternative: Apache Setup
- [ ] Install Apache2 (optional, for comparison)
- [ ] Configure virtual hosts
- [ ] Enable/disable modules
- [ ] .htaccess configuration

**Practice:**
- [ ] Sample Nginx configs in `03-web-server/nginx/`
- [ ] SSL setup guide
- [ ] Performance tuning notes

---

### Phase 4: Database Setup (Week 4)
**Goal:** Install and secure database servers

#### 4.1 MySQL/MariaDB
- [ ] Installation
- [ ] mysql_secure_installation
- [ ] Create databases and users
- [ ] Grant privileges
- [ ] Configure for remote access (if needed)
- [ ] Backup strategies (mysqldump, automysqlbackup)
- [ ] Performance tuning (my.cnf)

#### 4.2 PostgreSQL
- [ ] Installation
- [ ] Basic configuration
- [ ] User and database management
- [ ] Backup strategies

#### 4.3 Redis (Caching)
- [ ] Installation
- [ ] Configuration
- [ ] Use with Laravel queue
- [ ] Security setup (requirepass)

**Practice:**
- [ ] Database setup scripts in `04-database/`
- [ ] Backup automation scripts
- [ ] Connection examples

---

### Phase 5: Laravel Application Deployment (Week 5)
**Goal:** Deploy production-ready Laravel applications

#### 5.1 PHP Environment Setup
- [ ] Install PHP 8.1+ and extensions
  - php-fpm, php-mysql, php-mbstring, php-xml, php-curl
  - php-zip, php-gd, php-redis, php-bcmath
- [ ] Configure PHP-FPM pools
- [ ] PHP.ini optimization
- [ ] Install Composer globally

#### 5.2 Laravel Deployment Process
- [ ] Clone repository
- [ ] Set up .env file
- [ ] Install dependencies (composer install --optimize-autoloader --no-dev)
- [ ] Generate application key
- [ ] Run migrations
- [ ] Configure storage and cache permissions
- [ ] Set up Laravel queue worker (systemd)
- [ ] Configure Laravel scheduler (cron)
- [ ] Optimize for production
  - php artisan config:cache
  - php artisan route:cache
  - php artisan view:cache

#### 5.3 Laravel-Specific Configurations
- [ ] Nginx server block for Laravel
- [ ] Queue worker systemd service
- [ ] Horizon setup (if using)
- [ ] Log management
- [ ] Session and cache drivers

**Practice:**
- [ ] Deployment scripts in `05-laravel-deployment/`
- [ ] Sample Laravel Nginx config
- [ ] Queue worker service file
- [ ] Deployment checklist

---

### Phase 6: Go Application Deployment (Week 6)
**Goal:** Deploy production-ready Go applications

#### 6.1 Go Environment Setup
- [ ] Install Go (latest stable version)
- [ ] Configure GOPATH and GOROOT
- [ ] Understand Go workspace structure

#### 6.2 Go Deployment Process
- [ ] Build Go binary for production
  - Cross-compilation for Linux
  - CGO_ENABLED=0 for static binaries
- [ ] Deploy binary to VPS
- [ ] Create systemd service for Go app
- [ ] Configure as background service
- [ ] Auto-restart on failure

#### 6.3 Go with Nginx
- [ ] Reverse proxy configuration
- [ ] WebSocket support (if needed)
- [ ] Load balancing multiple instances
- [ ] SSL termination

**Practice:**
- [ ] Sample Go apps in `06-go-deployment/sample-apps/`
- [ ] Systemd service templates
- [ ] Nginx reverse proxy configs
- [ ] Build and deploy scripts

---

### Phase 7: Domain & DNS Configuration (Week 6)
**Goal:** Connect domains to your applications

#### 7.1 DNS Basics
- [ ] Understand DNS records (A, AAAA, CNAME, MX, TXT)
- [ ] Configure DNS at registrar/Cloudflare
- [ ] Point domain to VPS IP
- [ ] Subdomain configuration

#### 7.2 SSL Certificates
- [ ] Install Certbot
- [ ] Obtain Let's Encrypt certificates
- [ ] Auto-renewal setup
- [ ] Wildcard certificates (optional)
- [ ] SSL labs testing

**Practice:**
- [ ] DNS configuration guide in `07-domain-dns/`
- [ ] SSL setup automation script

---

### Phase 8: CI/CD Pipeline (Week 7)
**Goal:** Automate deployment process

#### 8.1 Git-based Deployment
- [ ] Set up Git hooks
- [ ] Post-receive hook for auto-deployment
- [ ] Deploy keys configuration

#### 8.2 GitHub Actions
- [ ] Create deployment workflows
- [ ] Laravel deployment action
- [ ] Go deployment action
- [ ] Secrets management
- [ ] Rollback strategies

#### 8.3 Alternative CI/CD Tools
- [ ] GitLab CI/CD (optional)
- [ ] Jenkins (optional)
- [ ] Deployer PHP (for Laravel)

**Practice:**
- [ ] CI/CD workflows in `08-cicd/`
- [ ] GitHub Actions examples
- [ ] Deployment scripts

---

### Phase 9: Monitoring & Logging (Week 8)
**Goal:** Monitor application health and performance

#### 9.1 Server Monitoring
- [ ] Install Netdata (real-time monitoring)
- [ ] Set up Prometheus + Grafana (optional)
- [ ] Configure alerts (email/Slack/Telegram)
- [ ] Disk space monitoring
- [ ] CPU and memory alerts

#### 9.2 Application Monitoring
- [ ] Laravel Telescope (development)
- [ ] Log aggregation (Papertrail, Loggly)
- [ ] Error tracking (Sentry)
- [ ] Uptime monitoring (UptimeRobot, Pingdom)

#### 9.3 Log Management
- [ ] Centralized logging setup
- [ ] Log rotation configuration
- [ ] Laravel log channels
- [ ] Go structured logging

**Practice:**
- [ ] Monitoring setup guides in `09-monitoring/`
- [ ] Alert configuration examples
- [ ] Log parsing scripts

---

### Phase 10: Backup & Disaster Recovery (Week 8)
**Goal:** Implement robust backup strategies

#### 10.1 Database Backups
- [ ] Automated MySQL/PostgreSQL backups
- [ ] Backup scripts with compression
- [ ] Off-site backup storage (S3, Backblaze)
- [ ] Backup verification
- [ ] Restore procedures

#### 10.2 Application Backups
- [ ] Full server snapshots
- [ ] Application file backups
- [ ] .env and configuration backups
- [ ] Automated backup scheduling

#### 10.3 Disaster Recovery Plan
- [ ] Document recovery procedures
- [ ] Test restore process
- [ ] RTO and RPO definitions

**Practice:**
- [ ] Backup scripts in `10-backup/`
- [ ] Restore testing documentation
- [ ] Disaster recovery checklist

---

### Phase 11: Advanced Topics (Ongoing)
**Goal:** Master advanced VPS management

#### 11.1 Performance Optimization
- [ ] Nginx caching (FastCGI cache, microcache)
- [ ] PHP-FPM tuning
- [ ] MySQL/PostgreSQL optimization
- [ ] Redis optimization
- [ ] CDN integration (Cloudflare)
- [ ] Application profiling

#### 11.2 Scaling
- [ ] Horizontal vs vertical scaling
- [ ] Load balancing with Nginx
- [ ] Database replication
- [ ] Redis clustering
- [ ] Multi-server setup

#### 11.3 Containerization
- [ ] Docker basics
- [ ] Docker Compose
- [ ] Containerize Laravel app
- [ ] Containerize Go app
- [ ] Docker in production

#### 11.4 Orchestration
- [ ] Kubernetes basics (optional)
- [ ] Docker Swarm (optional)
- [ ] Managed container services

**Practice:**
- [ ] Optimization configs in `11-advanced/`
- [ ] Docker examples
- [ ] Load balancing setups

---

## 🛠️ Practical Projects

### Project 1: Simple Blog (Laravel)
Deploy a Laravel blog application with:
- MySQL database
- File uploads
- Queue jobs for email notifications
- SSL enabled
- Custom domain

### Project 2: REST API (Go)
Deploy a Go REST API with:
- PostgreSQL database
- JWT authentication
- Redis caching
- Nginx reverse proxy
- Rate limiting

### Project 3: Full Stack Application
Deploy both Laravel (backend) and Go (microservice) on same VPS:
- Laravel handles main app
- Go handles specific high-performance tasks
- Shared database
- Shared Redis
- Subdomain routing

---

## 📋 Weekly Schedule

| Week | Focus Area | Key Deliverables |
|------|-----------|------------------|
| 1-2 | Linux Fundamentals | Command cheatsheet, practice scripts |
| 2-3 | VPS Setup & Security | Secure server, documentation |
| 3-4 | Web Server Setup | Nginx configs, SSL setup |
| 4 | Database Setup | Database scripts, backup automation |
| 5 | Laravel Deployment | Live Laravel app |
| 6 | Go Deployment & DNS | Live Go app, domain setup |
| 7 | CI/CD Pipeline | Automated deployment |
| 8 | Monitoring & Backup | Monitoring dashboard, backup system |

---

## 🎓 Resources

### Online Platforms
- **DigitalOcean Tutorials**: Excellent step-by-step guides
- **Linode Docs**: Comprehensive server documentation
- **Laravel Deployment**: Laravel.com/docs/deployment
- **Go Deployment**: golang.org/doc/

### Books
- "The Linux Command Line" by William Shotts
- "UNIX and Linux System Administration Handbook"
- "High Performance MySQL"

### YouTube Channels
- Traversy Media (DevOps)
- LearnLinuxTV
- TechWorld with Nana

### Communities
- r/selfhosted
- r/laravel
- r/golang
- DigitalOcean Community

---

## ✅ Success Criteria

By the end of this learning plan, you should be able to:
- [ ] Set up a secure VPS from scratch
- [ ] Deploy Laravel applications with zero-downtime
- [ ] Deploy Go applications as services
- [ ] Configure SSL certificates automatically
- [ ] Implement CI/CD pipelines
- [ ] Monitor application health
- [ ] Perform backups and restores
- [ ] Debug production issues
- [ ] Scale applications as needed

---

## 🚀 Getting Started

1. **Setup Local Practice Environment**
   ```bash
   # Install VirtualBox and Vagrant for local testing
   # Or use Docker for isolated environments
   ```

2. **Choose VPS Provider**
   - Start with DigitalOcean ($5/month droplet)
   - Or use free tier: AWS EC2, Google Cloud, Oracle Cloud

3. **Create Learning Journal**
   - Document everything you learn
   - Keep notes of errors and solutions
   - Build your own knowledge base

4. **Start with Phase 1**
   - Don't skip fundamentals
   - Practice each command
   - Build muscle memory

---

## 📝 Next Steps

1. Create project structure
2. Start with Linux fundamentals
3. Get a VPS (even $5/month droplet is fine)
4. Practice each phase hands-on
5. Deploy real applications
6. Document your journey

---

## 💡 Tips for Success

- **Practice Daily**: Even 30 minutes helps
- **Break Things**: Learn from failures
- **Document Everything**: Your future self will thank you
- **Use Version Control**: Keep all configs in Git
- **Security First**: Never skip security steps
- **Automate Early**: Write scripts to automate repetitive tasks
- **Test Locally First**: Use Vagrant/Docker before touching production
- **Join Communities**: Ask questions, help others

---

## 🗂️ Project Structure

```
learn_local_vps/
├── README.md (this file)
├── 01-linux-basics/
│   ├── commands-cheatsheet.md
│   ├── practice-scripts/
│   └── exercises/
├── 02-vps-setup/
│   ├── initial-setup.sh
│   ├── security-hardening.sh
│   └── firewall-rules.sh
├── 03-web-server/
│   ├── nginx/
│   ├── apache/
│   └── ssl-setup/
├── 04-database/
│   ├── mysql-setup.sh
│   ├── postgresql-setup.sh
│   └── backup-scripts/
├── 05-laravel-deployment/
│   ├── deploy.sh
│   ├── nginx-config/
│   ├── systemd-services/
│   └── optimization/
├── 06-go-deployment/
│   ├── sample-apps/
│   ├── systemd-services/
│   └── nginx-config/
├── 07-domain-dns/
│   └── ssl-automation/
├── 08-cicd/
│   ├── github-actions/
│   └── deployment-scripts/
├── 09-monitoring/
│   ├── setup-guides/
│   └── alert-configs/
├── 10-backup/
│   ├── backup-scripts/
│   └── restore-procedures/
└── 11-advanced/
    ├── performance/
    ├── scaling/
    └── docker/
```

---

**Remember:** The goal is not just to learn, but to build muscle memory and confidence in managing production servers. Take your time, practice each concept, and don't rush through the phases.

Happy Learning! 🎉