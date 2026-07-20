FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive

# postfix: the MTA. opendkim/opendkim-tools: signs outbound mail.
# mailutils: gives us `mail`/`mailx` inside the container for test sends.
RUN apt-get update && apt-get install -y --no-install-recommends \
        postfix \
        opendkim \
        opendkim-tools \
        mailutils \
        rsyslog \
        supervisor \
    && rm -rf /var/lib/apt/lists/*

COPY postfix/main.cf /etc/postfix/main.cf
COPY postfix/master.cf /etc/postfix/master.cf
COPY opendkim/opendkim.conf /etc/opendkim.conf
COPY scripts/entrypoint.sh /entrypoint.sh
COPY scripts/supervisord.conf /etc/supervisor/conf.d/supervisord.conf

RUN chmod +x /entrypoint.sh \
    && mkdir -p /etc/opendkim/keys \
    && groupadd -f opendkim 2>/dev/null; useradd -r -g opendkim opendkim 2>/dev/null; \
    chown -R opendkim:opendkim /etc/opendkim

EXPOSE 25 587

ENTRYPOINT ["/entrypoint.sh"]
