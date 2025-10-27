#!/bin/bash
#
# Test runner for Named-Checkzone RFC Validator
# Tests various zone files and validates expected outcomes
#

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

log_info() {
    echo -e "${BLUE}[INFO]${NC} $*"
}

log_success() {
    echo -e "${GREEN}[PASS]${NC} $*"
    ((TESTS_PASSED++))
}

log_failure() {
    echo -e "${RED}[FAIL]${NC} $*"
    ((TESTS_FAILED++))
}

print_header() {
    cat << "EOF"
╔═══════════════════════════════════════════════════════════════╗
║           DNS Zone Validator - Test Suite                    ║
╚═══════════════════════════════════════════════════════════════╝
EOF
}

# Test valid zone files
test_valid_zones() {
    log_info "Testing valid zone files..."
    echo ""

    local valid_dir="$SCRIPT_DIR/fixtures/valid"

    for zonefile in "$valid_dir"/db.*; do
        ((TESTS_RUN++))
        local zone
        zone=$(basename "$zonefile" | sed 's/^db\.//')

        log_info "Testing: $zone (expected: PASS)"

        if named-checkzone -q "$zone" "$zonefile" 2>&1; then
            log_success "Zone $zone validated successfully"
        else
            log_failure "Zone $zone failed validation (expected to pass)"
        fi
        echo ""
    done
}

# Test invalid zone files
test_invalid_zones() {
    log_info "Testing invalid zone files..."
    echo ""

    local invalid_dir="$SCRIPT_DIR/fixtures/invalid"

    for zonefile in "$invalid_dir"/db.*; do
        ((TESTS_RUN++))
        local zone
        zone=$(basename "$zonefile" | sed 's/^db\.//')

        log_info "Testing: $zone (expected: FAIL or WARN)"

        if named-checkzone -q "$zone" "$zonefile" 2>&1; then
            log_failure "Zone $zone passed validation (expected to fail)"
        else
            log_success "Zone $zone correctly identified as invalid"
        fi
        echo ""
    done
}

# Test DNSSEC zones
test_dnssec_zones() {
    log_info "Testing DNSSEC-enabled zones..."
    echo ""

    local dnssec_dir="$SCRIPT_DIR/fixtures/dnssec"

    if [[ ! -d "$dnssec_dir" ]] || [[ -z "$(ls -A "$dnssec_dir" 2>/dev/null)" ]]; then
        log_info "No DNSSEC test zones found, skipping"
        return 0
    fi

    for zonefile in "$dnssec_dir"/db.*; do
        ((TESTS_RUN++))
        local zone
        zone=$(basename "$zonefile" | sed 's/^db\.//')

        log_info "Testing DNSSEC zone: $zone"

        if named-checkzone -q "$zone" "$zonefile" 2>&1; then
            log_success "DNSSEC zone $zone validated successfully"
        else
            log_failure "DNSSEC zone $zone failed validation"
        fi
        echo ""
    done
}

# Test RFC compliance checker
test_rfc_compliance() {
    log_info "Testing RFC compliance checker..."
    echo ""

    if [[ ! -f "$PROJECT_ROOT/scripts/check-rfc-compliance.sh" ]]; then
        log_info "RFC compliance checker not found, skipping"
        return 0
    fi

    local test_zone="$SCRIPT_DIR/fixtures/valid/db.example.com"

    if [[ -f "$test_zone" ]]; then
        ((TESTS_RUN++))

        log_info "Running RFC compliance checks on example.com"

        # Set required environment variables
        export INPUT_MIN_NAMESERVERS=2
        export INPUT_MAX_TTL=86400
        export INPUT_MIN_TTL=300
        export INPUT_CHECK_MX=true
        export INPUT_CHECK_SPF=true
        export INPUT_CHECK_CAA=true
        export INPUT_ALLOW_UNDERSCORES=true
        export INPUT_CHECK_REVERSE=true
        export INPUT_VALIDATE_SOA=true

        if bash "$PROJECT_ROOT/scripts/check-rfc-compliance.sh" "$test_zone" "example.com"; then
            log_success "RFC compliance checks passed"
        else
            log_failure "RFC compliance checks failed"
        fi
        echo ""
    fi
}

# Test script syntax
test_script_syntax() {
    log_info "Testing script syntax..."
    echo ""

    local scripts=(
        "$PROJECT_ROOT/docker-entrypoint.sh"
        "$PROJECT_ROOT/scripts/check-rfc-compliance.sh"
        "$PROJECT_ROOT/scripts/check-dnssec.sh"
        "$PROJECT_ROOT/scripts/generate-report.sh"
    )

    for script in "${scripts[@]}"; do
        if [[ -f "$script" ]]; then
            ((TESTS_RUN++))
            log_info "Checking syntax: $(basename "$script")"

            if bash -n "$script" 2>&1; then
                log_success "$(basename "$script") syntax is valid"
            else
                log_failure "$(basename "$script") has syntax errors"
            fi
        fi
    done
    echo ""
}

# Print summary
print_summary() {
    echo ""
    echo "═══════════════════════════════════════════════════════════════"
    echo "                      TEST SUMMARY                             "
    echo "═══════════════════════════════════════════════════════════════"
    echo "Total tests run: $TESTS_RUN"
    echo -e "${GREEN}Tests passed: $TESTS_PASSED${NC}"
    echo -e "${RED}Tests failed: $TESTS_FAILED${NC}"
    echo "═══════════════════════════════════════════════════════════════"

    if [[ $TESTS_FAILED -eq 0 ]]; then
        echo -e "${GREEN}✓ All tests passed!${NC}"
        return 0
    else
        echo -e "${RED}✗ Some tests failed${NC}"
        return 1
    fi
}

# Main execution
main() {
    print_header
    echo ""

    # Check for required tools
    if ! command -v named-checkzone &> /dev/null; then
        echo -e "${RED}ERROR:${NC} named-checkzone not found. Please install bind9-dnsutils."
        exit 1
    fi

    log_info "Starting test suite..."
    echo ""

    test_script_syntax
    test_valid_zones
    test_invalid_zones
    test_dnssec_zones
    test_rfc_compliance

    print_summary
}

main "$@"
