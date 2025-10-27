; Invalid: MX pointing to CNAME (RFC 2181 violation)
;
$TTL 3600
$ORIGIN bad-mx.com.

@       IN      SOA     ns1.bad-mx.com. admin.bad-mx.com. (
                        2024012701 ; Serial
                        7200       ; Refresh
                        3600       ; Retry
                        1209600    ; Expire
                        3600       ; Minimum
                        )

@       IN      NS      ns1.bad-mx.com.
@       IN      NS      ns2.bad-mx.com.

ns1     IN      A       192.0.2.1
ns2     IN      A       192.0.2.2

; RFC 2181 violation: MX pointing to CNAME
@       IN      MX      10 mail.bad-mx.com.
mail    IN      CNAME   example.com.

@       IN      A       192.0.2.10
