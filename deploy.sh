#!/bin/bash
################################################################################
# ATLAS Deploy Script - SSH Deployment to Remote Hosts
# Deploys ATLAS via SSH to remote machines
# Usage: ./deploy.sh <host> [--install|--update] [--ssl-cert <path>]
################################################################################

set -euo pipefail

HOST="${1:-}"
COMMAND="${2:-update}"
SSL_CERT="${3:-}"

if [[ -z "$HOST" ]]; then
    echo "Usage: $0 <host> [--install|--update]"
    echo "  host: SSH host (e.g., atlas-sql or user@host)"
    exit 1
fi

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

log_info() { echo -e "${BLUE}→${NC} $@"; }
log_success() { echo -e "${GREEN}✓${NC} $@"; }
log_error() { echo -e "${RED}✗${NC} $@"; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ============================================================================
# SSH HELPERS
# ============================================================================

ssh_exec() {
    local cmd="$1"
    log_info "Executing: $cmd"
    ssh "$HOST" "$cmd"
}

ssh_upload() {
    local local_file="$1"
    local remote_path="$2"
    log_info "Uploading: $local_file → $remote_path"
    scp "$local_file" "$HOST:$remote_path"
}

# ============================================================================
# DEPLOYMENT FUNCTIONS
# ============================================================================

check_connectivity() {
    log_info "Checking SSH connectivity to $HOST..."
    if ! ssh -o ConnectTimeout=5 "$HOST" echo "OK" &>/dev/null; then
        log_error "Cannot connect to $HOST"
    fi
    log_success "Connected"
}

install_atlas() {
    log_info "Starting ATLAS installation on $HOST..."
    
    # Upload installer script
    ssh_upload "$SCRIPT_DIR/install_atlas.sh" "/tmp/install_atlas.sh"
    
    # Run installer
    ssh_exec "sudo bash /tmp/install_atlas.sh --prod"
    
    log_success "Installation complete"
}

update_atlas() {
    log_info "Updating ATLAS on $HOST..."
    
    ssh_exec "cd /opt/atlas && git pull origin main && sudo systemctl restart atlas-api atlas-research"
    
    log_success "Update complete"
}

configure_ssl() {
    if [[ -z "$SSL_CERT" ]]; then
        log_info "Skipping SSL configuration"
        return
    fi
    
    log_info "Configuring SSL certificate..."
    
    # This is a simplified example - in production use certbot
    local cert_dir="/etc/letsencrypt/live/atlas"
    
    ssh_exec "sudo mkdir -p $cert_dir"
    ssh_upload "$SSL_CERT" "$cert_dir/fullchain.pem"
    
    log_success "SSL configured"
}

health_check() {
    log_info "Running health checks..."
    
    local checks=(
        "curl -f http://localhost/api/status 2>/dev/null"
        "sudo systemctl is-active atlas-api"
        "sudo systemctl is-active atlas-research"
        "redis-cli ping | grep -q PONG"
        "sudo -u postgres psql -d atlas -c 'SELECT 1' &>/dev/null"
    )
    
    local failed=0
    for check in "${checks[@]}"; do
        if ! ssh_exec "$check"; then
            log_error "Health check failed: $check"
            ((failed++))
        fi
    done
    
    if [[ $failed -eq 0 ]]; then
        log_success "All health checks passed"
    fi
}

# ============================================================================
# MAIN
# ============================================================================

main() {
    log_info "ATLAS Deployment Script"
    log_info "Host: $HOST"
    log_info "Command: $COMMAND"
    log_info ""
    
    check_connectivity
    
    case "$COMMAND" in
        --install)
            install_atlas
            configure_ssl
            health_check
            ;;
        --update)
            update_atlas
            health_check
            ;;
        *)
            log_error "Unknown command: $COMMAND"
            ;;
    esac
    
    log_success "Deployment finished"
}

main "$@"
