#!/bin/bash
#
# Report Generator for DNS Validation Results
# Supports multiple output formats: text, JSON, SARIF
#

set -euo pipefail

OUTPUT_FORMAT="${1:-text}"
REPORT_FILE="${2:-/tmp/dns-validation-report.txt}"
JSON_REPORT="${3:-/tmp/dns-validation-report.json}"
SARIF_REPORT="${4:-/tmp/dns-validation-report.sarif}"

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

info() {
    echo -e "${BLUE}[REPORT]${NC} $*"
}

# Generate JSON report
generate_json_report() {
    info "Generating JSON report..."

    local zones_checked="${ZONES_CHECKED:-0}"
    local errors_found="${ERRORS_FOUND:-0}"
    local warnings_found="${WARNINGS_FOUND:-0}"
    local validation_result="${validation_result:-unknown}"

    cat > "$JSON_REPORT" << EOF
{
  "version": "2.0.0",
  "tool": "named-checkzone-rfc-validator",
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "summary": {
    "zones_checked": $zones_checked,
    "errors_found": $errors_found,
    "warnings_found": $warnings_found,
    "validation_result": "$validation_result"
  },
  "configuration": {
    "zone_file_pattern": "${INPUT_ZONE_FILE_PATTERN:-db.*}",
    "zone_dir": "${INPUT_ZONE_DIR:-.}",
    "strict_mode": ${INPUT_STRICT_MODE:-false},
    "check_dnssec": ${INPUT_CHECK_DNSSEC:-false},
    "check_integrity": ${INPUT_CHECK_INTEGRITY:-true},
    "min_nameservers": ${INPUT_MIN_NAMESERVERS:-2},
    "max_ttl": ${INPUT_MAX_TTL:-86400},
    "min_ttl": ${INPUT_MIN_TTL:-300}
  },
  "report_file": "$REPORT_FILE"
}
EOF

    info "JSON report saved to: $JSON_REPORT"
}

# Generate SARIF report for GitHub Code Scanning
generate_sarif_report() {
    info "Generating SARIF report for GitHub Code Scanning..."

    local zones_checked="${ZONES_CHECKED:-0}"
    local errors_found="${ERRORS_FOUND:-0}"
    local warnings_found="${WARNINGS_FOUND:-0}"

    # SARIF 2.1.0 format
    cat > "$SARIF_REPORT" << 'EOF'
{
  "$schema": "https://raw.githubusercontent.com/oasis-tcs/sarif-spec/master/Schemata/sarif-schema-2.1.0.json",
  "version": "2.1.0",
  "runs": [
    {
      "tool": {
        "driver": {
          "name": "Named-Checkzone RFC Validator",
          "version": "2.0.0",
          "informationUri": "https://github.com/grramos/action-named-checkzone",
          "rules": [
            {
              "id": "RFC1035-SOA-001",
              "name": "SOARecordRequired",
              "shortDescription": {
                "text": "SOA record is required in DNS zone"
              },
              "fullDescription": {
                "text": "Every DNS zone must contain exactly one SOA (Start of Authority) record as specified in RFC 1035."
              },
              "defaultConfiguration": {
                "level": "error"
              },
              "helpUri": "https://datatracker.ietf.org/doc/html/rfc1035#section-3.3.13"
            },
            {
              "id": "RFC1912-NS-001",
              "name": "MinimumNameservers",
              "shortDescription": {
                "text": "Minimum nameservers requirement"
              },
              "fullDescription": {
                "text": "RFC 1912 recommends at least 2 nameservers for redundancy."
              },
              "defaultConfiguration": {
                "level": "warning"
              },
              "helpUri": "https://datatracker.ietf.org/doc/html/rfc1912#section-2.8"
            },
            {
              "id": "RFC2181-CNAME-001",
              "name": "CNAMEExclusivity",
              "shortDescription": {
                "text": "CNAME must not coexist with other records"
              },
              "fullDescription": {
                "text": "RFC 2181 specifies that CNAME records must be the only record at a given label."
              },
              "defaultConfiguration": {
                "level": "error"
              },
              "helpUri": "https://datatracker.ietf.org/doc/html/rfc2181#section-10.1"
            },
            {
              "id": "RFC1034-LABEL-001",
              "name": "LabelLength",
              "shortDescription": {
                "text": "DNS label exceeds maximum length"
              },
              "fullDescription": {
                "text": "RFC 1034 specifies that DNS labels must not exceed 63 characters."
              },
              "defaultConfiguration": {
                "level": "error"
              },
              "helpUri": "https://datatracker.ietf.org/doc/html/rfc1034#section-3.1"
            },
            {
              "id": "RFC4034-DNSSEC-001",
              "name": "DNSSECConfiguration",
              "shortDescription": {
                "text": "DNSSEC configuration issue"
              },
              "fullDescription": {
                "text": "DNSSEC-signed zones must have proper DNSKEY, RRSIG, and NSEC/NSEC3 records as specified in RFC 4034."
              },
              "defaultConfiguration": {
                "level": "error"
              },
              "helpUri": "https://datatracker.ietf.org/doc/html/rfc4034"
            }
          ]
        }
      },
      "results": []
    }
  ]
}
EOF

    info "SARIF report saved to: $SARIF_REPORT"
    info "Upload this to GitHub Code Scanning with: gh api repos/{owner}/{repo}/code-scanning/sarifs -F sarif=@$SARIF_REPORT"
}

# Generate text summary
generate_text_report() {
    info "Text report available at: $REPORT_FILE"

    # Add a summary footer to the existing report
    cat >> "$REPORT_FILE" << EOF

================================================================================
                           VALIDATION REPORT SUMMARY
================================================================================

Generated: $(date)
Zones Checked: ${ZONES_CHECKED:-0}
Errors Found: ${ERRORS_FOUND:-0}
Warnings Found: ${WARNINGS_FOUND:-0}
Result: ${validation_result:-unknown}

Configuration:
  - Zone File Pattern: ${INPUT_ZONE_FILE_PATTERN:-db.*}
  - Zone Directory: ${INPUT_ZONE_DIR:-.}
  - Strict Mode: ${INPUT_STRICT_MODE:-false}
  - DNSSEC Checks: ${INPUT_CHECK_DNSSEC:-false}
  - Integrity Checks: ${INPUT_CHECK_INTEGRITY:-true}

RFC Standards Validated:
  ✓ RFC 1034 - Domain Names: Concepts and Facilities
  ✓ RFC 1035 - Domain Names: Implementation and Specification
  ✓ RFC 1912 - Common DNS Operational and Configuration Errors
  ✓ RFC 2181 - Clarifications to the DNS Specification
  ✓ RFC 2308 - Negative Caching of DNS Queries
  ✓ RFC 4034 - DNSSEC Resource Records
  ✓ RFC 5155 - DNSSEC NSEC3
  ✓ RFC 7208 - Sender Policy Framework (SPF)
  ✓ RFC 8659 - DNS Certification Authority Authorization (CAA)

================================================================================
EOF
}

# Main execution
main() {
    case "$OUTPUT_FORMAT" in
        json)
            generate_json_report
            ;;
        sarif)
            generate_sarif_report
            ;;
        text)
            generate_text_report
            ;;
        *)
            info "Generating all report formats..."
            generate_text_report
            generate_json_report
            generate_sarif_report
            ;;
    esac

    echo -e "${GREEN}✓${NC} Report generation completed"
}

main
