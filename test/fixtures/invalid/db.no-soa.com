; Invalid: Missing SOA record (RFC 1035 violation)
;
$TTL 3600
$ORIGIN no-soa.com.

@       IN      NS      ns1.no-soa.com.
@       IN      NS      ns2.no-soa.com.

ns1     IN      A       192.0.2.1
ns2     IN      A       192.0.2.2

@       IN      A       192.0.2.10
www     IN      A       192.0.2.10
