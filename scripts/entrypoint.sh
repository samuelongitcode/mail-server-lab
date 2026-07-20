#!/bin/bash
set -e

: "${MAIL_DOMAIN:?Set MAIL_DOMAIN env var, e.g. mail.example.com}"
: "${MAIL_HOSTNAME:=mail.$MAIL_DOMAIN}"

echo "=== mail-server-lab starting ==="
echo "MAIL_DOMAIN=$MAIL_DOMAIN"
echo "MAIL_HOSTNAME=$MAIL_HOSTNAME"

# --- Template postfix + opendkim configs with the real domain/hostname ---
sed -i "s/__MAIL_DOMAIN__/${MAIL_DOMAIN}/g; s/__MAIL_HOSTNAME__/${MAIL_HOSTNAME}/g" \
    /etc/postfix/main.cf /etc/opendkim.conf

# --- Generate a DKIM keypair for this domain if one doesn't exist yet ---
KEY_DIR="/etc/opendkim/keys/${MAIL_DOMAIN}"
if [ ! -f "${KEY_DIR}/default.private" ]; then
    echo "Generating DKIM keypair for ${MAIL_DOMAIN}..."
    mkdir -p "$KEY_DIR"
    opendkim-genkey -b 2048 -d "$MAIL_DOMAIN" -D "$KEY_DIR" -s default -v
    chown -R opendkim:opendkim /etc/opendkim
fi

# --- Print the exact DNS records this domain needs, every startup ---
DNS_RECORDS_FILE="/dns-records/${MAIL_DOMAIN}.txt"
mkdir -p /dns-records

{
    echo "DNS records required for ${MAIL_DOMAIN}"
    echo "Generated: $(date -u)"
    echo ""
    echo "--- SPF (TXT record on ${MAIL_DOMAIN}) ---"
    echo "v=spf1 mx a ip4:<YOUR_SERVER_PUBLIC_IP> ~all"
    echo ""
    echo "--- DKIM (TXT record on default._domainkey.${MAIL_DOMAIN}) ---"
    if [ -f "${KEY_DIR}/default.txt" ]; then
        cat "${KEY_DIR}/default.txt"
    fi
    echo ""
    echo "--- DMARC (TXT record on _dmarc.${MAIL_DOMAIN}) ---"
    echo "v=DMARC1; p=none; pct=100; rua=mailto:dmarc-reports@${MAIL_DOMAIN}"
    echo ""
    echo "Verify after publishing, from any machine:"
    echo "  dig +short TXT ${MAIL_DOMAIN}"
    echo "  dig +short TXT default._domainkey.${MAIL_DOMAIN}"
    echo "  dig +short TXT _dmarc.${MAIL_DOMAIN}"
} > "$DNS_RECORDS_FILE"

echo ""
echo "DNS records written to ${DNS_RECORDS_FILE} (mounted volume) — publish"
echo "these with your DNS provider before sending real mail from this domain."
echo ""

# --- Start rsyslog (postfix/opendkim log through it), then hand off ---
service rsyslog start

exec /usr/bin/supervisord -c /etc/supervisor/conf.d/supervisord.conf
