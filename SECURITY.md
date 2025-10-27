# Security Policy

## Supported Versions

We actively support the following versions with security updates:

| Version | Supported          | Status |
| ------- | ------------------ | ------ |
| 2.x     | :white_check_mark: | Active development |
| 1.x     | :x:                | End of life |

## Security Features

### Container Security

- **Non-root execution**: The action runs as a non-privileged user (UID 1000)
- **Pinned base image**: Ubuntu 24.04 LTS with SHA256 digest verification
- **Minimal attack surface**: Only essential packages installed
- **Regular updates**: Automated base image updates via Dependabot
- **No privileged operations**: No elevated permissions required

### Vulnerability Management

- **Automated scanning**: Trivy scans on every commit and daily
- **SBOM generation**: Software Bill of Materials for transparency
- **Dependency updates**: Automated Dependabot PRs for vulnerabilities
- **Secret scanning**: TruffleHog for credential detection
- **Docker best practices**: Hadolint validation

### Supply Chain Security

- **Pinned dependencies**: All base images use digest-pinned versions
- **GitHub Actions**: Verified actions with version pinning
- **Build provenance**: Automated builds with audit trail
- **Container registry**: Images hosted on GitHub Container Registry

## Reporting a Vulnerability

We take security vulnerabilities seriously. If you discover a security issue, please follow these steps:

### 1. Do Not Open a Public Issue

Please **do not** create a public GitHub issue for security vulnerabilities.

### 2. Report Privately

**Preferred Method**: Use GitHub Security Advisories
- Go to the [Security tab](https://github.com/grramos/action-named-checkzone/security/advisories)
- Click "Report a vulnerability"
- Fill in the details

**Alternative Method**: Email
- Send details to: [Insert security contact email]
- Use subject line: "Security Vulnerability in action-named-checkzone"

### 3. What to Include

Please include the following information:

- **Description**: Clear description of the vulnerability
- **Impact**: What can an attacker do with this vulnerability?
- **Steps to Reproduce**: Detailed steps to reproduce the issue
- **Affected Versions**: Which versions are affected?
- **Mitigation**: Any temporary workarounds you've identified
- **Proof of Concept**: If applicable (code, screenshots, etc.)

### 4. Response Timeline

We aim to respond within:

- **24 hours**: Initial acknowledgment
- **7 days**: Preliminary assessment and severity classification
- **30 days**: Fix or mitigation plan
- **90 days**: Public disclosure (if agreed upon)

## Security Best Practices for Users

### Using the Action Securely

1. **Pin to specific versions**:
   ```yaml
   # Good
   uses: grramos/action-named-checkzone@v2.0.0

   # Avoid
   uses: grramos/action-named-checkzone@main
   ```

2. **Review permissions**:
   ```yaml
   permissions:
     contents: read  # Minimal permissions
   ```

3. **Validate inputs**:
   ```yaml
   with:
     zone-dir: './zones'  # Use relative paths
   ```

4. **Monitor action updates**:
   - Enable Dependabot for your repository
   - Review release notes before updating

### Sensitive Data Handling

This action:
- ✅ Only reads zone files for validation
- ✅ Does not transmit data externally
- ✅ Does not store sensitive information
- ✅ Runs in isolated Docker container
- ✅ Does not require secrets or credentials

**However, be cautious with:**
- Zone files containing internal infrastructure details
- Private IP addresses that should not be exposed
- Internal domain names

### Repository Security Recommendations

1. **Enable security features**:
   - Dependabot alerts
   - Secret scanning
   - Code scanning
   - Branch protection

2. **Review validation reports**:
   - Check reports for unexpected warnings
   - Investigate any anomalies
   - Monitor for configuration drift

3. **Limit workflow permissions**:
   ```yaml
   permissions:
     contents: read
     pull-requests: read
   ```

## Known Security Considerations

### Zone File Privacy

Zone files may contain:
- Internal network topology
- Server IP addresses
- Service configurations
- Email infrastructure details

**Recommendation**: Use private repositories for sensitive DNS configurations.

### Container Scanning Results

The action includes automated vulnerability scanning. Results are available:
- In the [Security tab](https://github.com/grramos/action-named-checkzone/security)
- In CI/CD workflow runs
- Via SARIF uploads to Code Scanning

### Dependency Chain

This action depends on:
- Ubuntu 24.04 LTS base image
- ISC BIND tools (bind9-dnsutils)
- Bash shell
- Core utilities (grep, sed, awk, find)

All dependencies are:
- From official package repositories
- Regularly updated via Dependabot
- Scanned for vulnerabilities

## Security Updates

### How We Handle Security Issues

1. **Assessment**: Evaluate severity and impact
2. **Fix Development**: Create and test patch
3. **Release**: Push security update
4. **Notification**: Inform users via:
   - GitHub Security Advisory
   - Release notes
   - CHANGELOG.md

### Severity Classification

We use the following severity levels:

| Severity | Description | Response Time |
|----------|-------------|---------------|
| Critical | Remote code execution, container escape | 24-48 hours |
| High | Privilege escalation, data exposure | 7 days |
| Medium | Information disclosure, DoS | 30 days |
| Low | Security best practice improvements | Next release |

## Security Audit History

| Date | Type | Findings | Status |
|------|------|----------|--------|
| 2024-01-27 | Initial Security Review | Multiple improvements implemented | ✅ Completed |
| TBD | External Audit | Planned | 📅 Scheduled |

## Compliance

This project follows:
- [CIS Docker Benchmark](https://www.cisecurity.org/benchmark/docker)
- [OWASP Container Security](https://owasp.org/www-project-docker-top-10/)
- [GitHub Actions Security Best Practices](https://docs.github.com/en/actions/security-guides)

## Additional Resources

- [Docker Security Best Practices](https://docs.docker.com/engine/security/)
- [GitHub Actions Security](https://docs.github.com/en/actions/security-guides/security-hardening-for-github-actions)
- [Supply Chain Security](https://slsa.dev/)

## Questions?

For security-related questions that are not vulnerabilities:
- Open a [Discussion](https://github.com/grramos/action-named-checkzone/discussions)
- Check existing [Issues](https://github.com/grramos/action-named-checkzone/issues)

---

**Last Updated**: 2024-01-27
**Version**: 2.0.0
