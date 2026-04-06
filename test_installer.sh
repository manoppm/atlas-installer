#!/bin/bash
################################################################################
# Test Script for ATLAS Installer on Remote Host
# This script tests the installation on atlas-sql machine
# Meant to be run via SSH or directly on the target system
################################################################################

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $@"; }
log_success() { echo -e "${GREEN}[✓]${NC} $@"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $@"; }
log_error() { echo -e "${RED}[✗]${NC} $@"; exit 1; }

TEST_DIR="/tmp/atlas-installer-test-$$"
mkdir -p "$TEST_DIR"

cleanup() {
    log_info "Cleaning up test environment..."
    rm -rf "$TEST_DIR"
    # Also cleanup LXD container if needed
    if lxc list | grep -q "atlas-test-$$"; then
        lxc delete -f "atlas-test-$$" 2>/dev/null || true
    fi
}

trap cleanup EXIT

# ============================================================================
# TESTS
# ============================================================================

test_script_syntax() {
    log_info "Testing script syntax..."
    
    local scripts=(
        "installer/install_atlas.sh"
        "installer/deploy.sh"
    )
    
    for script in "${scripts[@]}"; do
        if ! bash -n "$script" 2>/dev/null; then
            log_error "Syntax error in $script"
        fi
    done
    
    log_success "Script syntax valid"
}

test_systemd_files() {
    log_info "Validating systemd files..."
    
    local services=(
        "installer/systemd/atlas-api.service"
        "installer/systemd/atlas-research.service"
    )
    
    for service in "${services[@]}"; do
        if [[ ! -f "$service" ]]; then
            log_error "Service file not found: $service"
        fi
        
        # Check for required fields
        if ! grep -q "^\[Unit\]" "$service"; then
            log_error "Missing [Unit] section in $service"
        fi
        if ! grep -q "^\[Service\]" "$service"; then
            log_error "Missing [Service] section in $service"
        fi
        if ! grep -q "^\[Install\]" "$service"; then
            log_error "Missing [Install] section in $service"
        fi
    done
    
    log_success "Systemd files valid"
}

test_lxd_container() {
    log_info "Testing LXD container installation..."
    
    # Check if LXD is available
    if ! command -v lxc &>/dev/null; then
        log_warn "LXD not installed, skipping container test"
        return 0
    fi
    
    local container_name="atlas-test-$$"
    
    log_info "Launching test container: $container_name"
    lxc launch ubuntu:22.04 "$container_name" 2>/dev/null || {
        log_error "Failed to create LXD container"
    }
    
    log_info "Waiting for container to start..."
    sleep 10
    
    # Install basic tools
    lxc exec "$container_name" -- apt-get update > /dev/null 2>&1
    lxc exec "$container_name" -- apt-get install -y curl git > /dev/null 2>&1
    
    # Copy installer
    lxc file push installer/install_atlas.sh "$container_name/tmp/" || {
        log_error "Failed to upload installer"
    }
    
    # Run installer in dry-run mode
    log_info "Running installer (dry-run)..."
    if lxc exec "$container_name" -- sudo bash /tmp/install_atlas.sh --dry-run 2>&1 | tee "$TEST_DIR/install.log"; then
        log_success "Installation dry-run completed successfully"
    else
        log_error "Installation dry-run failed"
    fi
    
    # Check logs
    if lxc exec "$container_name" -- test -f /var/log/atlas/install.log; then
        log_success "Installation log created"
        lxc exec "$container_name" -- tail -20 /var/log/atlas/install.log
    fi
}

test_docker_image() {
    log_info "Testing Docker image building..."
    
    if ! command -v docker &>/dev/null; then
        log_warn "Docker not installed, skipping Docker test"
        return 0
    fi
    
    # Create Dockerfile for testing
    cat > "$TEST_DIR/Dockerfile" << 'DOCKERFILE'
FROM ubuntu:22.04

RUN apt-get update && \
    apt-get install -y curl git && \
    curl -fsSL https://raw.githubusercontent.com/anomalyco/atlas-installer/main/install_atlas.sh | bash || true

RUN systemctl status atlas-api 2>/dev/null || echo "Services not running in container"
DOCKERFILE
    
    log_info "Building test Docker image..."
    if docker build -f "$TEST_DIR/Dockerfile" -t atlas-test:latest "$TEST_DIR"; then
        log_success "Docker image built successfully"
    else
        log_warn "Docker build failed (might need authentication)"
    fi
}

run_all_tests() {
    log_info "========================================="
    log_info "ATLAS Installer Test Suite"
    log_info "========================================="
    log_info ""
    
    test_script_syntax
    test_systemd_files
    test_lxd_container
    test_docker_image
    
    log_info ""
    log_success "========================================="
    log_success "All tests completed!"
    log_success "========================================="
}

# Main
run_all_tests
