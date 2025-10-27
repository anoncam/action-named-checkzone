; Invalid: Bad SOA parameters (RFC 1912 violations)
;
$TTL 3600
$ORIGIN bad-soa-params.com.

; SOA with problematic timing parameters
@       IN      SOA     ns1.bad-soa-params.com. admin.bad-soa-params.com. (
                        0          ; Serial = 0 (warning)
                        60         ; Refresh too low (< 1200)
                        7200       ; Retry >= Refresh (violation)
                        3600       ; Expire <= Refresh+Retry (warning)
                        60         ; Minimum too low (< 300)
                        )

@       IN      NS      ns1.bad-soa-params.com.
@       IN      NS      ns2.bad-soa-params.com.

ns1     IN      A       192.0.2.1
ns2     IN      A       192.0.2.2

@       IN      A       192.0.2.10
