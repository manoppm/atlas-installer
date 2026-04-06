# ATLAS Installer - GitHub Sub-Project Setup Guide

## Overview

The ATLAS Installer is a standalone sub-project that can be developed, tested, and deployed independently from the main ATLAS repository.

## Directory Structure

```
atlas/                              # Main ATLAS repo
├── installer/                      # ← Installer sub-project
│   ├── install_atlas.sh           # Main installation script
│   ├── deploy.sh                  # Remote deployment script
│   ├── test_installer.sh          # Test suite
│   ├── README.md                  # Project documentation
│   ├── systemd/                   # Systemd service files
│   ├── nginx/                     # Nginx configuration
│   ├── lxd/                       # LXD container config
│   └── first_run/                 # First-run scripts
└── .github/workflows/
    └── installer.yml              # CI/CD pipeline

# Proposed separate GitHub repository
anomalyco/atlas-installer/         # ← Standalone GitHub repo
├── install_atlas.sh               # (copy from atlas/installer/)
├── deploy.sh
├── test_installer.sh
├── README.md
├── .github/workflows/
│   └── installer.yml
├── systemd/
├── nginx/
├── lxd/
└── CONTRIBUTING.md
```

## Create GitHub Sub-Project

### Option 1: Using GitHub CLI (Recommended)

```bash
# Prerequisites
gh auth login
gh repo create anomalyco/atlas-installer --public \
  --description "Production-ready installer for ATLAS trading platform" \
  --source=installer/ \
  --remote=installer-origin \
  --push
```

### Option 2: Manual Steps

1. **Create repository on GitHub**:
   ```
   https://github.com/new?name=atlas-installer&description=Production-ready+installer+for+ATLAS
   ```

2. **Extract installer sub-project**:
   ```bash
   mkdir -p /tmp/atlas-installer
   cd /tmp/atlas-installer
   git clone https://github.com/anomalyco/atlas.git .
   
   # Keep only installer files
   git filter-branch --subdirectory-filter installer -- --all
   
   # Or manually copy
   cp -r /opt/atlas/installer/* .
   cp /opt/atlas/.github/workflows/installer.yml ./.github/workflows/
   ```

3. **Create .gitignore and README**:
   ```bash
   # Already present in current project
   ```

4. **Push to new repository**:
   ```bash
   git remote add installer-origin https://github.com/anomalyco/atlas-installer.git
   git branch -M main
   git push -u installer-origin main
   ```

## GitHub Settings Configuration

### Branch Protection Rules

Go to: Settings → Branches → Add rule

**Branch name pattern**: `main`

- ✅ Require pull request reviews before merging
- ✅ Require code reviews before merging (1-2 reviewers)
- ✅ Require status checks to pass before merging:
  - `validate-installer` 
  - `test-install`
  - `build-artifacts`
- ✅ Require branches to be up to date before merging
- ✅ Require code owners for pull requests

### Secrets Configuration

Go to: Settings → Secrets and variables → Actions

Required secrets for deployment:

```
SSH_KEY_STAGING      # Private SSH key for atlas-sql test machine
SSH_HOST_STAGING     # Host address (e.g., atlas-sql or user@host)
SSH_KEY_PROD         # Private SSH key for production
SSH_HOST_PROD        # Production host address
SLACK_WEBHOOK        # Slack webhook for notifications (optional)
```

### Environments

Go to: Settings → Environments

**Create "production" environment**:
- Required reviewers: (add team members)
- Deployment branches: `main`
- Environment secrets:
  - `SSH_KEY_PROD`
  - `SSH_HOST_PROD`

## Integration with Main ATLAS Repository

### Workflow 1: Synchronized Development

Keep both repos in sync:

```bash
# In atlas-installer repo (pull from main atlas)
git remote add upstream https://github.com/anomalyco/atlas.git
git fetch upstream
git merge upstream/main -- installer/

# In atlas repo (pull from installer sub-project)
git subtree pull --prefix installer installer-origin main
```

### Workflow 2: Independent Development

Installer repo is completely independent:
- Develop new features in installer repo
- Test thoroughly
- When ready, merge into main ATLAS repo as a git subtree

## Testing on atlas-sql

### Manual Testing

```bash
# SSH to atlas-sql
ssh atlas-sql

# Run test
curl -fsSL https://raw.githubusercontent.com/anomalyco/atlas-installer/main/test_installer.sh | bash

# Or install directly
curl -fsSL https://raw.githubusercontent.com/anomalyco/atlas-installer/main/install_atlas.sh | sudo bash
```

### Automated Testing via GitHub Actions

The `.github/workflows/installer.yml` automatically:
1. Validates shell scripts
2. Tests LXD container installation
3. Builds release artifacts
4. Deploys to staging/production (with secrets)

### Container Testing Steps

```bash
# Using LXD on atlas-sql
lxc launch ubuntu:22.04 atlas-test

# Run installer
lxc exec atlas-test -- bash -c "curl -fsSL https://raw.githubusercontent.com/anomalyco/atlas-installer/main/install_atlas.sh | sudo bash"

# Verify
lxc exec atlas-test -- systemctl status atlas-api

# Clean up
lxc delete -f atlas-test
```

## Release Management

### Creating Releases

1. **Tag release**:
   ```bash
   git tag -a v1.0.0 -m "Production-ready installer v1.0"
   git push origin v1.0.0
   ```

2. **GitHub Actions automatically**:
   - Builds release artifacts
   - Creates GitHub Release with download links
   - Archives installer as `.tar.gz`

### Release Checklist

- [ ] All tests pass
- [ ] Documentation updated
- [ ] CHANGELOG.md updated
- [ ] Version bumped in scripts
- [ ] Tag created
- [ ] Manual testing on atlas-sql completed

## Contributing Guidelines

Create `CONTRIBUTING.md`:

```markdown
# Contributing to ATLAS Installer

## Development Setup

```bash
git clone https://github.com/anomalyco/atlas-installer.git
cd atlas-installer

# Test changes locally
./test_installer.sh --dry-run
```

## Pull Request Process

1. Create feature branch: `git checkout -b feature/your-feature`
2. Make changes
3. Test locally: `./test_installer.sh`
4. Commit with clear messages
5. Push and create PR
6. Wait for CI/CD checks to pass
7. Request review from maintainers

## Testing Requirements

All PRs must pass:
- ShellCheck validation
- Syntax checks for all scripts
- LXD container installation test
- Docker image build test (optional)
```

## Deployment Workflow

### From installer repo to production

```
Feature Branch
    ↓
Pull Request (runs all tests)
    ↓
Code Review ✓
    ↓
Merge to main
    ↓
GitHub Actions:
  - Validate scripts
  - Test in LXD
  - Build artifacts
  - Deploy to staging (atlas-sql)
  ↓
Manual verification on staging
    ↓
Deploy to production (requires approval)
    ↓
Notify team via Slack
```

## Next Steps

1. **Create GitHub repository** (atlas-installer)
2. **Configure branch protection** as specified above
3. **Add repository secrets** for SSH deployment
4. **Test deployment** on atlas-sql using GitHub Actions
5. **Document in CONTRIBUTING.md**
6. **Setup monitoring** for failed deployments
7. **Create issue templates** for bug reports

## References

- GitHub Actions Docs: https://docs.github.com/en/actions
- ATLAS Main Repo: https://github.com/anomalyco/atlas
- LXD Documentation: https://linuxcontainers.org/lxd/
- ShellCheck: https://www.shellcheck.net/

## Support

For issues with the installer, open an issue on:
https://github.com/anomalyco/atlas-installer/issues
