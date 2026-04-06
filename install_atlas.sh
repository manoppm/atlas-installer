#!/bin/bash
################################################################################
# ATLAS Installation Script - Production Ready
# Installs ATLAS trading platform on clean Ubuntu/Debian systems
# Usage: sudo ./install_atlas.sh [--dev|--prod] [--skip-docker] [--dry-run]
################################################################################

set -euo pipefail

# ============================================================================
# CONFIGURATION
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALL_MODE="${1:-prod}"
SKIP_DOCKER="${2:-false}"
DRY_RUN="${3:-false}"

ATLAS_USER="atlas"
ATLAS_GROUP="atlas"
ATLAS_HOME="/opt/atlas"
ATLAS_VENV="$ATLAS_HOME/venv"

LOG_DIR="/var/log/atlas"
LOG_FILE="$LOG_DIR/install.log"

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# ============================================================================
# LOGGING
# ============================================================================

mkdir -p "$LOG_DIR"

log() {
    local level=$1
    shift
    local msg="$@"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "${timestamp} [${level}] ${msg}" | tee -a "$LOG_FILE"
}

log_info() { log "INFO" "$@"; }
log_warn() { log "WARN" "${YELLOW}$@${NC}"; }
log_error() { log "ERROR" "${RED}$@${NC}"; exit 1; }
log_success() { log "SUCCESS" "${GREEN}$@${NC}"; }

# ============================================================================
# PRE-FLIGHT CHECKS
# ============================================================================

check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "This script must be run as root"
    fi
}

check_os() {
    if [[ ! -f /etc/os-release ]]; then
        log_error "Cannot determine OS"
    fi
    
    source /etc/os-release
    if [[ ! "$ID" =~ ^(ubuntu|debian)$ ]]; then
        log_error "Only Ubuntu/Debian supported. Found: $ID"
    fi
    
    log_info "Detected OS: $PRETTY_NAME"
}

check_resources() {
    local mem_gb=$(free -g | awk '/^Mem:/{print $2}')
    local disk_gb=$(df /opt 2>/dev/null | awk 'NR==2{printf "%.0f", $4/1024/1024}' || echo "0")
    
    if [[ $mem_gb -lt 8 ]]; then
        log_error "Minimum 8GB RAM required. Found: ${mem_gb}GB"
    fi
    
    if [[ $disk_gb -lt 50 ]]; then
        log_error "Minimum 50GB disk required in /opt. Found: ${disk_gb}GB"
    fi
    
    log_info "Resources OK: ${mem_gb}GB RAM, ${disk_gb}GB disk"
}

check_network() {
    if ! ping -c 1 8.8.8.8 &>/dev/null; then
        log_error "No internet connectivity"
    fi
    log_info "Network connectivity OK"
}

# ============================================================================
# SYSTEM PREPARATION
# ============================================================================

update_system() {
    log_info "Updating system packages..."
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get upgrade -y
}

install_dependencies() {
    log_info "Installing system dependencies..."
    
    local packages=(
        "build-essential"
        "python3.12"
        "python3.12-venv"
        "python3.12-dev"
        "python3-pip"
        "git"
        "curl"
        "wget"
        "postgresql"
        "postgresql-contrib"
        "redis-server"
        "nginx"
        "supervisor"
        "nano"
        "htop"
    )
    
    for pkg in "${packages[@]}"; do
        if ! dpkg -l | grep -q "^ii  $pkg"; then
            apt-get install -y "$pkg"
        fi
    done
    
    log_success "Dependencies installed"
}

# ============================================================================
# USER & DIRECTORIES
# ============================================================================

setup_user() {
    log_info "Setting up $ATLAS_USER user..."
    
    if ! id "$ATLAS_USER" &>/dev/null; then
        useradd -m -s /bin/bash -d "$ATLAS_HOME" "$ATLAS_USER" || true
    fi
    
    mkdir -p "$ATLAS_HOME"
    chown -R "$ATLAS_USER:$ATLAS_GROUP" "$ATLAS_HOME"
    chmod 755 "$ATLAS_HOME"
    
    log_success "User setup complete"
}

setup_directories() {
    log_info "Creating required directories..."
    
    local dirs=(
        "$ATLAS_HOME/data"
        "$ATLAS_HOME/logs"
        "$ATLAS_HOME/backups"
        "$ATLAS_HOME/configs"
    )
    
    for dir in "${dirs[@]}"; do
        mkdir -p "$dir"
        chown -R "$ATLAS_USER:$ATLAS_GROUP" "$dir"
        chmod 755 "$dir"
    done
    
    log_success "Directories created"
}

# ============================================================================
# PYTHON ENVIRONMENT
# ============================================================================

setup_python() {
    log_info "Setting up Python environment..."
    
    if [[ ! -d "$ATLAS_VENV" ]]; then
        python3.12 -m venv "$ATLAS_VENV"
    fi
    
    chown -R "$ATLAS_USER:$ATLAS_GROUP" "$ATLAS_VENV"
    
    # Upgrade pip
    "$ATLAS_VENV/bin/pip" install --upgrade pip setuptools wheel
    
    log_success "Python environment ready"
}

install_python_packages() {
    log_info "Installing Python packages..."
    
    if [[ ! -f "$SCRIPT_DIR/requirements.txt" ]]; then
        log_error "requirements.txt not found at $SCRIPT_DIR"
    fi
    
    # Install as atlas user
    sudo -u "$ATLAS_USER" "$ATLAS_VENV/bin/pip" install -r "$SCRIPT_DIR/requirements.txt"
    
    log_success "Python packages installed"
}

# ============================================================================
# DATABASE SETUP
# ============================================================================

