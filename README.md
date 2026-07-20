# mail-server-lab

A Dockerized, reproducible Postfix + OpenDKIM mail server — SPF, DKIM, and
DMARC configured from the ground up. Built after a from-scratch mail server
setup on a bare VPS taught me exactly where DKIM signing and DNS-side
verification tend to go wrong; this version scripts the whole thing so it's
reproducible and debuggable instead of a pile of manual steps on a box that
can disappear.

## What it does

- Postfix MTA with a real (not stripped-down) `main.cf`
- OpenDKIM signing outbound mail via milter, 2048-bit keys generated on first boot
- Auto-generates the exact SPF, DKIM, and DMARC DNS TXT records your domain
  needs, and writes them to a mounted volume (`dns-records/<domain>.txt`)
  every time the container starts
- A DNS-verification script to confirm records actually resolve once published
- A test-send script to confirm the server sends mail and DKIM signs it

## Why it's built this way

- **Config generation happens at container start, not build time** — so the
  same image works for any domain; you only change one environment variable.
- **DNS records are written to a file, not just printed to logs** — this
  is the step that's easy to skip and the one that actually causes DKIM/SPF
  failures in practice: the server-side config can be perfect and mail will
  still fail authentication if the DNS TXT records were never published, or
  were copied wrong.
- **A dedicated `check-dns.sh` script** exists specifically because "did the
  DNS record actually propagate correctly" is a separate question from "is
  Postfix configured correctly," and conflating the two is the most common
  reason this kind of setup looks broken when it might just be a DNS provider
  delay.

## Important: this needs a real domain to mean anything

SPF, DKIM, and DMARC are DNS records. Spinning this up with a placeholder
domain (as in the default `docker-compose.yml`) will run the mail server, but
authentication will never verify, because there's nowhere real to publish
the records. To actually test authentication end to end:

1. Point a domain you control at this server (or just use its DNS zone)
2. Set `MAIL_DOMAIN` in `docker-compose.yml` to that domain
3. `docker compose up --build -d`
4. Read `dns-records/<yourdomain>.txt` and publish those three TXT records
   with your DNS provider
5. Wait for propagation, then run `./scripts/check-dns.sh yourdomain.com`
6. Once all three show up, run `./tests/send-test-email.sh` and check the
   received mail's headers for `DKIM-Signature` and `Authentication-Results`

## Run it

```bash
docker compose up --build -d
docker compose logs -f mail
```

## Stack

Postfix · OpenDKIM · Docker · Debian · SPF/DKIM/DMARC

## Possible next steps

- Add OpenDMARC for inbound DMARC enforcement, not just outbound signing
- Swap the placeholder SPF `~all` for `-all` once sending is confirmed stable
- Add a `docs/troubleshooting.md` cataloguing common DKIM failure causes
  (key mismatch, selector typo, DNS TTL/propagation delay, milter socket
  permissions) — the exact set of things that go wrong on a first attempt
