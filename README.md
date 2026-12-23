# Test Mail Service

Standalone and independent mail service for testing (Postfix + Dovecot + DKIM/SPF/DMARC).

## SECURITY WARNINGS

**BEFORE STARTING:**
- Replace ALL passwords in `.env`
- Use a test domain (not production!)
- Configure appropriate SSL certificates
- NEVER commit `.env`, `.passwords.txt`, or `.secrets.ini`
- Configure DNS before production use

**IMPORTANT:**
- This server is intended for **TESTING only**
- SSL certificates must be valid for your domain
- DNS records (MX, SPF, DKIM, DMARC) are required for proper operation
- Generate secure passwords with `openssl rand -base64 24`

## Deployment

```bash
# Initialization
./scripts/init.sh

# Note ALL displayed passwords
# Passwords are saved in .passwords.txt

# Deployment
./scripts/deploy.sh

# Retrieve DKIM key for DNS
./scripts/get-dkim.sh
```

## Configuration

- **Ports**: 25 (SMTP), 587 (Submission), 993 (IMAPS), 8080 (Webmail)
- **Domain**: Configurable via `.env` (e.g.: mail.example.com)
- **SSL**: Manual certificates (configure yours in `certs/`)

## Scripts

- `init.sh`: Initialization (.env, email accounts)
- `deploy.sh`: Docker Compose deployment
- `get-dkim.sh`: Retrieve public DKIM key
- `backup.sh`: Backup emails + configuration

## Created Email Accounts

See `.passwords.txt` for passwords:

- `test@example.com`: Main test email
- `admin@example.com`: Postmaster
- `noreply@example.com`: Auto notifications

### Add Additional Account

```bash
# Edit config/postfix-accounts.cf
echo "new@example.com|{PLAIN}password" >> config/postfix-accounts.cf

# Restart
docker compose restart mailserver
```

## DNS Configuration

Replace `example.com` with your actual domain:

```dns
A      mail.example.com           YOUR_SERVER_IP
MX     example.com                10 mail.example.com.
TXT    example.com                "v=spf1 mx ~all"
TXT    mail._domainkey.example.com  "v=DKIM1; k=rsa; p=..." (retrieve via get-dkim.sh)
TXT    _dmarc.example.com         "v=DMARC1; p=quarantine; rua=mailto:admin@example.com"
```

**Note**: DNS records are **MANDATORY** for a functional mail server in production. Without properly configured DNS, your emails will be rejected or marked as spam.

## Roundcube Webmail (Optional)

```bash
# Enable Roundcube
docker compose --profile webmail up -d
```

Access: http://localhost:8080

**Login:**
- Username: test@example.com (or other created account)
- Password: see .passwords.txt
- Server: mail.example.com

**Note**: Roundcube verifies the certificate: it must be valid for `MAIL_HOSTNAME` and issued by a public authority (login fails with a self-signed certificate).

## Monitoring (Optional)

```bash
# Enable Prometheus exporters
docker compose --profile monitoring up -d
```

Exposes:
- Mail metrics: 9154
- Node metrics: 9100

## Tests

### Send a test email

```bash
# Via telnet
telnet localhost 25
EHLO example.com
MAIL FROM:<test@example.com>
RCPT TO:<admin@example.com>
DATA
Subject: Test

This is a test.
.
QUIT
```

### Read emails (IMAP)

```bash
# Use a mail client or Roundcube
# IMAP Server: localhost (or mail.example.com)
# Port: 993 (SSL)
# Username: test@example.com
# Password: see .passwords.txt
```

### Check logs

```bash
# Mailserver logs
docker compose logs -f mailserver

# Logs in volume
docker exec mailserver-test tail -f /var/log/mail/mail.log
```

## Maintenance

### Backup

```bash
# Create a complete backup
./scripts/backup.sh

# Backups are in ./backups/
```

### Cleanup

```bash
# Stop and remove containers
docker compose down

# Also remove volumes (data loss)
docker compose down -v

# Clean old backups (> 30 days)
find ./backups -name '*.tar.gz' -mtime +30 -delete
```

## Troubleshooting

### Server won't start

```bash
# Check logs
docker compose logs mailserver

# Check ports
ss -tlnp | grep -E ':(25|587|993)'
```

### Cannot send/receive emails

```bash
# Check server status
docker compose ps

# Check accounts
cat config/postfix-accounts.cf

# Test SMTP connection
telnet localhost 587
```

### SSL Certificates

**Required configuration:**
1. Place your certificates in the `certs/` folder:
   - `certs/fullchain.pem`: Complete certificate (cert + chain)
   - `certs/privkey.pem`: Private key

2. For a local test without a real certificate, create a self-signed one:
   ```bash
   mkdir -p certs
   openssl req -x509 -newkey rsa:2048 -nodes -days 365 -subj "/CN=mail.example.com" \
     -keyout certs/privkey.pem -out certs/fullchain.pem
   ```
   If `certs/` is empty, `deploy.sh` runs `generate-ssl.sh` (Let's Encrypt through Cloudflare DNS, set the domain in the script).

3. Restart after certificate change:
   ```bash
   docker compose up -d --force-recreate mailserver
   ```

**IMPORTANT:**
- NEVER commit certificates or private keys (.pem, .key)
- Certificates must match your domain
- Self-signed certificates will cause security warnings

## Features

### Services enabled by default

- Postfix (SMTP)
- Dovecot (IMAP)
- OpenDKIM (DKIM signatures)
- OpenDMARC (DMARC validation)
- SpamAssassin (anti-spam)
- ClamAV (antivirus)
- Fail2Ban (brute-force protection)
- Postgrey (greylisting)

### Optional profiles

- `webmail`: Roundcube webmail
- `monitoring`: Prometheus exporters + Promtail (set `MONITORING_LOKI_URL` in `.env`)

## Important

- **This server is for TESTING only**
- Configure your own domain in `.env`
- **MANDATORY**: Complete DNS configuration (MX, SPF, DKIM, DMARC) before production
- Passwords are randomly generated and saved in `.passwords.txt`
- **SECURITY**: Never commit `.env`, `.passwords.txt`, `.secrets.ini`, or certificates
- Use valid SSL certificates in production (Let's Encrypt recommended)

## Links

- docker-mailserver documentation: https://docker-mailserver.github.io/docker-mailserver/
- Test DNS records: https://mxtoolbox.com/
- Let's Encrypt: https://letsencrypt.org/

---

**Test Mail Service - Docker Mail Server Test Environment**
