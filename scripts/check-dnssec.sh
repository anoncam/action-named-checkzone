#!/bin/bash
#
# DNSSEC Validation Script
#
# Validates DNSSEC-related records according to:
#   - RFC 4033: DNS Security Introduction and Requirements
#   - RFC 4034: Resource Records for the DNS Security Extensions
#   - RFC 4035: Protocol Modifications for the DNS Security Extensions
#   - RFC 5155: DNS Security (DNSSEC) Hashed Authenticated Denial of Existence
#   - RFC 6840: Clarifications and Implementation Notes for DNSSEC
#

set -euo pipefail

ZONEFILE="$1"
ZONE="$2"

# Colors
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

# Counters
ERRORS=0
WARNINGS=0

warn() {
    echo -e "${YELLOW}[DNSSEC WARNING]${NC} $*"
    ((WARNINGS++))
}

error() {
    echo -e "${RED}[DNSSEC ERROR]${NC} $*"
    ((ERRORS++))
}

info() {
    echo -e "${BLUE}[DNSSEC CHECK]${NC} $*"
}

# Check for DNSSEC records
check_dnssec_presence() {
    info "Checking for DNSSEC records..."

    local has_dnskey has_rrsig has_nsec has_nsec3 has_ds
    has_dnskey=$(grep -c "^[^;]*[[:space:]]DNSKEY[[:space:]]" "$ZONEFILE" || true)
    has_rrsig=$(grep -c "^[^;]*[[:space:]]RRSIG[[:space:]]" "$ZONEFILE" || true)
    has_nsec=$(grep -c "^[^;]*[[:space:]]NSEC[[:space:]]" "$ZONEFILE" || true)
    has_nsec3=$(grep -c "^[^;]*[[:space:]]NSEC3[[:space:]]" "$ZONEFILE" || true)
    has_ds=$(grep -c "^[^;]*[[:space:]]DS[[:space:]]" "$ZONEFILE" || true)

    if [[ $has_dnskey -eq 0 ]] && [[ $has_rrsig -eq 0 ]]; then
        info "No DNSSEC records found - zone is not signed"
        return 0
    fi

    info "DNSSEC records detected:"
    info "  DNSKEY: $has_dnskey"
    info "  RRSIG: $has_rrsig"
    info "  NSEC: $has_nsec"
    info "  NSEC3: $has_nsec3"
    info "  DS: $has_ds"

    return 1  # Indicates DNSSEC is present, continue checks
}

# RFC 4034: Validate DNSKEY records
check_dnskey_records() {
    info "Validating DNSKEY records (RFC 4034)..."

    local dnskey_count
    dnskey_count=$(grep -c "^[^;]*[[:space:]]DNSKEY[[:space:]]" "$ZONEFILE" || true)

    if [[ $dnskey_count -eq 0 ]]; then
        error "DNSSEC signatures present but no DNSKEY records found"
        return 1
    fi

    # Check for at least one ZSK (Zone Signing Key) and one KSK (Key Signing Key)
    local has_ksk has_zsk
    has_ksk=$(grep "^[^;]*[[:space:]]DNSKEY[[:space:]]*257" "$ZONEFILE" | wc -l || true)
    has_zsk=$(grep "^[^;]*[[:space:]]DNSKEY[[:space:]]*256" "$ZONEFILE" | wc -l || true)

    if [[ $has_ksk -eq 0 ]]; then
        warn "No KSK (Key Signing Key with flag 257) found"
    fi

    if [[ $has_zsk -eq 0 ]]; then
        warn "No ZSK (Zone Signing Key with flag 256) found"
    fi

    # Check algorithm usage (RFC 8624)
    while IFS= read -r line; do
        local algorithm
        algorithm=$(echo "$line" | awk '{print $5}')

        case $algorithm in
            1|3|6|12)
                warn "DNSKEY uses deprecated algorithm $algorithm (RFC 8624)"
                ;;
            5|7|8|10|13|14|15|16)
                info "DNSKEY uses approved algorithm $algorithm"
                ;;
            *)
                warn "DNSKEY uses unknown algorithm $algorithm"
                ;;
        esac
    done < <(grep "^[^;]*[[:space:]]DNSKEY[[:space:]]" "$ZONEFILE" || true)

    return 0
}

# RFC 4034: Validate RRSIG records
check_rrsig_records() {
    info "Validating RRSIG records (RFC 4034)..."

    local rrsig_count
    rrsig_count=$(grep -c "^[^;]*[[:space:]]RRSIG[[:space:]]" "$ZONEFILE" || true)

    if [[ $rrsig_count -eq 0 ]]; then
        error "DNSKEY present but no RRSIG records found - zone appears unsigned"
        return 1
    fi

    # Check that important record types are signed
    local record_types=("SOA" "NS" "DNSKEY")

    for rtype in "${record_types[@]}"; do
        if ! grep -q "^[^;]*[[:space:]]RRSIG[[:space:]]*$rtype" "$ZONEFILE"; then
            error "No RRSIG signature found for $rtype records (RFC 4034 requirement)"
        fi
    done

    # Check signature expiration (basic check - just look for the field)
    while IFS= read -r line; do
        local expiration inception
        expiration=$(echo "$line" | awk '{print $5}')
        inception=$(echo "$line" | awk '{print $6}')

        # Very basic check - just ensure they're present and numeric
        if [[ ! "$expiration" =~ ^[0-9]+$ ]] || [[ ! "$inception" =~ ^[0-9]+$ ]]; then
            warn "RRSIG has invalid expiration or inception timestamps"
        fi

        # Check inception is before expiration
        if [[ "$inception" -ge "$expiration" ]]; then
            error "RRSIG inception time ($inception) is not before expiration time ($expiration)"
        fi
    done < <(grep "^[^;]*[[:space:]]RRSIG[[:space:]]" "$ZONEFILE" || true)

    return 0
}

