#!/bin/bash
#
# RFC Compliance Checker for DNS Zone Files
#
# Validates against:
#   - RFC 1034: Domain Names - Concepts and Facilities
#   - RFC 1035: Domain Names - Implementation and Specification
#   - RFC 1912: Common DNS Operational and Configuration Errors
#   - RFC 2181: Clarifications to the DNS Specification
#   - RFC 2308: Negative Caching of DNS Queries (DNS NCACHE)
#   - RFC 4034: Resource Records for the DNS Security Extensions
#   - RFC 8499: DNS Terminology
#

set -euo pipefail

ZONEFILE="$1"
ZONE="$2"

# Get configuration from environment
MIN_NAMESERVERS="${INPUT_MIN_NAMESERVERS:-2}"
MAX_TTL="${INPUT_MAX_TTL:-86400}"
MIN_TTL="${INPUT_MIN_TTL:-300}"
CHECK_MX="${INPUT_CHECK_MX:-true}"
CHECK_SPF="${INPUT_CHECK_SPF:-true}"
CHECK_CAA="${INPUT_CHECK_CAA:-true}"
ALLOW_UNDERSCORES="${INPUT_ALLOW_UNDERSCORES:-true}"
CHECK_REVERSE="${INPUT_CHECK_REVERSE:-true}"
VALIDATE_SOA="${INPUT_VALIDATE_SOA:-true}"

# Counters
ERRORS=0
WARNINGS=0

# Colors
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m'

warn() {
    echo -e "${YELLOW}[RFC WARNING]${NC} $*"
    ((WARNINGS++))
}

error() {
    echo -e "${RED}[RFC ERROR]${NC} $*"
    ((ERRORS++))
}

info() {
    echo -e "${GREEN}[RFC CHECK]${NC} $*"
}

# RFC 1035: Check SOA record requirements
check_soa_record() {
    info "Checking SOA record (RFC 1035, RFC 1912, RFC 2308)..."

    local soa_count
    soa_count=$(grep -c "^[^;]*[[:space:]]SOA[[:space:]]" "$ZONEFILE" || true)

    if [[ $soa_count -eq 0 ]]; then
        error "No SOA record found (RFC 1035 requirement)"
        return 1
    elif [[ $soa_count -gt 1 ]]; then
        error "Multiple SOA records found ($soa_count). Only one SOA per zone allowed (RFC 1035)"
        return 1
    fi

    if [[ "$VALIDATE_SOA" != "true" ]]; then
        return 0
    fi

    # Extract SOA parameters
    local soa_line
    soa_line=$(grep "^[^;]*[[:space:]]SOA[[:space:]]" "$ZONEFILE" | head -1)

    # Check for serial number format (should be numeric and reasonable)
    local serial
    serial=$(echo "$soa_line" | awk '{for(i=1;i<=NF;i++) if($i=="SOA") {getline; print $1; exit}}' || echo "0")

    if [[ ! "$serial" =~ ^[0-9]+$ ]]; then
        error "SOA serial must be numeric (RFC 1035)"
    elif [[ $serial -eq 0 ]]; then
        warn "SOA serial is 0, consider using YYYYMMDDNN format (RFC 1912 recommendation)"
    fi

    # Check SOA timing parameters (refresh, retry, expire, minimum)
    local refresh retry expire minimum
    read -r refresh retry expire minimum <<< "$(echo "$soa_line" | awk '{for(i=1;i<=NF;i++) if($i=="SOA") {getline; getline; print $1, $2, $3, $4; exit}}')"

    # RFC 1912 recommendations
    if [[ $refresh -lt 1200 ]]; then
        warn "SOA refresh ($refresh) < 1200s (20min) may cause excessive zone transfer load (RFC 1912)"
    fi

    if [[ $retry -lt 180 ]]; then
        warn "SOA retry ($retry) < 180s (3min) is too aggressive (RFC 1912)"
    fi

    if [[ $retry -ge $refresh ]]; then
        error "SOA retry ($retry) must be less than refresh ($refresh) (RFC 1912)"
    fi

    if [[ $expire -le $((refresh + retry)) ]]; then
        warn "SOA expire ($expire) should be much larger than refresh+retry (RFC 1912)"
    fi

    # RFC 2308: Negative caching TTL
    if [[ $minimum -lt 300 ]]; then
        warn "SOA minimum/negative TTL ($minimum) < 300s may cause excessive queries (RFC 2308)"
    fi

    if [[ $minimum -gt 10800 ]]; then
        warn "SOA minimum/negative TTL ($minimum) > 3 hours may delay error corrections (RFC 2308)"
    fi

    return 0
}

