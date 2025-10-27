#!/bin/bash
#
# DNS Zone File Validation Entrypoint
# RFC-compliant validation for BIND zone files
#
# Supports: RFC 1034, 1035, 1912, 2181, 2308, 4034, 5936, 7766, 8499
#

set -euo pipefail

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Global counters
ZONES_CHECKED=0
ERRORS_FOUND=0
WARNINGS_FOUND=0
EXIT_CODE=0

# Read inputs from environment (GitHub Actions sets these as INPUT_*)
ZONE_FILE_PATTERN="${INPUT_ZONE_FILE_PATTERN:-db.*}"
ZONE_DIR="${INPUT_ZONE_DIR:-.}"
STRICT_MODE="${INPUT_STRICT_MODE:-false}"
CHECK_DNSSEC="${INPUT_CHECK_DNSSEC:-false}"
CHECK_INTEGRITY="${INPUT_CHECK_INTEGRITY:-true}"
MIN_NAMESERVERS="${INPUT_MIN_NAMESERVERS:-2}"
MAX_TTL="${INPUT_MAX_TTL:-86400}"
MIN_TTL="${INPUT_MIN_TTL:-300}"
FAIL_ON_WARNING="${INPUT_FAIL_ON_WARNING:-false}"
OUTPUT_FORMAT="${INPUT_OUTPUT_FORMAT:-text}"
CHECK_GLUE="${INPUT_CHECK_GLUE:-true}"
CHECK_MX="${INPUT_CHECK_MX:-true}"
CHECK_SPF="${INPUT_CHECK_SPF:-true}"
CHECK_CAA="${INPUT_CHECK_CAA:-true}"
ALLOW_UNDERSCORES="${INPUT_ALLOW_UNDERSCORES:-true}"
CHECK_REVERSE="${INPUT_CHECK_REVERSE:-true}"
MAX_CNAME_CHAIN="${INPUT_MAX_CNAME_CHAIN:-16}"
VALIDATE_SOA="${INPUT_VALIDATE_SOA:-true}"

# Report file
REPORT_FILE="/tmp/dns-validation-report.txt"
JSON_REPORT="/tmp/dns-validation-report.json"
SARIF_REPORT="/tmp/dns-validation-report.sarif"

# Initialize report
> "$REPORT_FILE"
echo "[]" > "$JSON_REPORT"

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $*" | tee -a "$REPORT_FILE"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $*" | tee -a "$REPORT_FILE"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $*" | tee -a "$REPORT_FILE"
    ((WARNINGS_FOUND++))
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $*" | tee -a "$REPORT_FILE"
    ((ERRORS_FOUND++))
}

# Banner
print_banner() {
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║         DNS Zone File Validator - RFC Compliance             ║
║                   Enhanced for CI/CD                          ║
╚═══════════════════════════════════════════════════════════════╝
EOF
}

# Check if required tools are available
check_dependencies() {
    log_info "Checking dependencies..."

    local missing_deps=0

    if ! command -v named-checkzone &> /dev/null; then
        log_error "named-checkzone is not installed"
        missing_deps=1
    fi

    if [[ "$CHECK_DNSSEC" == "true" ]] && ! command -v named-checkconf &> /dev/null; then
        log_warning "named-checkconf not found, DNSSEC checks may be limited"
    fi

    if [[ $missing_deps -eq 1 ]]; then
        log_error "Missing required dependencies. Please install bind9-dnsutils."
        exit 1
    fi

    log_success "All required dependencies found"
}

# Validate a single zone file
validate_zone_file() {
    local zonefile="$1"
    local zone="$2"
    local result=0

    log_info "Validating zone: $zone (file: $zonefile)"

    # Build named-checkzone flags based on configuration
    local checkzone_flags="-i local"

    if [[ "$CHECK_INTEGRITY" == "true" ]]; then
        checkzone_flags="$checkzone_flags -k fail -n fail -m fail -M fail"
    fi

    if [[ "$STRICT_MODE" == "true" ]]; then
        checkzone_flags="$checkzone_flags -w fail"
    else
        checkzone_flags="$checkzone_flags -w warn"
    fi

    # Run named-checkzone
    local temp_output
    temp_output=$(mktemp)

    if named-checkzone $checkzone_flags "$zone" "$zonefile" &> "$temp_output"; then
        log_success "Zone $zone passed basic syntax validation"
    else
        log_error "Zone $zone failed validation:"
        cat "$temp_output" | while IFS= read -r line; do
            log_error "  $line"
        done
        result=1
    fi

    # Run RFC compliance checks
    if [[ -f /usr/local/bin/check-rfc-compliance.sh ]]; then
        if ! /usr/local/bin/check-rfc-compliance.sh "$zonefile" "$zone"; then
            result=1
        fi
    fi

    # Run DNSSEC checks if enabled
    if [[ "$CHECK_DNSSEC" == "true" ]] && [[ -f /usr/local/bin/check-dnssec.sh ]]; then
        if ! /usr/local/bin/check-dnssec.sh "$zonefile" "$zone"; then
            result=1
        fi
    fi

    rm -f "$temp_output"
    return $result
}

