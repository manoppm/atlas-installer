#!/bin/bash
################################################################################
# Create GitHub Sub-Project for ATLAS Installer
# This script creates the atlas-installer GitHub repository
# Requirements: GitHub CLI (gh) installed and authenticated
################################################################################

set -euo pipefail

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info() { echo -e "${BLUE}ℹ${NC} $@"; }
log_success() { echo -e "${GREEN}✓${NC} $@"; }
log_warn() { echo -e "${YELLOW}⚠${NC} $@"; }
log_error() { echo -e "${RED}✗${NC} $@"; exit 1; }

# ============================================================================
# PRE-FLIGHT CHECKS
# ============================================================================

check_gh_cli() {
    if ! command -v gh &>/dev/null; then
        log_error "GitHub CLI (gh) not installed. Install from: https://cli.github.com"
    fi
    log_success "GitHub CLI found"
}

check_gh_auth() {
    if ! gh auth status &>/dev/null; then
        log_error "Not authenticated with GitHub. Run: gh auth login"
    fi
    log_success "GitHub authentication OK"
}

check_git_repo() {
    if [[ ! -d ".git" ]]; then
        log_error "Not in a git repository"
    fi
    
    if ! git remote | grep -q origin; then
        log_error "No 'origin' remote found"
    fi
    log_success "Git repository OK"
}

# ============================================================================
# CREATE REPOSITORY
# ============================================================================

create_github_repo() {
    log_info "Creating GitHub repository 'atlas-installer'..."
    
    gh repo create atlas-installer \
        --public \
        --source=. \
        --remote=installer-origin \
        --push \
        --description "Production-ready installer for ATLAS trading platform" \
        || log_error "Failed to create repository"
    
    log_success "Repository created: https://github.com/anomalyco/atlas-installer"
}

# ============================================================================
# CONFIGURE REPOSITORY
# ============================================================================

configure_branch_protection() {
    log_info "Configuring branch protection rules..."
    
    # Note: Branch protection requires API calls
    # This is a template - actual configuration via GitHub web UI or using GraphQL
    
    log_warn "Branch protection must be configured via GitHub UI:"
    log_warn "1. Go to: https://github.com/anomalyco/atlas-installer/settings/branches"
    log_warn "2. Click 'Add rule'"
    log_warn "3. Branch name pattern: main"
    log_warn "4. Enable: Require pull request reviews (1 approver)"
    log_warn "5. Enable: Require status checks to pass"
    log_warn "6. Enable: Require branches to be up to date"
}

add_repository_secrets() {
    log_info "Adding repository secrets..."
    
    log_warn "Add secrets via GitHub UI or gh command:"
    echo ""
    echo "gh secret set SSH_KEY_STAGING -b @/path/to/ssh_key"
    echo "gh secret set SSH_HOST_STAGING -b 'user@atlas-sql'"
    echo "gh secret set SSH_KEY_PROD -b @/path/to/ssh_key"
    echo "gh secret set SSH_HOST_PROD -b 'user@production-host'"
    echo "gh secret set SLACK_WEBHOOK -b 'https://hooks.slack.com/...'"
}

# ============================================================================
# PUSH CODE
# ============================================================================

push_to_github() {
    log_info "Pushing code to GitHub..."
    
    git push -u installer-origin main || log_error "Failed to push code"
    
    log_success "Code pushed to GitHub"
}

# ============================================================================
# VERIFY SETUP
# ============================================================================

verify_setup() {
    log_info "Verifying setup..."
    
    local repo_url="https://github.com/anomalyco/atlas-installer"
    
    if gh repo view atlas-installer &>/dev/null; then
        log_success "Repository verified"
        echo ""
        log_success "✅ Setup Complete!"
        echo ""
        echo "Repository URL: $repo_url"
        echo ""
        echo "Next steps:"
        echo "1. Add repository secrets (see above)"
        echo "2. Configure branch protection (GitHub UI)"
        echo "3. Setup GitHub Actions secrets for SSH deployment"
        echo "4. Test installation on atlas-sql"
        echo ""
        echo "Quick test:"
        echo "  lxc launch ubuntu:22.04 atlas-test"
        echo "  lxc exec atlas-test -- bash -c \"curl -fsSL https://raw.githubusercontent.com/anomalyco/atlas-installer/main/install_atlas.sh | sudo bash\""
    else
        log_error "Repository verification failed"
    fi
}

# ============================================================================
# MAIN
# ============================================================================

main() {
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║    ATLAS Installer - GitHub Sub-Project Setup                  ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo ""
    
    check_gh_cli
    check_gh_auth
    check_git_repo
    
    echo ""
    echo "Repository to create:"
    echo "  Organization: anomalyco"
    echo "  Repository: atlas-installer"
    echo "  Visibility: public"
    echo ""
    
    read -p "Continue? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_warn "Cancelled"
        exit 0
    fi
    
    echo ""
    create_github_repo
    push_to_github
    
    echo ""
    configure_branch_protection
    
    echo ""
    add_repository_secrets
    
    echo ""
    verify_setup
}

main "$@"