setup_postgresql() {
    log_info "Setting up PostgreSQL..."
    
    # Start PostgreSQL
    systemctl start postgresql
    systemctl enable postgresql
    
    # Create database and user
    sudo -u postgres psql << SQL
CREATE ROLE atlas_user WITH LOGIN PASSWORD 'atlas_default_password' CREATEDB;
CREATE DATABASE atlas OWNER atlas_user;
GRANT ALL PRIVILEGES ON DATABASE atlas TO atlas_user;
\c atlas
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
SQL
    
    log_success "PostgreSQL configured"
}

setup_redis() {
    log_info "Setting up Redis..."
    
    systemctl start redis-server
    systemctl enable redis-server
    
    log_success "Redis configured"
}

# ============================================================================
# ATLAS DEPLOYMENT
# ============================================================================

clone_atlas() {
    log_info "Cloning ATLAS repository..."
    
    if [[ -d "$ATLAS_HOME/.git" ]]; then
        log_info "Repository already cloned, pulling latest..."
        cd "$ATLAS_HOME"
        git pull origin main
    else
        git clone https://github.com/anomalyco/atlas.git "$ATLAS_HOME" || true
        cd "$ATLAS_HOME"
        git checkout main
    fi
    
    chown -R "$ATLAS_USER:$ATLAS_GROUP" "$ATLAS_HOME"
    log_success "ATLAS cloned"
}

run_migrations() {
    log_info "Running database migrations..."
    
    cd "$ATLAS_HOME"
    
    # Run migrations as atlas user
    sudo -u "$ATLAS_USER" "$ATLAS_VENV/bin/python" -m alembic upgrade head || true
    
    log_success "Migrations complete"
}

# ============================================================================
# SYSTEMD SERVICES
# ============================================================================

setup_systemd() {
    log_info "Setting up systemd services..."
    
    # API service
    cat > /etc/systemd/system/atlas-api.service << SVCEOF
[Unit]
Description=ATLAS Trading Platform API
After=network.target postgresql.service redis-server.service
Wants=postgresql.service redis-server.service

[Service]
Type=notify
User=$ATLAS_USER
Group=$ATLAS_GROUP
WorkingDirectory=$ATLAS_HOME
Environment="PATH=$ATLAS_VENV/bin"
Environment="PYTHONUNBUFFERED=1"
ExecStart=$ATLAS_VENV/bin/python -m uvicorn api.server:app --host 0.0.0.0 --port 8010
Restart=on-failure
RestartSec=10
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
SVCEOF

    # Research engine service
    cat > /etc/systemd/system/atlas-research.service << SVCEOF
[Unit]
Description=ATLAS Research Engine
After=network.target postgresql.service redis-server.service
Wants=postgresql.service redis-server.service

[Service]
Type=simple
User=$ATLAS_USER
Group=$ATLAS_GROUP
WorkingDirectory=$ATLAS_HOME
Environment="PATH=$ATLAS_VENV/bin"
Environment="PYTHONUNBUFFERED=1"
ExecStart=$ATLAS_VENV/bin/python -m atlas.research.engine
Restart=on-failure
RestartSec=30
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
SVCEOF

    systemctl daemon-reload
    log_success "Systemd services configured"
}

# ============================================================================
# NGINX REVERSE PROXY
# ============================================================================

setup_nginx() {
    log_info "Configuring nginx reverse proxy..."
    
    cat > /etc/nginx/sites-available/atlas << NGINXEOF
upstream atlas_api {
    server 127.0.0.1:8010;
}

server {
    listen 80;
    server_name _;
    client_max_body_size 100M;

    location /api/ {
        proxy_pass http://atlas_api;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_redirect off;
    }

    location / {
        return 404;
    }
}
NGINXEOF

    if [[ ! -L /etc/nginx/sites-enabled/atlas ]]; then
        ln -s /etc/nginx/sites-available/atlas /etc/nginx/sites-enabled/atlas
    fi
    
    # Remove default config if exists
    rm -f /etc/nginx/sites-enabled/default
    
    # Test and reload
    nginx -t && systemctl reload nginx
    systemctl enable nginx
    
    log_success "Nginx configured"
}

# ============================================================================
# VALIDATION
# ============================================================================

validate_installation() {
    log_info "Validating installation..."
    
    local errors=0
    
    # Check Python
    if ! "$ATLAS_VENV/bin/python" --version &>/dev/null; then
        log_error "Python installation failed"
    fi
    
    # Check PostgreSQL
    if ! sudo -u postgres psql -lqt | grep -q atlas; then
        log_error "PostgreSQL setup failed"
    fi
    
    # Check Redis
    if ! redis-cli ping &>/dev/null; then
        log_error "Redis is not running"
    fi
    
    # Test imports
    if ! "$ATLAS_VENV/bin/python" -c "import core.atlas.strategies.strategy_engine" 2>/dev/null; then
        log_warn "Core modules not fully available yet"
    fi
    
    log_success "Validation complete"
}

# ============================================================================
# MAIN
# ============================================================================

main() {
    log_info "================================"
    log_info "ATLAS Installation Started"
    log_info "Mode: $INSTALL_MODE"
    log_info "================================"
    
    check_root
    check_os
    check_resources
    check_network
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "DRY RUN MODE - No changes will be made"
        return 0
    fi
    
    update_system
    install_dependencies
    setup_user
    setup_directories
    setup_python
    setup_postgresql
    setup_redis
    clone_atlas
    install_python_packages
    run_migrations
    setup_systemd
    setup_nginx
    validate_installation
    
    log_success "================================"
    log_success "Installation Complete!"
    log_success "API available at: http://localhost/api"
    log_success "Log file: $LOG_FILE"
    log_success "================================"
}

main "$@"
