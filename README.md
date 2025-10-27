# Named-Checkzone RFC Validator

[![CI Status](https://github.com/grramos/action-named-checkzone/workflows/CI%20-%20Test%20Action/badge.svg)](https://github.com/grramos/action-named-checkzone/actions)
[![Security Scan](https://github.com/grramos/action-named-checkzone/workflows/Security%20Scanning/badge.svg)](https://github.com/grramos/action-named-checkzone/actions)
[![License](https://img.shields.io/github/license/grramos/action-named-checkzone)](LICENSE)

A comprehensive GitHub Action for validating DNS zone files with full RFC compliance checking using ISC BIND tools. Enhanced for CI/CD pipelines with extensive validation capabilities, security hardening, and detailed reporting.

## Features

- **Comprehensive RFC Validation**: Validates against RFC 1034, 1035, 1912, 2181, 2308, 4034, 5155, 7208, 8659, and more
- **DNSSEC Support**: Full DNSSEC validation including DNSKEY, RRSIG, DS, NSEC/NSEC3 records
- **Flexible Configuration**: 20+ configurable validation options
- **Multiple Output Formats**: Text, JSON, and SARIF (for GitHub Code Scanning)
- **Security Hardened**: Non-root execution, pinned base images, vulnerability scanning
- **Detailed Reporting**: Clear error messages with line numbers and RFC references
- **CI/CD Optimized**: Fast execution, colored output, exit codes for automation

## Quick Start

### Basic Usage

```yaml
name: Validate DNS Zones

on: [push, pull_request]

jobs:
  validate-dns:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Validate DNS zones
        uses: grramos/action-named-checkzone@v2
        with:
          zone-dir: ./zones
          zone-file-pattern: 'db.*'
```

### Advanced Usage

```yaml
name: Comprehensive DNS Validation

on: [push, pull_request]

jobs:
  validate-dns:
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Validate with strict RFC compliance
        uses: grramos/action-named-checkzone@v2
        with:
          zone-dir: ./zones
          zone-file-pattern: 'db.*'
          strict-mode: 'true'
          check-dnssec: 'true'
          check-integrity: 'true'
          fail-on-warning: 'true'
          min-nameservers: '3'
          max-ttl: '86400'
          min-ttl: '300'
          output-format: 'json'

      - name: Upload validation report
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: dns-validation-report
          path: /tmp/dns-validation-report.*
```

## Configuration Options

### Inputs

| Input | Description | Default | Required |
|-------|-------------|---------|----------|
| `zone-file-pattern` | File pattern to match zone files | `db.*` | No |
| `zone-dir` | Directory to search for zone files | `.` | No |
| `strict-mode` | Enable strict RFC compliance mode | `false` | No |
| `check-dnssec` | Enable DNSSEC validation checks | `false` | No |
| `check-integrity` | Enable deep integrity checks | `true` | No |
| `min-nameservers` | Minimum number of NS records required | `2` | No |
| `max-ttl` | Maximum TTL value in seconds (0 = no limit) | `86400` | No |
| `min-ttl` | Minimum TTL value in seconds | `300` | No |
| `fail-on-warning` | Fail the action if warnings are found | `false` | No |
| `output-format` | Output format: text, json, or sarif | `text` | No |
| `check-glue` | Validate glue records for delegations | `true` | No |
| `check-mx` | Validate MX record targets | `true` | No |
| `check-spf` | Validate SPF, DKIM, and DMARC records | `true` | No |
| `check-caa` | Validate CAA records | `true` | No |
| `allow-underscores` | Allow underscores in domain names | `true` | No |
| `check-reverse` | Enable validation for reverse DNS zones | `true` | No |
| `max-cname-chain` | Maximum CNAME chain length | `16` | No |
| `validate-soa` | Validate SOA record parameters | `true` | No |

### Outputs

| Output | Description |
|--------|-------------|
| `validation-result` | Overall validation result: success, warning, or failure |
| `zones-checked` | Number of zones validated |
| `errors-found` | Number of errors found |
| `warnings-found` | Number of warnings found |
| `report-file` | Path to detailed validation report |

## RFC Compliance

This action validates DNS zone files against the following RFCs:

### Core DNS Specifications
- **RFC 1034** - Domain Names: Concepts and Facilities
- **RFC 1035** - Domain Names: Implementation and Specification
- **RFC 2181** - Clarifications to the DNS Specification

### Operational Best Practices
- **RFC 1912** - Common DNS Operational and Configuration Errors
- **RFC 2308** - Negative Caching of DNS Queries (DNS NCACHE)

### DNSSEC
- **RFC 4033** - DNS Security Introduction and Requirements
- **RFC 4034** - Resource Records for the DNS Security Extensions
- **RFC 4035** - Protocol Modifications for the DNS Security Extensions
- **RFC 5155** - DNS Security (DNSSEC) Hashed Authenticated Denial of Existence
- **RFC 8624** - Algorithm Implementation Requirements and Usage Guidance for DNSSEC

### Email Authentication
- **RFC 7208** - Sender Policy Framework (SPF)
- **RFC 6376** - DomainKeys Identified Mail (DKIM)
- **RFC 7489** - Domain-based Message Authentication, Reporting, and Conformance (DMARC)

### Certificate Authority Authorization
- **RFC 8659** - DNS Certification Authority Authorization (CAA) Resource Record

## Validation Checks

### Zone Structure
- ✅ Exactly one SOA record per zone
- ✅ Minimum number of NS records (RFC 1912 recommends 2+)
- ✅ SOA timing parameters validation
- ✅ Serial number format checking

### Record Validation
- ✅ A/AAAA record IP address format validation
- ✅ CNAME exclusivity (no other records at same label)
- ✅ MX record target validation (no CNAME targets)
- ✅ NS record target validation (no CNAME targets)
- ✅ PTR records in reverse zones

### RFC Compliance
- ✅ Label length limits (max 63 characters)
- ✅ FQDN length limits (max 255 characters)
- ✅ Valid character set checking
- ✅ TTL range validation
- ✅ Glue record validation

### Email Security
- ✅ SPF record validation (RFC 7208)
- ✅ DMARC record validation (RFC 7489)
- ✅ DKIM record presence

### DNSSEC (when enabled)
- ✅ DNSKEY records (KSK and ZSK)
- ✅ RRSIG signature validation
- ✅ NSEC/NSEC3 authenticated denial
- ✅ DS record validation
- ✅ Algorithm usage checking
- ✅ Signature coverage validation

### Certificate Authority
- ✅ CAA record validation (RFC 8659)
- ✅ CAA tag validation (issue, issuewild, iodef)

## Examples

### Example: Basic Validation

```yaml
- name: Validate DNS zones
  uses: grramos/action-named-checkzone@v2
  with:
    zone-dir: ./dns
```

### Example: Strict Mode with DNSSEC

```yaml
- name: Validate DNSSEC zones
  uses: grramos/action-named-checkzone@v2
  with:
    zone-dir: ./zones
    strict-mode: 'true'
    check-dnssec: 'true'
    fail-on-warning: 'true'
```

### Example: Custom Nameserver Requirements

```yaml
- name: Validate with 3+ nameservers
  uses: grramos/action-named-checkzone@v2
  with:
    zone-dir: ./zones
    min-nameservers: '3'
    check-glue: 'true'
```

### Example: JSON Output

```yaml
- name: Validate and generate JSON report
  uses: grramos/action-named-checkzone@v2
  with:
    zone-dir: ./zones
    output-format: 'json'

- name: Process validation results
  run: |
    cat /tmp/dns-validation-report.json | jq '.summary'
```

### Example: SARIF Output for Code Scanning

```yaml
- name: Validate DNS zones
  uses: grramos/action-named-checkzone@v2
  with:
    zone-dir: ./zones
    output-format: 'sarif'

- name: Upload to GitHub Code Scanning
  uses: github/codeql-action/upload-sarif@v3
  with:
    sarif_file: /tmp/dns-validation-report.sarif
```

## Zone File Format

Zone files should follow the standard BIND format and use the `db.` prefix:

```
zones/
├── db.example.com
├── db.test.org
└── db.192.0.2  (reverse zone)
```

### Example Zone File

```dns
$TTL 3600
$ORIGIN example.com.

@       IN      SOA     ns1.example.com. hostmaster.example.com. (
                        2024012701 ; Serial
                        7200       ; Refresh
                        3600       ; Retry
                        1209600    ; Expire
                        3600       ; Minimum
                        )

@       IN      NS      ns1.example.com.
@       IN      NS      ns2.example.com.

ns1     IN      A       192.0.2.1
ns2     IN      A       192.0.2.2

@       IN      A       192.0.2.10
www     IN      A       192.0.2.10

@       IN      MX      10 mail.example.com.
mail    IN      A       192.0.2.20

@       IN      TXT     "v=spf1 mx a -all"
@       IN      CAA     0 issue "letsencrypt.org"
```

## Error Messages

The action provides clear, actionable error messages:

```
[ERROR] Zone example.com failed validation:
  zone example.com/IN: No SOA record found (RFC 1035 requirement)

[WARNING] Only 1 NS record(s) found. RFC 1912 recommends at least 2 nameservers

[ERROR] MX record points to CNAME mail.example.com (RFC 2181 violation)
```

## Security

This action follows security best practices:

- ✅ Non-root Docker container execution
- ✅ Pinned base image with SHA256 digest
- ✅ Regular vulnerability scanning (Trivy)
- ✅ Automated dependency updates (Dependabot)
- ✅ SBOM (Software Bill of Materials) generation
- ✅ Minimal attack surface (no unnecessary packages)

See [SECURITY.md](SECURITY.md) for our security policy.

## Development

### Running Tests Locally

```bash
# Install dependencies
sudo apt-get install bind9-dnsutils

# Run test suite
./test/test.sh

# Test specific zone
named-checkzone example.com test/fixtures/valid/db.example.com
```

### Building Locally

```bash
# Build Docker image
docker build -t named-checkzone:local .

# Test the image
docker run --rm -v $(pwd)/test/fixtures/valid:/workspace \
  -e INPUT_ZONE_DIR=/workspace \
  named-checkzone:local
```

## Contributing

Contributions are welcome! Please see [CONTRIBUTING.md](CONTRIBUTING.md) for details.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Credits

- Original author: Gustavo Ramos
- Built with ISC BIND tools
- Enhanced with comprehensive RFC validation

## Support

- **Issues**: [GitHub Issues](https://github.com/grramos/action-named-checkzone/issues)
- **Discussions**: [GitHub Discussions](https://github.com/grramos/action-named-checkzone/discussions)

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for version history and changes.
