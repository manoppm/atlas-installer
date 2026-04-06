# Changelog

All notable changes to the ATLAS Installer project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-04-07

### Added

- ✨ Complete automated installation system for ATLAS trading platform
- 📦 Support for Ubuntu 22.04+ and Debian 11+
- 🐍 Python 3.12 virtual environment setup
- 🗄️ PostgreSQL 18+ database configuration with schema migrations
- ⚡ Redis 7+ cache and messaging system setup
- 🔄 Systemd service files for:
  - `atlas-api`: REST API server
  - `atlas-research`: Research engine
- 🌐 Nginx reverse proxy with security headers
- 🔐 Pre-flight system validation:
  - CPU/RAM/Disk space checks
  - Internet connectivity verification
  - Root access requirement
- 📝 Comprehensive logging to `/var/log/atlas/install.log`
- 🧪 LXD container profile for testing
- 🚀 Remote SSH deployment script (`deploy.sh`)
- 🤖 GitHub Actions CI/CD workflow:
  - ShellCheck static analysis
  - Syntax validation
  - Automated LXD testing
  - Release artifact building
- 📚 Extensive documentation:
  - README.md with quick-start guide
  - CONTRIBUTING.md for developers
  - GITHUB_SETUP_GUIDE.md for GitHub setup
- ✅ Dry-run mode for safe testing
- 🔄 Rollback capability with automatic backups
- 🎯 Fail-safe error handling with clear error messages

### Features

#### install_atlas.sh

- Automatic dependency installation (build-essential, git, curl, etc.)
- PostgreSQL user and database creation
- Redis service setup and enablement
- Python 3.12 virtual environment with pip packages
- ATLAS repository cloning
- Database migrations execution
- Systemd service integration
- Nginx reverse proxy configuration
- Post-installation validation

#### deploy.sh

- Remote SSH deployment to any host
- Pre-flight connectivity checks
- Installer script upload
- Installation execution with real-time feedback
- Health checks post-deployment
- SSL certificate configuration support

#### test_installer.sh

- Script syntax validation
- Systemd file verification
- LXD container testing
- Docker image building (optional)
- Comprehensive test reporting

#### GitHub Actions

- Validates all shell scripts with ShellCheck
- Runs syntax checks on all scripts
- Validates systemd configuration files
- Tests installation in LXD containers
- Builds release artifacts automatically
- Supports staging and production deployments
- Slack notifications for deployment results

### Documentation

- Quick-start guide for direct installation
- LXD container testing procedure
- Troubleshooting guide
- Configuration reference
- Development guidelines
- Release process

## [Unreleased]

### Planned

- [ ] Docker support improvements
- [ ] Multi-environment configuration (dev/staging/prod)
- [ ] Automated SSL certificate setup with Let's Encrypt
- [ ] Health monitoring and alerting
- [ ] Log rotation configuration
- [ ] Backup and restore procedures
- [ ] Upgrade mechanism for existing installations
- [ ] Support for additional Linux distributions (CentOS, RHEL)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for development guidelines.

## Support

For issues and questions:
- GitHub Issues: https://github.com/anomalyco/atlas-installer/issues
- GitHub Discussions: https://github.com/anomalyco/atlas-installer/discussions

## License

This project is part of ATLAS and is licensed under the same license as the main repository.
