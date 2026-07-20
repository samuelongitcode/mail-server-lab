#!/bin/bash
# Checks whether SPF, DKIM, and DMARC records are visible in public DNS
# for a given domain. Run this AFTER you've published the records shown
# in dns-records/<domain>.txt with your DNS provider.
#
# Usage: ./scripts/check-dns.sh yourdomain.com
set -e

DOMAIN="${1:?Usage: check-dns.sh <domain>}"

echo "=== SPF ==="
dig +short TXT "$DOMAIN" | grep spf1 || echo "No SPF record found yet."

echo ""
echo "=== DKIM (selector: default) ==="
dig +short TXT "default._domainkey.${DOMAIN}" || echo "No DKIM record found yet."

echo ""
echo "=== DMARC ==="
dig +short TXT "_dmarc.${DOMAIN}" || echo "No DMARC record found yet."

echo ""
echo "Note: DNS propagation can take anywhere from a few minutes to 48 hours"
echo "depending on your provider and TTL settings."
