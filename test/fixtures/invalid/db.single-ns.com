; Invalid: Only one NS record (RFC 1912 recommendation)
;
$TTL 3600
$ORIGIN single-ns.com.

@       IN      SOA     ns1.single-ns.com. admin.single-ns.com. (
                        2024012701 ; Serial
                        7200       ; Refresh
                        3600       ; Retry
                        1209600    ; Expire
                        3600       ; Minimum
                        )

; Only one NS record - should trigger warning
@       IN      NS      ns1.single-ns.com.

ns1     IN      A       192.0.2.1

@       IN      A       192.0.2.10
www     IN      A       192.0.2.10
