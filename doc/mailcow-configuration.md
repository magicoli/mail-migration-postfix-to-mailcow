# Mailcow Non-Standard Configuration Settings

This document lists all configuration settings that differ from Mailcow defaults for this multi-domain setup.

**Last updated:** 2025-11-24

---

## Critical Settings

### SSL/TLS: SNI Mode (Required for >33 domains)

**File:** `/opt/mailcow-dockerized/mailcow.conf`

```bash
# Enable SNI to generate individual certificates per domain
# Default: ENABLE_SSL_SNI=n
ENABLE_SSL_SNI=y

# Generate mail.* certificates for all domains
# Default: commented out / not set
ADDITIONAL_SAN=mail.*

# Enable autoconfig/autodiscover certificates
# Default: y (keeping default, documented for clarity)
AUTODISCOVER_SAN=y
```

#### Why SNI is Required

**Problem:** Let's Encrypt limits certificates to 100 SANs (Subject Alternative Names)

**Math:**
- Each domain generates 3 SANs: `mail.domain.tld`, `autoconfig.domain.tld`, `autodiscover.domain.tld`
- Maximum domains with single certificate: **33 domains** (33 × 3 = 99 SANs)
- With 43+ domains: 43 × 3 = 129 SANs → **exceeds limit**

**Solution:** SNI (Server Name Indication) mode
- Generates individual certificates per domain
- Each certificate contains only 3 SANs (for that specific domain)
- No practical limit on number of domains
- Supported by all modern email clients and browsers

**Trade-offs:**
- ✅ Supports unlimited domains
- ✅ Automatic renewal works normally
- ⚠️ Initial generation slower (~10 seconds per domain)
- ⚠️ Some very old email clients may not support SNI (rare, pre-2010 clients)

#### Enabling SNI

```bash
# Edit configuration
cd /opt/mailcow-dockerized
sed -i 's/^ENABLE_SSL_SNI=n$/ENABLE_SSL_SNI=y/' mailcow.conf

# Restart stack (required for SNI change)
docker-compose down
docker-compose up -d

# Monitor certificate generation (takes ~7-10 minutes for 43 domains)
docker-compose logs -f acme-mailcow
```

#### Monitoring Certificate Generation

```bash
# Check overall progress
~/mail-migration-postfix-to-mailcow/scripts/check-certificates.sh

# Check specific domain
~/mail-migration-postfix-to-mailcow/scripts/check-certificates.sh example.com

# Manual check of certificate count
cd /opt/mailcow-dockerized
docker-compose exec -T acme-mailcow sh -c 'ls -1 /var/lib/acme/ | grep "^mail\."' | wc -l
```

---

## Standard Settings (Documented for Reference)

These settings are standard Mailcow defaults but documented here for completeness:

```bash
# Hostname - customize for your installation
MAILCOW_HOSTNAME=newmx.example.com

# Password hashing algorithm
# Default: BLF-CRYPT (bcrypt)
MAILCOW_PASS_SCHEME=BLF-CRYPT

# HTTP to HTTPS redirect
# Default: y
HTTP_REDIRECT=y

# Enable IPv6
# Default: true
ENABLE_IPV6=true

# Skip Let's Encrypt entirely
# Default: n (we use Let's Encrypt)
SKIP_LETS_ENCRYPT=n

# Watchdog enabled
# Default: y
USE_WATCHDOG=y

# Allow ACL "anyone" pseudo-user
# Default: disallow (recommended for multi-client setups)
ACL_ANYONE=disallow

# Skip SOGo webmail
# Default: n (we use SOGo)
SKIP_SOGO=n

# Skip ClamAV antivirus
# Default: n (we use ClamAV)
SKIP_CLAMD=n

# Maildir garbage collection time (minutes)
# Default: 7200 (5 days)
MAILDIR_GC_TIME=7200
```

---

## Troubleshooting

### Certificate Not Generated for Domain

**Diagnosis:**
```bash
# Check if certificate exists
cd /opt/mailcow-dockerized
docker-compose exec -T acme-mailcow ls -la /var/lib/acme/mail.example.com/

# Check ACME logs for errors
docker-compose logs acme-mailcow | grep -i example.com

# Verify DNS points to this server
dig +short mail.example.com
dig +short autoconfig.example.com
dig +short autodiscover.example.com
```

**Solution:**
```bash
# Force regeneration
cd /opt/mailcow-dockerized
docker-compose exec -T acme-mailcow rm -rf /var/lib/acme/mail.example.com/
docker-compose restart acme-mailcow

# Wait and monitor
docker-compose logs -f acme-mailcow
```

### Too Many Domains Error

**Error message in logs:**
```
Error creating new order :: Order cannot contain more than 100 identifiers
```

**Solution:** Enable SNI mode (see above)

### Certificate Valid But HTTPS Connection Fails

**Cause:** Nginx may need to reload certificate

**Solution:**
```bash
cd /opt/mailcow-dockerized
docker-compose restart nginx-mailcow
```

---

## Configuration File Backup

**Always backup before changes:**
```bash
cd /opt/mailcow-dockerized
cp mailcow.conf mailcow.conf.backup-$(date +%Y%m%d-%H%M%S)
```

**Restore from backup:**
```bash
cd /opt/mailcow-dockerized
cp mailcow.conf.backup-YYYYMMDD-HHMMSS mailcow.conf
docker-compose down
docker-compose up -d
```

---

## References

- Mailcow documentation: https://docs.mailcow.email/
- Let's Encrypt rate limits: https://letsencrypt.org/docs/rate-limits/
- Dovecot SNI support: https://doc.dovecot.org/admin_manual/ssl/sni_support/
- Server Name Indication (SNI): https://en.wikipedia.org/wiki/Server_Name_Indication