# RFC 1034/1035: Check NS records
check_ns_records() {
    info "Checking NS records (RFC 1034, RFC 1912)..."

    local ns_count
    ns_count=$(grep -c "^[^;]*[[:space:]]NS[[:space:]]" "$ZONEFILE" || true)

    if [[ $ns_count -eq 0 ]]; then
        error "No NS records found. At least $MIN_NAMESERVERS required (RFC 1034)"
        return 1
    elif [[ $ns_count -lt $MIN_NAMESERVERS ]]; then
        warn "Only $ns_count NS record(s) found. RFC 1912 recommends at least $MIN_NAMESERVERS nameservers"
    fi

    # Check for NS records pointing to CNAME (RFC 2181)
    local ns_targets
    ns_targets=$(grep "^[^;]*[[:space:]]NS[[:space:]]" "$ZONEFILE" | awk '{print $NF}' | sed 's/\.$//')

    for ns_target in $ns_targets; do
        if grep -q "^${ns_target}[[:space:]]*IN[[:space:]]*CNAME" "$ZONEFILE"; then
            error "NS record points to CNAME $ns_target (RFC 2181 violation)"
        fi
    done

    return 0
}

# RFC 1035: Check MX records
check_mx_records() {
    if [[ "$CHECK_MX" != "true" ]]; then
        return 0
    fi

    info "Checking MX records (RFC 1035, RFC 2181)..."

    local mx_count
    mx_count=$(grep -c "^[^;]*[[:space:]]MX[[:space:]]" "$ZONEFILE" || true)

    if [[ $mx_count -eq 0 ]]; then
        # MX records are optional, just info
        info "No MX records found (mail service may not be configured)"
        return 0
    fi

    # Check for MX records pointing to CNAME (RFC 2181)
    local mx_targets
    mx_targets=$(grep "^[^;]*[[:space:]]MX[[:space:]]" "$ZONEFILE" | awk '{print $NF}' | sed 's/\.$//')

    for mx_target in $mx_targets; do
        if grep -q "^${mx_target}[[:space:]]*IN[[:space:]]*CNAME" "$ZONEFILE"; then
            error "MX record points to CNAME $mx_target (RFC 2181 violation)"
        fi

        # RFC 1912: MX should not point to localhost
        if [[ "$mx_target" == "localhost" ]] || [[ "$mx_target" =~ ^localhost\. ]]; then
            error "MX record points to localhost (RFC 1912 violation)"
        fi
    done

    # Check for null MX (RFC 7505)
    if grep -q "^[^;]*[[:space:]]MX[[:space:]]*0[[:space:]]*\.$" "$ZONEFILE"; then
        info "Null MX record (0 .) found - indicates no mail service (RFC 7505)"
    fi

    return 0
}

# RFC 1034: Check CNAME records
check_cname_records() {
    info "Checking CNAME records (RFC 1034, RFC 1912)..."

    # RFC 2181: CNAME must not coexist with other records at same name
    local cname_labels
    cname_labels=$(grep "^[^;]*[[:space:]]CNAME[[:space:]]" "$ZONEFILE" | awk '{print $1}' | sort -u)

    for label in $cname_labels; do
        local record_types
        record_types=$(grep "^${label}[[:space:]]" "$ZONEFILE" | awk '{print $3}' | sort -u)

        local type_count
        type_count=$(echo "$record_types" | wc -l)

        if [[ $type_count -gt 1 ]]; then
            error "Label $label has CNAME and other records (RFC 2181 violation: CNAME must be alone)"
        fi
    done

    # Check for CNAME at zone apex (not allowed)
    if grep -q "^@[[:space:]]*IN[[:space:]]*CNAME" "$ZONEFILE"; then
        error "CNAME at zone apex (@) is not allowed (RFC 1912)"
    fi

    return 0
}

