; Valid DNS zone file for example.com
; Compliant with RFC 1034, 1035, 1912
;
$TTL 3600
$ORIGIN example.com.

; SOA Record (RFC 1035)
@       IN      SOA     ns1.example.com. hostmaster.example.com. (
                        2024012701 ; Serial (YYYYMMDDNN format)
                        7200       ; Refresh (2 hours)
                        3600       ; Retry (1 hour)
                        1209600    ; Expire (2 weeks)
                        3600       ; Minimum TTL (1 hour)
                        )

; NS Records (RFC 1912 recommends at least 2)
@       IN      NS      ns1.example.com.
@       IN      NS      ns2.example.com.

; A Records for nameservers (glue records)
ns1     IN      A       192.0.2.1
ns2     IN      A       192.0.2.2

; Main website
@       IN      A       192.0.2.10
www     IN      A       192.0.2.10

; Mail servers (RFC 1035)
@       IN      MX      10 mail1.example.com.
@       IN      MX      20 mail2.example.com.

mail1   IN      A       192.0.2.20
mail2   IN      A       192.0.2.21

; SPF Record (RFC 7208)
@       IN      TXT     "v=spf1 mx a ip4:192.0.2.0/24 -all"

; DMARC Record (RFC 7489)
_dmarc  IN      TXT     "v=DMARC1; p=quarantine; rua=mailto:dmarc@example.com"

; DKIM Record (RFC 6376)
default._domainkey IN TXT "v=DKIM1; k=rsa; p=MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQC..."

; CAA Records (RFC 8659)
@       IN      CAA     0 issue "letsencrypt.org"
@       IN      CAA     0 issuewild "letsencrypt.org"
@       IN      CAA     0 iodef "mailto:security@example.com"

; FTP server
ftp     IN      CNAME   www.example.com.

; Additional services
api     IN      A       192.0.2.30
cdn     IN      A       192.0.2.40

; IPv6 support
@       IN      AAAA    2001:db8::1
www     IN      AAAA    2001:db8::1

; SRV Record (RFC 2782)
_http._tcp IN SRV 10 5 80 www.example.com.

; TXT records
@       IN      TXT     "v=verifydomain verify=1234567890"
