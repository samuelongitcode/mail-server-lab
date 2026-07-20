#!/bin/bash
# Sends a test email inside the running mail container and shows the
# result. Run this after `docker compose up -d`.
#
# Usage: ./tests/send-test-email.sh [container_name]
set -e

CONTAINER="${1:-mail-server-lab}"

echo "Sending test email inside ${CONTAINER}..."
docker exec "$CONTAINER" bash -c '
    echo "This is a test message from mail-server-lab." | \
        mail -s "Test email $(date -u +%FT%TZ)" -r "tester@${MAIL_DOMAIN}" "tester@${MAIL_DOMAIN}"
'

sleep 1

echo ""
echo "Recent mail log entries:"
docker exec "$CONTAINER" tail -n 20 /var/log/mail.log 2>/dev/null || \
    docker exec "$CONTAINER" journalctl -u postfix -n 20 --no-pager 2>/dev/null || \
    echo "(log location depends on base image — check /var/log/mail.log manually if this fails)"
