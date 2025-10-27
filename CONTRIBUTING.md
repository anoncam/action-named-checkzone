# Contributing to Named-Checkzone RFC Validator

Thank you for your interest in contributing! This document provides guidelines and instructions for contributing to this project.

## Code of Conduct

By participating in this project, you agree to maintain a welcoming and inclusive environment. Please:

- Be respectful and considerate
- Accept constructive criticism gracefully
- Focus on what is best for the community
- Show empathy towards other community members

## How Can I Contribute?

### Reporting Bugs

Before creating bug reports, please check existing issues to avoid duplicates.

**When creating a bug report, include:**

- **Clear title**: Descriptive summary of the issue
- **Description**: Detailed explanation of the problem
- **Steps to reproduce**: Exact steps to trigger the bug
- **Expected behavior**: What you expected to happen
- **Actual behavior**: What actually happened
- **Environment**:
  - OS and version
  - Action version
  - Zone file examples (if applicable)
- **Logs**: Relevant error messages or logs

**Example:**

```markdown
### Bug: MX validation fails for valid configuration

**Environment**: Ubuntu 22.04, action v2.0.0

**Steps to reproduce:**
1. Create zone file with MX record pointing to subdomain
2. Run action with strict-mode enabled
3. Observe error

**Expected**: Validation passes
**Actual**: Validation fails with "MX target not found"

**Zone file:**
[Include relevant portion]

**Error log:**
[Include error output]
```

### Suggesting Enhancements

Enhancement suggestions are welcome! Please include:

- **Use case**: Why is this enhancement needed?
- **Current behavior**: How does it work now?
- **Proposed behavior**: How should it work?
- **Examples**: Concrete examples of usage
- **Alternatives**: Other approaches you've considered

### Pull Requests

We welcome pull requests! Here's how to submit one:

#### 1. Fork and Clone

```bash
# Fork the repository on GitHub, then:
git clone https://github.com/YOUR-USERNAME/action-named-checkzone.git
cd action-named-checkzone
```

#### 2. Create a Branch

```bash
git checkout -b feature/your-feature-name
# or
git checkout -b fix/your-bug-fix
```

**Branch naming conventions:**
- `feature/` - New features
- `fix/` - Bug fixes
- `docs/` - Documentation updates
- `test/` - Test additions/improvements
- `refactor/` - Code refactoring
- `security/` - Security fixes

#### 3. Make Your Changes

**Code style:**
- Follow existing code style
- Use meaningful variable names
- Add comments for complex logic
- Keep functions focused and small

**Bash script guidelines:**
```bash
# Use strict mode
set -euo pipefail

# Use functions for organization
function validate_input() {
    local input="$1"
    # Implementation
}

# Document complex sections
# Check SOA record according to RFC 1035
check_soa_record() {
    # Implementation
}
```

#### 4. Add Tests

All changes should include tests:

**For new validation checks:**
```bash
# Add valid test case
test/fixtures/valid/db.new-feature.com

# Add invalid test case
test/fixtures/invalid/db.new-feature-fail.com
```

**For script changes:**
```bash
# Run test suite
./test/test.sh

# Test specific script
bash -n scripts/your-script.sh  # Syntax check
```

#### 5. Update Documentation

- Update README.md for new features
- Add entries to CHANGELOG.md
- Update inline code comments
- Add examples if applicable

#### 6. Test Locally

```bash
# Install dependencies
sudo apt-get install bind9-dnsutils

# Run full test suite
./test/test.sh

# Test Docker build
docker build -t named-checkzone:test .

# Test Docker run
docker run --rm -v $(pwd)/test/fixtures/valid:/workspace \
  -e INPUT_ZONE_DIR=/workspace \
  named-checkzone:test
```

#### 7. Commit Your Changes

**Commit message format:**
```
type(scope): brief description

Detailed explanation of what changed and why.

Fixes #123
```

**Types:**
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation only
- `test`: Adding or updating tests
- `refactor`: Code refactoring
- `perf`: Performance improvement
- `chore`: Maintenance tasks
- `security`: Security improvement

**Examples:**
```bash
git commit -m "feat(dnssec): add NSEC3 validation support

Implements NSEC3 authenticated denial of existence checking
according to RFC 5155. Includes validation of NSEC3PARAM
records and hash algorithm verification.

Closes #42"

git commit -m "fix(soa): correct serial number validation

Fixed incorrect serial number comparison that caused
false positives for serials using timestamp format.

Fixes #87"

git commit -m "docs(readme): add SARIF output examples

Added comprehensive examples for using SARIF output
with GitHub Code Scanning integration."
```

#### 8. Push and Create PR

```bash
git push origin feature/your-feature-name
```

Then create a pull request on GitHub with:

- **Clear title**: Brief description of changes
- **Description**: Detailed explanation
- **Related issues**: Reference any related issues
- **Testing**: Describe how you tested
- **Screenshots**: If applicable
- **Checklist**: Complete the PR template checklist

