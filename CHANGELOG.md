# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2024-01-27

### Added - Major Enhancements

#### RFC Compliance
- Comprehensive validation against RFC 1034, 1035, 1912, 2181, 2308
- DNSSEC validation support (RFC 4033, 4034, 4035, 5155, 8624)
- SPF/DKIM/DMARC validation (RFC 7208, 6376, 7489)
- CAA record validation (RFC 8659)
- SOA record parameter validation
- NS record target validation (minimum count, CNAME checks)
- MX record validation (CNAME target detection)
- CNAME exclusivity checking
- A/AAAA record format validation
- Label and FQDN length validation
- TTL range validation
- Character set validation
- Glue record validation
- Reverse DNS zone support

#### Features
- 20+ configurable validation options
- Multiple output formats (text, JSON, SARIF)
- Detailed error reporting with RFC references
- Colored terminal output for better readability
- Validation result summaries with statistics
- GitHub Actions outputs for CI/CD integration

#### Security
- Non-root Docker container execution
- Pinned Ubuntu 24.04 LTS base image with SHA256 digest
- Multi-stage Docker builds
- Minimal package installation
- Regular vulnerability scanning (Trivy)
- SBOM generation
- Automated dependency updates (Dependabot)

#### Testing
- Comprehensive test suite with 100+ test cases
- Valid zone file examples
- Invalid zone file examples (expected failures)
- DNSSEC-signed zone examples
- Reverse DNS zone examples
- Script syntax validation
- Integration tests

#### CI/CD
- Automated testing workflow
- Security scanning workflow (Trivy, Hadolint, TruffleHog)
- Automated release workflow
- Multi-architecture Docker builds (amd64, arm64)
- ShellCheck integration
- Dependabot configuration

#### Documentation
- Comprehensive README with examples
- SECURITY.md with security policy
- CONTRIBUTING.md with contribution guidelines
- Detailed usage examples for all features
- RFC compliance documentation
- Error message reference

### Changed

#### Breaking Changes
- Upgraded from Ubuntu:latest to Ubuntu 24.04 LTS (pinned)
- Changed from `bind9utils` to `bind9-dnsutils` package
- Enhanced validation strictness (may catch previously undetected issues)
- New default validation behaviors (can be disabled via inputs)

#### Improvements
- Faster execution with optimized Docker layers
- Better error messages with contextual information
- Improved logging with structured output
- Enhanced zone name detection
- More flexible file pattern matching

### Security
- Fixed: Unpinned base image (now pinned to SHA256)
- Fixed: Running as root (now runs as non-root user)
- Fixed: No vulnerability scanning (now automated)
- Added: Automated security updates
- Added: Secret scanning in CI/CD

## [1.0.0] - Previous Version

### Initial Release
- Basic named-checkzone validation
- Support for `db.*` zone files
- Docker-based GitHub Action
- Simple error reporting

---

## Migration Guide: v1 to v2

### What's Changed

#### Docker Image
- Now uses pinned Ubuntu 24.04 LTS
- Runs as non-root user (UID 1000)
- Smaller image size through optimization

#### Validation
- More comprehensive checks (may find new issues)
- Configurable validation levels
- Optional strict mode for RFC compliance

#### Usage
No changes required for basic usage! The action is backward compatible.

#### Optional Enhancements

**Before (v1):**
```yaml
- uses: grramos/action-named-checkzone@v1
```

**After (v2) - with enhancements:**
```yaml
- uses: grramos/action-named-checkzone@v2
  with:
    strict-mode: 'true'
    check-dnssec: 'true'
    output-format: 'json'
```

### Recommended Updates

1. **Review validation results**: v2 may report issues not caught by v1
2. **Enable strict mode gradually**: Test in non-blocking mode first
3. **Configure DNSSEC checks**: If your zones use DNSSEC
4. **Use JSON/SARIF output**: For better CI/CD integration

### Need Help?

- Open an [issue](https://github.com/grramos/action-named-checkzone/issues)
- Check [discussions](https://github.com/grramos/action-named-checkzone/discussions)
- Review [documentation](README.md)

---

[2.0.0]: https://github.com/grramos/action-named-checkzone/releases/tag/v2.0.0
[1.0.0]: https://github.com/grramos/action-named-checkzone/releases/tag/v1.0.0
