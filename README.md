# Vaultwarden Password Manager

A production-ready, self-hosted Vaultwarden (Bitwarden-compatible) password manager deployment with Nginx reverse proxy, automated backups, and metrics monitoring.

## 📋 Table of Contents

- [Features](#features)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Configuration](#configuration)
- [Services](#services)
- [Security](#security)
- [Backup & Restore](#backup--restore)
- [Monitoring](#monitoring)
- [Troubleshooting](#troubleshooting)
- [Maintenance](#maintenance)
- [License](#license)

## ✨ Features

- 🔐 **Self-hosted Password Manager** - Full Bitwarden-compatible server
- 🌐 **Nginx Reverse Proxy** - SSL/TLS termination with HTTP/2 support
- 💾 **Automated Backups** - Daily backups with 30-day retention
- 📊 **Metrics Monitoring** - Prometheus-compatible metrics endpoint
- 🔒 **Security Hardened** - Argon2id password hashing, SSL/TLS encryption
- 🐳 **Docker Compose** - Easy deployment and management
- 🔄 **Auto-restart** - Automatic service recovery
- 📝 **Comprehensive Logging** - Centralized log management

## 🏗️ Architecture

```
Internet
    ↓
Nginx (443) ← SSL/TLS
    ├─→ /metrics → Vaultwarden Metrics (protected)
    └─→ /* → Vaultwarden (80)
                ↓
        Daily Backup (Alpine)
```

### Services

1. **Nginx** - Reverse proxy with SSL termination
2. **Vaultwarden** - Password manager server
3. **Backup** - Automated daily backup service

## 📦 Prerequisites

- Docker Engine 20.10+
- Docker Compose 2.0+
- SSL/TLS certificates (self-signed or from CA)
- 2GB RAM minimum
- 10GB disk space minimum

## 🚀 Quick Start

### 1. Clone the Repository

```bash
git clone <repository-url>
cd SimplePassManager
```

### 2. Prepare SSL Certificates

Place your SSL certificates in the `certs/` directory:

```bash
mkdir -p certs
# Copy your certificates
cp /path/to/your/certificate.crt certs/public.crt
cp /path/to/your/private.key certs/private.key
chmod 600 certs/private.key
```

For testing, generate self-signed certificates:

```bash
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout certs/private.key \
  -out certs/public.crt \
  -subj "/CN=domain.example.com"
```

### 3. Configure Environment

Copy and edit the environment file:

```bash
cp .env.example .env
nano .env
```

**Required changes:**
- `VAULT_DOMAIN` - Your domain (e.g., https://vault.example.com)
- `ADMIN_TOKEN` - Generate with: `openssl rand -base64 48`
- `METRIC_PASS` - Password for metrics endpoint

### 4. Update Configuration Files

Edit `configs/config.json`:
- Set `domain` to your domain
- Set `org_creation_users` to your email
- Update `admin_token` (same as ADMIN_TOKEN in .env)

Edit `nginx/vaultwarden.conf`:
- Replace `domain.example.com` with your actual domain

### 5. Generate Metrics Password

```bash
cd scripts
./generate-htpasswd.sh
mv htpasswd ../nginx/
cd ..
```

### 6. Start Services

```bash
docker-compose up -d
```

### 7. Verify Services

```bash
# Check all services are running
docker-compose ps

# Check logs
docker-compose logs -f
```

### 8. Access Vaultwarden

- **Web Interface**: https://your-domain.com
- **Admin Panel**: https://your-domain.com/admin
- **Metrics**: https://your-domain.com/metrics (requires authentication)

## ⚙️ Configuration

### Environment Variables (.env)

| Variable | Description | Default |
|----------|-------------|---------|
| `VAULT_DOMAIN` | Your Vaultwarden domain | https://dpm.asax.ir |
| `SIGNUPS_ALLOWED` | Allow new user signups | true |
| `INVITATIONS_ALLOWED` | Allow user invitations | true |
| `WEBSOCKET_ENABLED` | Enable WebSocket support | false |
| `ADMIN_TOKEN` | Admin panel access token | (required) |
| `ENABLE_METRICS` | Enable metrics endpoint | true |
| `METRIC_USER` | Metrics username | metrics |
| `METRIC_PASS` | Metrics password | (required) |
| `TZ` | Timezone | Asia/Tehran |

### Vaultwarden Configuration (configs/config.json)

Key settings:

```json
{
  "domain": "https://your-domain.com",
  "signups_allowed": true,
  "invitations_allowed": true,
  "password_iterations": 600000,
  "admin_token": "your-admin-token",
  "disable_icon_download": true,
  "trash_auto_delete_days": 30
}
```

### Nginx Configuration

The Nginx configuration includes:
- HTTP to HTTPS redirect
- SSL/TLS with modern protocols (TLSv1.2, TLSv1.3)
- Security headers (HSTS, X-Content-Type-Options)
- WebSocket support for notifications
- Metrics endpoint with authentication

## 🔐 Security

### Password Security

- **Argon2id hashing** with 600,000 iterations
- **Admin token** required for admin panel access
- **Metrics authentication** via htpasswd

### SSL/TLS

- TLS 1.2 and 1.3 only
- HSTS enabled (max-age: 1 year)
- Strong cipher suites

### Network Security

- Internal Docker network isolation
- No direct container exposure
- All traffic through Nginx reverse proxy

### Best Practices

1. **Change default passwords** in `.env`
2. **Use strong admin token** (48+ characters)
3. **Keep certificates updated**
4. **Regular backups** (automated daily)
5. **Monitor logs** for suspicious activity
6. **Update images** regularly

## 💾 Backup & Restore

### Automated Backups

Backups run automatically every day at midnight:

- **Location**: `./backup/`
- **Format**: `vw-YYYY-MM-DD.tar.gz`
- **Retention**: 30 days (automatic cleanup)
- **Contents**: Complete Vaultwarden data directory

### Manual Backup

```bash
# Create immediate backup
docker exec vaultwarden-backup tar czf /backup/vw-manual-$(date +%F).tar.gz /data

# Copy backup to safe location
cp backup/vw-manual-2024-12-16.tar.gz /path/to/safe/location/
```

### Restore from Backup

```bash
# 1. Stop Vaultwarden
docker-compose stop vaultwarden

# 2. Backup current data (optional)
mv data data.old

# 3. Extract backup
mkdir -p data
tar xzf backup/vw-2024-12-16.tar.gz -C ./
mv data/data/* data/
rmdir data/data

# 4. Start Vaultwarden
docker-compose start vaultwarden
```

### Off-site Backup

For production, copy backups to off-site storage:

```bash
# Example: rsync to remote server
rsync -avz backup/ user@backup-server:/backups/vaultwarden/

# Example: upload to cloud storage
rclone copy backup/ remote:vaultwarden-backups/
```

## 📊 Monitoring

### Metrics Endpoint

Access Prometheus-compatible metrics:

```bash
# Using curl
curl -u metrics:your-password https://your-domain.com/metrics

# Using wget
wget --user=metrics --password=your-password https://your-domain.com/metrics
```

### Available Metrics

- Active users
- Database statistics
- Request counts
- Response times
- Error rates

### Logs

View service logs:

```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f vaultwarden
docker-compose logs -f nginx

# Last 100 lines
docker-compose logs --tail=100 vaultwarden

# Log files location
./logs/vaultwarden/vaultwarden.log
./logs/nginx/vaultwarden.access.log
./logs/nginx/vaultwarden.error.log
```

### Health Checks

Check service health:

```bash
# Service status
docker-compose ps

# Vaultwarden health
curl -k https://your-domain.com/alive

# Nginx status
docker exec nginx nginx -t
```

## 🔧 Troubleshooting

### Vaultwarden Won't Start

```bash
# Check logs
docker-compose logs vaultwarden

# Verify config.json syntax
cat configs/config.json | jq .

# Check permissions
ls -la data/
```

### SSL Certificate Errors

```bash
# Verify certificate
openssl x509 -in certs/public.crt -text -noout

# Check certificate expiry
openssl x509 -in certs/public.crt -noout -dates

# Test Nginx config
docker exec nginx nginx -t
```

### Cannot Access Admin Panel

1. Verify `ADMIN_TOKEN` in `.env` matches `admin_token` in `config.json`
2. Generate new token: `openssl rand -base64 48`
3. Restart Vaultwarden: `docker-compose restart vaultwarden`

### Metrics Not Working

```bash
# Regenerate htpasswd
cd scripts
./generate-htpasswd.sh
mv htpasswd ../nginx/
docker-compose restart nginx
```

### Backup Not Running

```bash
# Check backup container
docker-compose logs vaultwarden_backup

# Verify backup directory permissions
ls -la backup/

# Manual backup test
docker exec vaultwarden-backup tar czf /backup/test.tar.gz /data
```

### High Memory Usage

```bash
# Check container stats
docker stats

# Restart services
docker-compose restart

# Check for memory leaks in logs
docker-compose logs vaultwarden | grep -i memory
```

## 🔄 Maintenance

### Update Services

```bash
# Pull latest images
docker-compose pull

# Restart with new images
docker-compose up -d

# Remove old images
docker image prune -a
```

### Update Vaultwarden

```bash
# Backup first!
docker exec vaultwarden-backup tar czf /backup/pre-update-$(date +%F).tar.gz /data

# Update image version in .env or docker-compose.yaml
# IMAGE_VAULT=vaultwarden/server:1.35.0-alpine

# Pull and restart
docker-compose pull vaultwarden
docker-compose up -d vaultwarden

# Check logs
docker-compose logs -f vaultwarden
```

### Rotate SSL Certificates

```bash
# Backup old certificates
cp certs/public.crt certs/public.crt.old
cp certs/private.key certs/private.key.old

# Copy new certificates
cp /path/to/new/certificate.crt certs/public.crt
cp /path/to/new/private.key certs/private.key
chmod 600 certs/private.key

# Reload Nginx
docker-compose exec nginx nginx -s reload
```

### Clean Up Old Backups

```bash
# Remove backups older than 60 days
find backup/ -name "vw-*.tar.gz" -mtime +60 -delete

# Keep only last 10 backups
ls -t backup/vw-*.tar.gz | tail -n +11 | xargs rm -f
```

### Database Maintenance

```bash
# Access Vaultwarden container
docker exec -it vaultwarden sh

# SQLite database location
cd /data

# Check database integrity
sqlite3 db.sqlite3 "PRAGMA integrity_check;"

# Vacuum database (optimize)
sqlite3 db.sqlite3 "VACUUM;"
```

## 📁 File Structure

```
SimplePassManager/
├── docker-compose.yaml       # Main compose file
├── .env                       # Environment variables (gitignored)
├── .gitignore                # Git ignore rules
├── README.md                 # This file
├── configs/
│   └── config.json           # Vaultwarden configuration
├── nginx/
│   ├── vaultwarden.conf      # Nginx configuration
│   └── htpasswd              # Metrics authentication (gitignored)
├── certs/                    # SSL certificates (gitignored)
│   ├── public.crt
│   ├── private.key
│   └── public.der
├── data/                     # Vaultwarden data (gitignored)
├── backup/                   # Backup storage (gitignored)
├── logs/                     # Application logs (gitignored)
│   ├── nginx/
│   └── vaultwarden/
└── scripts/
    └── generate-htpasswd.sh  # Generate metrics password
```

## 🔗 Useful Commands

```bash
# Start all services
docker-compose up -d

# Stop all services
docker-compose down

# Restart a service
docker-compose restart vaultwarden

# View logs
docker-compose logs -f

# Check service status
docker-compose ps

# Execute command in container
docker exec -it vaultwarden sh

# Remove all containers and volumes (DANGER!)
docker-compose down -v

# Update and restart
docker-compose pull && docker-compose up -d
```

## 🌐 Client Applications

Access your Vaultwarden server using official Bitwarden clients:

- **Web Vault**: https://your-domain.com
- **Browser Extensions**: Chrome, Firefox, Edge, Safari
- **Desktop Apps**: Windows, macOS, Linux
- **Mobile Apps**: iOS, Android
- **CLI**: Bitwarden CLI tool

Configure clients to use your self-hosted server:
1. Open Bitwarden app
2. Go to Settings
3. Set "Server URL" to: https://your-domain.com

## 📚 Additional Resources

- [Vaultwarden Wiki](https://github.com/dani-garcia/vaultwarden/wiki)
- [Bitwarden Help Center](https://bitwarden.com/help/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [Nginx Documentation](https://nginx.org/en/docs/)

## 🤝 Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## 📄 License

This project configuration is provided as-is for self-hosting purposes.

## ⚠️ Disclaimer

This is a self-hosted solution. You are responsible for:
- Security of your deployment
- Regular backups
- Keeping software updated
- Compliance with applicable laws and regulations

## 🆘 Support

For issues and questions:
- Check the [Troubleshooting](#troubleshooting) section
- Review logs: `docker-compose logs -f`
- Vaultwarden: https://github.com/dani-garcia/vaultwarden/discussions
- Bitwarden: https://community.bitwarden.com/

---

**Made with ❤️ for secure password management**