# Extract zone name from filename
extract_zone_name() {
    local filename="$1"
    local basename
    basename=$(basename "$filename")

    # Remove 'db.' prefix if present
    if [[ "$basename" =~ ^db\. ]]; then
        echo "${basename#db.}"
    else
        # Try to extract from file content (SOA record)
        local soa_zone
        soa_zone=$(grep -m1 "^[^;]*SOA" "$filename" | awk '{print $1}' | sed 's/\.$//')
        if [[ -n "$soa_zone" ]] && [[ "$soa_zone" != "@" ]]; then
            echo "$soa_zone"
        else
            # Fallback to filename
            echo "$basename"
        fi
    fi
}

# Main validation loop
main() {
    print_banner

    log_info "Starting DNS zone validation"
    log_info "Zone directory: $ZONE_DIR"
    log_info "Zone file pattern: $ZONE_FILE_PATTERN"
    log_info "Strict mode: $STRICT_MODE"
    log_info "DNSSEC checks: $CHECK_DNSSEC"
    log_info ""

    check_dependencies

    # Change to zone directory
    cd "$ZONE_DIR" || {
        log_error "Cannot access directory: $ZONE_DIR"
        exit 1
    }

    # Find all zone files
    local zone_files
    if ! zone_files=$(find . -type f -name "$ZONE_FILE_PATTERN" 2>/dev/null); then
        log_error "No zone files found matching pattern: $ZONE_FILE_PATTERN"
        exit 1
    fi

    if [[ -z "$zone_files" ]]; then
        log_warning "No zone files found matching pattern: $ZONE_FILE_PATTERN"
        echo "::set-output name=validation-result::warning"
        echo "::set-output name=zones-checked::0"
        echo "::set-output name=errors-found::0"
        echo "::set-output name=warnings-found::1"
        exit 0
    fi

    # Process each zone file
    while IFS= read -r zonefile; do
        [[ -z "$zonefile" ]] && continue

        local zone
        zone=$(extract_zone_name "$zonefile")

        ((ZONES_CHECKED++))

        if ! validate_zone_file "$zonefile" "$zone"; then
            EXIT_CODE=1
        fi

        echo ""
    done <<< "$zone_files"

    # Generate summary
    log_info "═══════════════════════════════════════════════════════════════"
    log_info "Validation Summary:"
    log_info "  Zones checked: $ZONES_CHECKED"
    log_info "  Errors found: $ERRORS_FOUND"
    log_info "  Warnings found: $WARNINGS_FOUND"
    log_info "═══════════════════════════════════════════════════════════════"

    # Determine final result
    local validation_result="success"

    if [[ $ERRORS_FOUND -gt 0 ]]; then
        validation_result="failure"
        EXIT_CODE=1
    elif [[ $WARNINGS_FOUND -gt 0 ]]; then
        validation_result="warning"
        if [[ "$FAIL_ON_WARNING" == "true" ]]; then
            EXIT_CODE=1
        fi
    fi

    # Output GitHub Actions outputs
    echo "::set-output name=validation-result::$validation_result"
    echo "::set-output name=zones-checked::$ZONES_CHECKED"
    echo "::set-output name=errors-found::$ERRORS_FOUND"
    echo "::set-output name=warnings-found::$WARNINGS_FOUND"
    echo "::set-output name=report-file::$REPORT_FILE"

    # Generate reports in requested format
    if [[ -f /usr/local/bin/generate-report.sh ]]; then
        /usr/local/bin/generate-report.sh "$OUTPUT_FORMAT" "$REPORT_FILE" "$JSON_REPORT" "$SARIF_REPORT"
    fi

    # Final status
    if [[ $EXIT_CODE -eq 0 ]]; then
        log_success "All validations passed!"
    else
        log_error "Validation failed with errors"
    fi

    exit $EXIT_CODE
}

# Run main function
main "$@"