**PR template checklist:**
- [ ] Tests added/updated
- [ ] Documentation updated
- [ ] CHANGELOG.md updated
- [ ] All tests pass locally
- [ ] Code follows project style
- [ ] Commit messages follow convention
- [ ] No merge conflicts

## Development Setup

### Prerequisites

```bash
# Ubuntu/Debian
sudo apt-get install bind9-dnsutils docker.io

# macOS
brew install bind docker

# Verify installation
named-checkzone -v
docker --version
```

### Project Structure

```
.
├── .github/
│   ├── workflows/        # CI/CD workflows
│   └── dependabot.yml    # Dependency updates
├── scripts/              # Validation scripts
│   ├── check-rfc-compliance.sh
│   ├── check-dnssec.sh
│   └── generate-report.sh
├── test/
│   ├── fixtures/         # Test zone files
│   │   ├── valid/
│   │   ├── invalid/
│   │   └── dnssec/
│   └── test.sh          # Test runner
├── Dockerfile           # Container definition
├── action.yml          # Action metadata
├── docker-entrypoint.sh # Main entrypoint
└── README.md           # Documentation
```

### Running Tests

```bash
# Full test suite
./test/test.sh

# Specific test category
cd test/fixtures/valid && \
  for f in db.*; do \
    named-checkzone $(basename $f | sed 's/^db\.//') $f; \
  done

# Shell syntax checking
shellcheck docker-entrypoint.sh scripts/*.sh

# Docker build test
docker build -t test .
```

### Debugging

```bash
# Run action with debug output
docker run --rm -it \
  -e INPUT_ZONE_DIR=/workspace \
  -e INPUT_STRICT_MODE=true \
  -v $(pwd)/test/fixtures/valid:/workspace \
  named-checkzone:test

# Check specific zone
named-checkzone -d -k fail -n fail -m fail -M fail \
  example.com test/fixtures/valid/db.example.com

# Interactive container debugging
docker run --rm -it --entrypoint bash named-checkzone:test
```

## RFC Compliance

When adding new validation checks, ensure compliance with relevant RFCs:

### Required Reading
- **RFC 1034**: DNS Concepts
- **RFC 1035**: DNS Implementation
- **RFC 1912**: Common DNS Errors

### Adding RFC Checks

1. **Identify the RFC requirement**
   ```bash
   # Example: RFC 1912 Section 2.8
   # "Make sure your zones have at least two nameservers"
   ```

2. **Implement the check**
   ```bash
   check_ns_records() {
       local ns_count
       ns_count=$(grep -c "^[^;]*[[:space:]]NS[[:space:]]" "$ZONEFILE")

       if [[ $ns_count -lt $MIN_NAMESERVERS ]]; then
           warn "Only $ns_count NS record(s) found. RFC 1912 recommends at least $MIN_NAMESERVERS"
       fi
   }
   ```

3. **Add test cases**
   ```bash
   # test/fixtures/valid/db.multi-ns.com - passes check
   # test/fixtures/invalid/db.single-ns.com - fails check
   ```

4. **Document in README**
   ```markdown
   - ✅ NS record validation (RFC 1912 Section 2.8)
   ```

## Style Guide

### Bash Scripts

```bash
# Good practices
set -euo pipefail                    # Strict error handling
local var="value"                    # Use local in functions
[[ condition ]] && action            # Use [[ ]] for tests
"${var}"                            # Always quote variables
$(command)                          # Use $() not backticks

# Error handling
if ! command; then
    error "Command failed"
    return 1
fi

# Function documentation
# Validates SOA record parameters according to RFC 1035
# Arguments:
#   $1 - Zone file path
#   $2 - Zone name
# Returns:
#   0 on success, 1 on failure
function check_soa() {
    # Implementation
}
```

### Documentation

```markdown
# Use clear headings
## Major Section
### Subsection

# Code blocks with language
```yaml
# YAML example
```

```bash
# Bash example
```

# Tables for structured data
| Column 1 | Column 2 |
|----------|----------|
| Value    | Value    |

# Lists for steps
1. First step
2. Second step
   - Sub-item
   - Sub-item
```

## Release Process

Maintainers follow this process for releases:

1. Update CHANGELOG.md with release notes
2. Update version in action.yml
3. Create and push version tag
4. GitHub Actions automatically builds and publishes
5. Create GitHub Release with notes

## Getting Help

- **Questions**: [GitHub Discussions](https://github.com/grramos/action-named-checkzone/discussions)
- **Bugs**: [GitHub Issues](https://github.com/grramos/action-named-checkzone/issues)
- **Security**: See [SECURITY.md](SECURITY.md)

## Recognition

Contributors are recognized in:
- GitHub contributors page
- Release notes
- CHANGELOG.md (for significant contributions)

Thank you for contributing! 🎉

---

**Last Updated**: 2024-01-27
