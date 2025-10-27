; DNSSEC-signed zone file example (RFC 4034, 4035)
;
$TTL 3600
$ORIGIN dnssec-example.com.

@       IN      SOA     ns1.dnssec-example.com. admin.dnssec-example.com. (
                        2024012701 ; Serial
                        7200       ; Refresh
                        3600       ; Retry
                        1209600    ; Expire
                        3600       ; Minimum
                        )

; NS Records
@       IN      NS      ns1.dnssec-example.com.
@       IN      NS      ns2.dnssec-example.com.

; DNSKEY Records (RFC 4034)
; KSK (Key Signing Key) - flag 257
@       IN      DNSKEY  257 3 13 mdsswUyr3DPW132mOi8V9xESWE8jTo0dxCjjnopKl+GqJxpVXckHAeF+KkxLbxILfDLUT0rAK9iUzy1L53eKGQ==

; ZSK (Zone Signing Key) - flag 256
@       IN      DNSKEY  256 3 13 oJMRESz5E4gYzS/q6XDrvU1qMPYIjCWzJaOau8XNEZeqCYKD5ar0IRd8KqXXFJkqmVfRvMGPmM1x8fGAa2XhSA==

; RRSIG for SOA (RFC 4034)
@       IN      RRSIG   SOA 13 2 3600 20240227000000 20240127000000 12345 dnssec-example.com. J4h3J4h3J4h3J4h3J4h3J4h3J4h3J4h3J4h3J4h3J4h3J4h3J4h3J4h3J4h3

; RRSIG for NS records
@       IN      RRSIG   NS 13 2 3600 20240227000000 20240127000000 12345 dnssec-example.com. K5i4K5i4K5i4K5i4K5i4K5i4K5i4K5i4K5i4K5i4K5i4K5i4K5i4K5i4K5i4

; RRSIG for DNSKEY records
@       IN      RRSIG   DNSKEY 13 2 3600 20240227000000 20240127000000 54321 dnssec-example.com. L6j5L6j5L6j5L6j5L6j5L6j5L6j5L6j5L6j5L6j5L6j5L6j5L6j5L6j5L6j5

; NSEC3PARAM (RFC 5155)
@       IN      NSEC3PARAM 1 0 10 AABBCCDD

; Glue records
ns1     IN      A       192.0.2.1
ns2     IN      A       192.0.2.2

; RRSIG for A records
ns1     IN      RRSIG   A 13 3 3600 20240227000000 20240127000000 12345 dnssec-example.com. M7k6M7k6M7k6M7k6M7k6M7k6M7k6M7k6M7k6M7k6M7k6M7k6M7k6M7k6M7k6
ns2     IN      RRSIG   A 13 3 3600 20240227000000 20240127000000 12345 dnssec-example.com. N8l7N8l7N8l7N8l7N8l7N8l7N8l7N8l7N8l7N8l7N8l7N8l7N8l7N8l7N8l7

; Main records
@       IN      A       192.0.2.10
www     IN      A       192.0.2.10

; RRSIG for main A records
@       IN      RRSIG   A 13 2 3600 20240227000000 20240127000000 12345 dnssec-example.com. O9m8O9m8O9m8O9m8O9m8O9m8O9m8O9m8O9m8O9m8O9m8O9m8O9m8O9m8O9m8
www     IN      RRSIG   A 13 3 3600 20240227000000 20240127000000 12345 dnssec-example.com. P0n9P0n9P0n9P0n9P0n9P0n9P0n9P0n9P0n9P0n9P0n9P0n9P0n9P0n9P0n9

; NSEC3 records for authenticated denial of existence (RFC 5155)
0p9mhaveqvm6t7vbl5lop2u3t2rp3tom IN NSEC3 1 1 10 AABBCCDD 2t644ebqk9ww56317cjaiqiipk5uj7ki A NS SOA MX RRSIG DNSKEY NSEC3PARAM
2t644ebqk9ww56317cjaiqiipk5uj7ki IN NSEC3 1 1 10 AABBCCDD 35mthgpgcu1qg68fab165klnsnk3dpvl A RRSIG
