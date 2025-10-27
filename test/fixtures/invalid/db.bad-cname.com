; Invalid: CNAME with other records (RFC 2181 violation)
;
$TTL 3600
$ORIGIN bad-cname.com.

@       IN      SOA     ns1.bad-cname.com. admin.bad-cname.com. (
                        2024012701 ; Serial
                        7200       ; Refresh
                        3600       ; Retry
                        1209600    ; Expire
                        3600       ; Minimum
                        )

@       IN      NS      ns1.bad-cname.com.
@       IN      NS      ns2.bad-cname.com.

ns1     IN      A       192.0.2.1
ns2     IN      A       192.0.2.2

; RFC 2181 violation: CNAME with other records at same label
www     IN      A       192.0.2.10
www     IN      CNAME   example.com.