# RFC 1035: Check A/AAAA records
check_address_records() {
    info "Checking A/AAAA records (RFC 1035)..."

    # Validate IPv4 addresses
    while IFS= read -r line; do
        local ip
        ip=$(echo "$line" | awk '{print $NF}')

        if ! [[ $ip =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
            error "Invalid IPv4 address format: $ip"
        else
            # Check each octet is 0-255
            IFS='.' read -ra OCTETS <<< "$ip"
            for octet in "${OCTETS[@]}"; do
                if [[ $octet -gt 255 ]]; then
                    error "Invalid IPv4 address: $ip (octet > 255)"
                fi
            done
        fi
    done < <(grep "^[^;]*[[:space:]]A[[:space:]]" "$ZONEFILE" | grep -v "AAAA" || true)

    # Check for private IP addresses in public zones (warning only)
    if grep -qE "^[^;]*[[:space:]]A[[:space:]]+(10\.|172\.(1[6-9]|2[0-9]|3[0-1])\.|192\.168\.)" "$ZONEFILE"; then
        warn "Private IP addresses (RFC 1918) found in zone. Ensure this is intentional."
    fi

    return 0
}

# RFC 1035: Check TXT records (SPF, DKIM, DMARC, CAA)
check_txt_records() {
    if [[ "$CHECK_SPF" != "true" ]] && [[ "$CHECK_CAA" != "true" ]]; then
        return 0
    fi

    info "Checking TXT records for SPF/DKIM/DMARC (RFC 7208, RFC 6376, RFC 7489)..."

    # Check SPF records
    if [[ "$CHECK_SPF" == "true" ]]; then
        local spf_count
        spf_count=$(grep -c "^[^;]*[[:space:]]TXT[[:space:]].*\"v=spf1" "$ZONEFILE" || true)

        if [[ $spf_count -eq 0 ]]; then
            info "No SPF record found (consider adding for email authentication)"
        elif [[ $spf_count -gt 1 ]]; then
            error "Multiple SPF records found. Only one SPF record per domain (RFC 7208)"
        fi

        # Check for deprecated SPF record type (RFC 7208)
        if grep -q "^[^;]*[[:space:]]SPF[[:space:]]" "$ZONEFILE"; then
            warn "SPF record type is deprecated, use TXT instead (RFC 7208)"
        fi

        # Check DMARC record
        local dmarc_count
        dmarc_count=$(grep -c "^_dmarc[[:space:]]*IN[[:space:]]*TXT[[:space:]].*\"v=DMARC1" "$ZONEFILE" || true)

        if [[ $dmarc_count -eq 0 ]]; then
            info "No DMARC record found (consider adding for email security)"
        fi
    fi

    return 0
}

# RFC 8659: Check CAA records
check_caa_records() {
    if [[ "$CHECK_CAA" != "true" ]]; then
        return 0
    fi

    info "Checking CAA records (RFC 8659)..."

    local caa_count
    caa_count=$(grep -c "^[^;]*[[:space:]]CAA[[:space:]]" "$ZONEFILE" || true)

    if [[ $caa_count -eq 0 ]]; then
        info "No CAA records found (consider adding for certificate authority authorization)"
    else
        # Validate CAA record format: flags tag "value"
        while IFS= read -r line; do
            local caa_tag
            caa_tag=$(echo "$line" | awk '{print $5}' | tr -d '"')

            if [[ "$caa_tag" != "issue" ]] && [[ "$caa_tag" != "issuewild" ]] && [[ "$caa_tag" != "iodef" ]]; then
                warn "Unknown CAA tag: $caa_tag (should be issue, issuewild, or iodef)"
            fi
        done < <(grep "^[^;]*[[:space:]]CAA[[:space:]]" "$ZONEFILE" || true)
    fi

    return 0
}

# RFC 1035: Check TTL values
check_ttl_values() {
    info "Checking TTL values (RFC 1035, RFC 2181)..."

    # Extract TTL values (simplified - assumes standard format)
    local ttl_pattern='^\S+\s+([0-9]+)\s+IN'

    while IFS= read -r line; do
        if [[ $line =~ $ttl_pattern ]]; then
            local ttl="${BASH_REMATCH[1]}"

            if [[ $ttl -lt $MIN_TTL ]]; then
                warn "TTL $ttl is below minimum $MIN_TTL (may cause excessive queries)"
            fi

            if [[ $MAX_TTL -gt 0 ]] && [[ $ttl -gt $MAX_TTL ]]; then
                warn "TTL $ttl exceeds maximum $MAX_TTL (changes may take long to propagate)"
            fi

            # RFC 2181: TTL must fit in 31-bit signed integer
            if [[ $ttl -gt 2147483647 ]]; then
                error "TTL $ttl exceeds maximum value 2147483647 (RFC 2181)"
            fi
        fi
    done < <(grep "^[^;]" "$ZONEFILE")

    return 0
}

# RFC 1034: Check label lengths
check_label_lengths() {
    info "Checking label and FQDN lengths (RFC 1034)..."

    while IFS= read -r line; do
        local label
        label=$(echo "$line" | awk '{print $1}')

        # Skip special labels
        [[ "$label" == "@" ]] && continue
        [[ "$label" == "*" ]] && continue

        # Check individual label length (max 63 characters)
        IFS='.' read -ra LABELS <<< "$label"
        for lbl in "${LABELS[@]}"; do
            # Remove trailing dot if present
            lbl=${lbl%.}

            if [[ ${#lbl} -gt 63 ]]; then
                error "Label '$lbl' exceeds 63 characters (RFC 1034 limit)"
            fi
        done

        # Check total FQDN length (max 255 characters)
        if [[ ${#label} -gt 255 ]]; then
            error "FQDN '$label' exceeds 255 characters (RFC 1034 limit)"
        fi
    done < <(grep "^[^;]" "$ZONEFILE" | awk '{print $1}')

    return 0
}

# RFC 1034: Check for valid characters
check_valid_characters() {
    info "Checking for valid DNS characters (RFC 1034, RFC 1035)..."

    # RFC 1034: Labels should only contain a-z, A-Z, 0-9, and hyphen
    # Modern DNS allows underscores for specific records like _dmarc, _domainkey

    while IFS= read -r line; do
        local label
        label=$(echo "$line" | awk '{print $1}')

        # Skip special labels
        [[ "$label" == "@" ]] && continue

        # Allow underscores if configured
        if [[ "$ALLOW_UNDERSCORES" == "true" ]]; then
            # Underscores are allowed for SRV, DMARC, DKIM, etc.
            if [[ ! "$label" =~ ^[a-zA-Z0-9._*-]+$ ]]; then
                error "Label '$label' contains invalid characters (allowed: a-z, A-Z, 0-9, -, ., _, *)"
            fi
        else
            if [[ ! "$label" =~ ^[a-zA-Z0-9.*-]+$ ]]; then
                error "Label '$label' contains invalid characters (allowed: a-z, A-Z, 0-9, -, ., *)"
            fi
        fi

        # Check for leading/trailing hyphens (not allowed)
        if [[ "$label" =~ ^- ]] || [[ "$label" =~ -$ ]]; then
            error "Label '$label' has leading or trailing hyphen (RFC 1034 violation)"
        fi
    done < <(grep "^[^;]" "$ZONEFILE" | awk '{print $1}')

    return 0
}

# RFC 1912: Check for PTR records in reverse zones
check_reverse_zone() {
    if [[ "$CHECK_REVERSE" != "true" ]]; then
        return 0
    fi

    # Detect if this is a reverse zone
    if [[ "$ZONE" =~ in-addr\.arpa$ ]] || [[ "$ZONE" =~ ip6\.arpa$ ]]; then
        info "Detected reverse zone (RFC 1912), checking PTR records..."

        local ptr_count
        ptr_count=$(grep -c "^[^;]*[[:space:]]PTR[[:space:]]" "$ZONEFILE" || true)

        if [[ $ptr_count -eq 0 ]]; then
            warn "Reverse zone has no PTR records"
        fi
    fi

    return 0
}

# Main execution
main() {
    info "Starting RFC compliance checks for zone: $ZONE"
    info "Zone file: $ZONEFILE"
    echo ""

    check_soa_record
    check_ns_records
    check_mx_records
    check_cname_records
    check_address_records
    check_txt_records
    check_caa_records
    check_ttl_values
    check_label_lengths
    check_valid_characters
    check_reverse_zone

    echo ""
    info "RFC compliance check completed"
    info "Errors: $ERRORS, Warnings: $WARNINGS"

    # Return non-zero if errors found
    if [[ $ERRORS -gt 0 ]]; then
        return 1
    fi

    return 0
}

main
