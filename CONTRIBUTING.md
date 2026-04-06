# Contributing to ATLAS Installer

## Development Setup

### Prerequisites

- Ubuntu 22.04+ or Debian 11+
- Git
- Bash 4+
- (Optional) LXD for container testing
- (Optional) Docker for image testing

### Local Development

```bash
# Clone repository
git clone https://github.com/anomalyco/atlas-installer.git
cd atlas-installer

# Make changes to scripts
nano install_atlas.sh

# Test locally (dry-run mode)
./test_installer.sh

# Validate shell scripts
bash -n install_atlas.sh
bash -n deploy.sh
```

## Pull Request Process

### Before Creating PR

1. **Test your changes**:
   ```bash
   ./test_installer.sh
   ```

2. **Run ShellCheck**:
   ```bash
   shellcheck install_atlas.sh
   shellcheck deploy.sh
   shellcheck test_installer.sh
   ```

3. **Check syntax**:
   ```bash
   bash -n install_atlas.sh
   bash -n deploy.sh
   ```

4. **Update documentation** if needed:
   - Update README.md
   - Add entry to CHANGELOG.md
   - Update inline comments

### Creating PR

1. Create feature branch:
   ```bash
   git checkout -b feature/your-feature
   ```

2. Make changes and commit:
   ```bash
   git add .
   git commit -m "feat: description of your feature"
   ```

3. Push to GitHub:
   ```bash
   git push origin feature/your-feature
   ```

4. Create Pull Request with description

### PR Checklist

- [ ] Tests pass locally
- [ ] ShellCheck passes with no errors
- [ ] Syntax is valid
- [ ] Documentation is updated
- [ ] Commit messages are clear
- [ ] No secrets are committed
- [ ] Changes are backward compatible

## Code Style Guidelines

### Bash Script Standards

```bash
#!/bin/bash
################################################################################
# Script Name - Brief Description
# Usage: script_name [option1] [option2]
################################################################################

set -euo pipefail  # Exit on error, undefined var, pipe failure

# UPPERCASE for constants
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly LOG_FILE="/var/log/app.log"

# lowercase for variables
local_var="value"

# Use functions for organization
main_function() {
    log_info "Starting..."
    
    check_prerequisites || exit 1
    setup_environment
    execute_main_logic
    
    log_success "Completed"
}

# Helper functions
log_info() { echo "[INFO] $@"; }
log_error() { echo "[ERROR] $@" >&2; exit 1; }
```

### Best Practices

1. **Always use quotes**: `"$variable"` not `$variable`
2. **Avoid subshells**: Use `$(...)` instead of backticks
3. **Check commands**: Use `command -v` to check existence
4. **Handle errors**: Use `set -euo pipefail` at top
5. **Comment complex logic**: Explain the "why", not the "what"
6. **Use functions**: Encapsulate reusable code
7. **Validate inputs**: Check all parameters and files exist

## Testing Guidelines

### Local Testing

```bash
# Test script syntax (no execution)
bash -n install_atlas.sh

# Test in dry-run mode
./install_atlas.sh --dry-run

# Test with specific LXD profile
lxc launch ubuntu:22.04 test-container -p atlas-test
lxc exec test-container -- bash -c "curl ... | bash"
```

### LXD Container Testing

```bash
# Create test container
lxc launch ubuntu:22.04 atlas-test

# Run installer
lxc exec atlas-test -- bash -c "cd /tmp && git clone <your-fork> && ./atlas-installer/install_atlas.sh"

# Verify services
lxc exec atlas-test -- systemctl status atlas-api

# Check logs
lxc exec atlas-test -- tail -f /var/log/atlas/install.log

# Cleanup
lxc delete -f atlas-test
```

### GitHub Actions Tests

Tests run automatically on PR:

1. **Validation**:
   - ShellCheck analysis
   - Syntax validation
   - Systemd file validation