# RFC 4034/5155: Validate NSEC/NSEC3 records
check_nsec_records() {
    info "Validating NSEC/NSEC3 records (RFC 4034, RFC 5155)..."

    local nsec_count nsec3_count
    nsec_count=$(grep -c "^[^;]*[[:space:]]NSEC[[:space:]]" "$ZONEFILE" || true)
    nsec3_count=$(grep -c "^[^;]*[[:space:]]NSEC3[[:space:]]" "$ZONEFILE" || true)

    if [[ $nsec_count -eq 0 ]] && [[ $nsec3_count -eq 0 ]]; then
        error "No NSEC or NSEC3 records found - authenticated denial of existence missing"
        return 1
    fi

    if [[ $nsec_count -gt 0 ]] && [[ $nsec3_count -gt 0 ]]; then
        warn "Both NSEC and NSEC3 records present - typically only one should be used"
    fi

    if [[ $nsec_count -gt 0 ]]; then
        info "Using NSEC for authenticated denial of existence (RFC 4034)"
    fi

    if [[ $nsec3_count -gt 0 ]]; then
        info "Using NSEC3 for authenticated denial of existence (RFC 5155)"

        # Check NSEC3PARAM record
        if ! grep -q "^[^;]*[[:space:]]NSEC3PARAM[[:space:]]" "$ZONEFILE"; then
            warn "NSEC3 records present but no NSEC3PARAM record found"
        fi
    fi

    return 0
}

# RFC 4034: Validate DS records
check_ds_records() {
    info "Checking DS records (RFC 4034)..."

    local ds_count
    ds_count=$(grep -c "^[^;]*[[:space:]]DS[[:space:]]" "$ZONEFILE" || true)

    if [[ $ds_count -eq 0 ]]; then
        info "No DS records found (DS records are needed for chain of trust to parent zone)"
        return 0
    fi

    # Check DS digest algorithms (RFC 8624)
    while IFS= read -r line; do
        local digest_type
        digest_type=$(echo "$line" | awk '{print $6}')

        case $digest_type in
            1)
                warn "DS record uses SHA-1 (digest type 1) which is deprecated (RFC 8624)"
                ;;
            2)
                info "DS record uses SHA-256 (digest type 2) - recommended"
                ;;
            4)
                info "DS record uses SHA-384 (digest type 4) - recommended"
                ;;
            *)
                warn "DS record uses unknown digest type $digest_type"
                ;;
        esac
    done < <(grep "^[^;]*[[:space:]]DS[[:space:]]" "$ZONEFILE" || true)

    return 0
}

# Check for DNSSEC-related configuration issues
check_dnssec_config() {
    info "Checking DNSSEC configuration consistency..."

    # Check if SOA and NS records are signed
    local soa_signed ns_signed
    soa_signed=$(grep -c "^[^;]*[[:space:]]RRSIG[[:space:]]*SOA" "$ZONEFILE" || true)
    ns_signed=$(grep -c "^[^;]*[[:space:]]RRSIG[[:space:]]*NS" "$ZONEFILE" || true)

    if [[ $soa_signed -eq 0 ]]; then
        error "SOA record is not signed (RRSIG SOA missing)"
    fi

    if [[ $ns_signed -eq 0 ]]; then
        error "NS records are not signed (RRSIG NS missing)"
    fi

    # Check for unsigned delegations
    local ns_records
    ns_records=$(grep "^[^;]*[[:space:]]NS[[:space:]]" "$ZONEFILE" | grep -v "^@" | awk '{print $1}' | sort -u || true)

    for ns_label in $ns_records; do
        # This is a delegation - check for DS record
        if ! grep -q "^${ns_label}[[:space:]]*IN[[:space:]]*DS" "$ZONEFILE"; then
            info "Delegation $ns_label has no DS record (unsigned delegation)"
        fi
    done

    return 0
}

# Validate DNSSEC signature coverage
check_signature_coverage() {
    info "Checking DNSSEC signature coverage..."

    # Get all unique record types
    local record_types
    record_types=$(grep "^[^;]" "$ZONEFILE" | awk '{print $3}' | sort -u | grep -v "^RRSIG$" || true)

    # Check if each record type has a corresponding RRSIG
    for rtype in $record_types; do
        if [[ "$rtype" != "NSEC" ]] && [[ "$rtype" != "NSEC3" ]]; then
            if ! grep -q "^[^;]*[[:space:]]RRSIG[[:space:]]*$rtype" "$ZONEFILE"; then
                warn "Record type $rtype may not be signed (no RRSIG $rtype found)"
            fi
        fi
    done

    return 0
}

# Main execution
main() {
    info "Starting DNSSEC validation for zone: $ZONE"
    info "Zone file: $ZONEFILE"
    echo ""

    # First check if DNSSEC is enabled
    if check_dnssec_presence; then
        info "Zone is not DNSSEC-signed, skipping DNSSEC validation"
        return 0
    fi

    # Run DNSSEC-specific checks
    check_dnskey_records
    check_rrsig_records
    check_nsec_records
    check_ds_records
    check_dnssec_config
    check_signature_coverage

    echo ""
    info "DNSSEC validation completed"
    info "Errors: $ERRORS, Warnings: $WARNINGS"

    # Return non-zero if errors found
    if [[ $ERRORS -gt 0 ]]; then
        return 1
    fi

    return 0
}

main
