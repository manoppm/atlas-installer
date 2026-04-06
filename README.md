# ATLAS Installer - Production Ready Installation System

Complete, automated installation system for deploying ATLAS trading platform on Ubuntu/Debian systems.

## Features

- ✅ Automated dependency installation
- ✅ PostgreSQL database setup with migrations
- ✅ Redis cache configuration
- ✅ Python 3.12 virtual environment
- ✅ Systemd service management
- ✅ Nginx reverse proxy
- ✅ Pre-flight system validation
- ✅ Comprehensive logging
- ✅ LXD container support for testing
- ✅ Rollback capability

## System Requirements

- Ubuntu 22.04+ or Debian 11+
- Minimum 8GB RAM
- Minimum 50GB disk space in `/opt`
- Internet connectivity
- Root/sudo access

## Quick Start

### Direct Installation

```bash
# Download and run installer
curl -fsSL https://raw.githubusercontent.com/anomalyco/atlas-installer/main/install_atlas.sh | sudo bash

# Or with options
sudo ./install_atlas.sh --prod
```

### LXD Container Testing

```bash
# Create test container
lxc launch ubuntu:22.04 atlas-test -p atlas-test

# Install ATLAS inside container
lxc exec atlas-test -- bash -c "curl -fsSL https://raw.githubusercontent.com/anomalyco/atlas-installer/main/install_atlas.sh | sudo bash"

# Access container
lxc exec atlas-test -- bash

# Check logs
lxc exec atlas-test -- tail -f /var/log/atlas/install.log

# Clean up
lxc delete -f atlas-test
```

## Installation Modes

### Production Mode (default)
```bash
sudo ./install_atlas.sh --prod
```
- Full optimization
- Strict security settings
- Performance tuning

### Development Mode
```bash
sudo ./install_atlas.sh --dev
```
- Debug logging enabled
- Looser security for development
- Development tools included

## What Gets Installed

### System Services
- PostgreSQL 18+ (database)
- Redis 7+ (cache/messaging)
- Nginx (reverse proxy)
- Supervisor (process management)

### Python Environment
- Python 3.12 virtual environment in `/opt/atlas/venv`
- All dependencies from requirements.txt

### ATLAS Components
- Core trading engine
- Research engine
- API gateway
- Database with schema migrations

### Directory Structure
```
/opt/atlas/
├── core/                 # Core modules
├── atlas/               # Main package
├── api/                 # REST API
├── data/                # Data storage
├── logs/                # Application logs
├── backups/             # Backup directory
├── configs/             # Configuration files
└── venv/                # Python virtual environment

/var/log/atlas/
└── install.log          # Installation log
```

## Verification After Installation

```bash
# Check services
sudo systemctl status atlas-api
sudo systemctl status atlas-research

# Check logs
tail -f /var/log/atlas/install.log
journalctl -u atlas-api -f

# Test API
curl http://localhost/api/status

# Connect to database
sudo -u atlas_user psql -d atlas
```

## Troubleshooting

### Installation Failed

1. Check log file:
   ```bash
   tail -f /var/log/atlas/install.log
   ```

2. For LXD container:
   ```bash
   lxc delete -f atlas-test  # Clean up
   lxc launch ubuntu:22.04 atlas-test -p atlas-test  # Retry
   ```

### Services Not Starting

```bash
# Check service status
systemctl status atlas-api

# Check for errors
journalctl -u atlas-api -n 50 --no-pager

# Restart service
sudo systemctl restart atlas-api
```

### Database Issues

```bash
# Connect as postgres user
sudo -u postgres psql -d atlas

# Check database
\dt  # List tables
\l   # List databases
```

## Configuration

### Environment Variables

Edit `/opt/atlas/configs/.env`:

```bash
ENVIRONMENT=production
DATABASE_URL=postgresql://atlas_user:password@localhost:5432/atlas
REDIS_URL=redis://localhost:6379
API_PORT=8010
API_HOST=0.0.0.0
```

### PostgreSQL Credentials

Default credentials (change in production):
- Username: `atlas_user`
- Password: `atlas_default_password`
- Database: `atlas`

Update in PostgreSQL:
```bash
sudo -u postgres psql
ALTER ROLE atlas_user WITH PASSWORD 'new_secure_password';
```

## Security Considerations

- Always change default PostgreSQL password
- Use firewall to restrict API access
- Enable SSL/TLS for production (not in basic installer)
- Regular backups to `/opt/atlas/backups/`
- Monitor logs for anomalies

## Rollback / Uninstall

### Full Uninstall

```bash
sudo systemctl stop atlas-api atlas-research
sudo systemctl disable atlas-api atlas-research
sudo rm /etc/systemd/system/atlas-*.service
sudo systemctl daemon-reload

# Option 1: Keep data
rm -rf /opt/atlas

# Option 2: Also remove database
sudo -u postgres psql -c "DROP DATABASE atlas; DROP ROLE atlas_user;"
```

## Development & Contributing

This installer is part of the ATLAS project. For development:

```bash
# Clone installer repo
git clone https://github.com/anomalyco/atlas-installer.git
cd atlas-installer

# Test locally
./install_atlas.sh --dry-run

# Test in LXD
lxc launch ubuntu:22.04 atlas-test -p atlas-test
lxc exec atlas-test -- bash -c "cd /tmp && git clone https://github.com/anomalyco/atlas-installer.git && ./atlas-installer/install_atlas.sh"
```

## Support

- GitHub Issues: https://github.com/anomalyco/atlas-installer/issues
- Documentation: https://atlas.anomaly.co/docs
- Slack Community: [Join here]

## License

Same as ATLAS project

## Changelog

### v1.0.0 (2026-04-07)
- Initial release
- Full Ubuntu/Debian support
- LXD container support
- PostgreSQL + Redis setup
- Systemd integration
- Nginx reverse proxy