2. **Installation Tests**:
   - LXD container creation
   - Full installation run
   - Service verification

3. **Artifact Building**:
   - Create release archive
   - Generate checksums

## Issue Templates

### Bug Report

```markdown
## Description
Clear description of the bug.

## Steps to Reproduce
1. Run command...
2. Expected behavior...
3. Actual behavior...

## Environment
- OS: Ubuntu 22.04
- Installer version: v1.0.0
- Installation mode: --prod

## Logs
```
paste error logs here
```
```

### Feature Request

```markdown
## Description
Why this feature is needed.

## Use Case
Specific scenario where this helps.

## Proposed Implementation
How you imagine it working.
```

## Commit Message Format

Follow conventional commits:

```
<type>(<scope>): <subject>

<body>

<footer>
```

### Types

- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation
- `test`: Test addition
- `chore`: Build, dependencies, etc.
- `style`: Code style (formatting, etc.)
- `refactor`: Code refactoring
- `perf`: Performance improvement

### Examples

```
feat(install): add python 3.12 support

- Add explicit python3.12 version checking
- Update virtualenv creation
- Test on Ubuntu 22.04 and 24.04

Closes #42

feat(deploy): support custom SSH keys

fix(nginx): handle special characters in URLs

docs(readme): add troubleshooting section
```

## Release Process

### Release Checklist

- [ ] All tests pass
- [ ] Documentation updated
- [ ] CHANGELOG.md updated
- [ ] Version number updated in scripts
- [ ] Tag created and pushed

### Creating a Release

```bash
# Update version in scripts
sed -i 's/VERSION=1.0.0/VERSION=1.0.1/' install_atlas.sh

# Update CHANGELOG
nano CHANGELOG.md

# Commit
git add .
git commit -m "chore: release v1.0.1"

# Tag
git tag -a v1.0.1 -m "Release v1.0.1"
git push origin main
git push origin v1.0.1
```

GitHub Actions will automatically:
1. Run tests
2. Build release artifacts
3. Create GitHub Release with download links

## Documentation

### Files to Update

- **README.md**: User-facing documentation
- **CHANGELOG.md**: Version history
- **GITHUB_SETUP_GUIDE.md**: Setup instructions
- **Script comments**: Technical details

### Documentation Standards

1. Keep README in sync with actual behavior
2. Add comments for non-obvious logic
3. Include usage examples
4. Document error conditions
5. Keep CHANGELOG updated

## Performance & Security

### Performance Considerations

- Minimize external calls
- Cache results when possible
- Optimize loops
- Avoid unnecessary subshells

### Security Best Practices

1. **Never commit secrets**
2. **Validate all inputs**: Check for injection attacks
3. **Use quotes**: Prevent word splitting
4. **Set permissions**: Use `chmod 600` for sensitive files
5. **Use `set -u`**: Catch undefined variables
6. **Add SUID/SGID checks**: If needed
7. **Sanitize output**: Remove sensitive data from logs

### Security Example

```bash
# BAD - Vulnerable to injection
curl https://example.com/$user_input

# GOOD - Sanitized
curl "https://example.com/$(printf '%s' "$user_input" | sed 's/[&;|`]//g')"

# BEST - Use dedicated tools with proper escaping
curl --url-encode --data-urlencode "param=$user_input" "https://example.com/"
```

## Getting Help

1. **Check documentation**: README.md, GITHUB_SETUP_GUIDE.md
2. **Search issues**: Maybe already reported
3. **Ask in discussions**: Open a GitHub Discussion
4. **Create an issue**: If you found a bug

## Community

- GitHub Issues: https://github.com/anomalyco/atlas-installer/issues
- Discussions: https://github.com/anomalyco/atlas-installer/discussions
- Main ATLAS Repo: https://github.com/anomalyco/atlas

## License

By contributing, you agree that your contributions will be licensed under the same license as the project.

Thank you for contributing to ATLAS Installer! 🚀
