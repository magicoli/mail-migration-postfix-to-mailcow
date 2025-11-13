# Mailcow Quick Installation & Testing
## jerry.magiiic.com Setup (Today)

### Prerequisites ✅
- Server: jerry.magiiic.com (fresh Debian, IP fixed, reverse DNS resolving)
- Network: Ports 25, 143/993, 110/995, 80/443 open
- Docker: Ready for deployment

---

## Step 1: Deploy Mailcow (15-30 minutes)

### Install Docker & Dependencies
```bash
sudo apt-get update
sudo apt-get install -y docker.io docker-compose git curl

# Add current user to docker group
sudo usermod -aG docker $(whoami)

# IMPORTANT: Log out and back in for group to apply
exit
# (reconnect to ssh)
```

### Clone & Configure Mailcow
```bash
# Create installation directory
cd /opt
sudo git clone https://github.com/mailcow/mailcow-dockerized
cd mailcow-dockerized

# Generate configuration
sudo ./generate_config.sh

# When prompted:
# FQDN: jerry.magiiic.com
# Time zone: (your timezone)
```

### Start Services
```bash
# Pull images and start all containers
sudo docker-compose up -d

# Wait 2-3 minutes for full startup
# Check status
sudo docker-compose ps

# All containers should show "Up"
```

### Access Mailcow Admin
```
Open browser: https://jerry.magiiic.com/admin

Get default credentials from logs:
sudo docker-compose logs | grep -i "admin"

Login with provided credentials
⚠️ FIRST LOGIN: You MUST change password immediately
```

✅ **COMPLETED:** Connected with factory password

---

## Step 1.5: Change Admin Password ⚠️ SECURITY CRITICAL

**Immediately after first login:**

1. Click **System > Configuration** (top right corner) → **Settings**
2. Click the "Edit" button in the line of admin user
3. Enter new **strong password** (minimum 12 characters, mixed case, numbers, symbols)
4. Click **Save**
5. Log out and log back in with new password to confirm

✅ **DO THIS NOW before proceeding to Step 2**

---

## Step 2: Quick Config Test with oli.re (30-45 minutes)

### Add Test Domain
```
1. Login to: https://jerry.magiiic.com/admin
2. Mailbox > Configuration > Domains
3. "Add Domain" button
4. Enter: oli.re
5. Max mailboxes: 10
6. Quota: (leave default 3072 MiB for testing)
7. Click "Add domain and restart SOGo" button
```

### Create Test Mailbox
```
1. Mailbox > Mailboxes
2. "Add Mailbox" button
3. Domain: oli.re
4. Local part: test
5. Password: (strong password)
6. Full name: Test User
7. Quota: (default is fine)
8. Click save button
```

✅ **COMPLETED:** Domain `oli.re` and mailbox `test@oli.re` created

---

## Step 3: Configure Relay on mungo (Legacy Server)

**Critical for migration:** Configure mungo to relay `oli.re` to jerry so both servers can handle the domain during testing.

### Update virtual relay entry for oli.re

Edit `/home/magic/workspace/mungo/etc/postfix/virtual.d/oli.re`:

```
oli.re                  ENABLED
@oli.re                 RELAY
```

### Add oli.re to relay whitelist

Edit `/home/magic/workspace/mungo/etc/postfix/relay` and add:

```
oli.re OK
```

### Sync and reload on mungo

```bash
# Sync postfix config and reload using your postfix-reload script
rsync -Wavz /home/magic/workspace/mungo/etc/postfix/virtual.d \
            /home/magic/workspace/mungo/etc/postfix/relay \
            root@mungo:/etc/postfix/ && \
ssh root@mungo "/opt/magic/bin/postfix-reload && \
echo 'Checking postmap' && \
postmap -q oli.re /etc/postfix/relay"
```

Expected output:
```
OK
```

✅ **COMPLETED:** mungo configured to relay oli.re to jerry

---

## Step 4: DNS Configuration for `oli.re`

### Create include template and zone file

Created `/etc/bind/templates/include-mx-jerry.zone` with common mail configuration:

```bind
; Common mail server configuration (reusable for all domains)
                IN  MX      10  jerry.magiiic.com.
                IN  MX      20  mungo.magiiic.com.
                IN  TXT     "v=spf1 mx -all"

_dmarc          IN  TXT     "v=DMARC1; p=none; rua=mailto:dmarc@magiiic.com"

mail            IN  A       138.199.220.75
mail            IN  AAAA    2a01:4f8:1c1a:5e56::1
autoconfig      IN  CNAME   mail.
_autodiscover._tcp  IN  SRV  0 0 443 mail.
_submission._tcp    IN  SRV  0 0 587 mail.
_imap._tcp          IN  SRV  0 0 143 mail.
_imaps._tcp         IN  SRV  0 0 993 mail.
_pop3._tcp          IN  SRV  0 0 995 mail.
_pop3s._tcp         IN  SRV  0 0 995 mail.
```

Updated `oli.re.zone` to use the include:

```bind
$ORIGIN .
$TTL 3600
oli.re          IN SOA  ns1.magiiic.com. postmaster.magiiic.com. (...)
            NS  ns1.magiiic.com.
            NS  ns2.magiiic.com.
            A   116.203.149.46

$ORIGIN oli.re.

; Include common mail server configuration
$INCLUDE "/etc/bind/templates/include-mx-jerry.zone"

; Domain-specific records only
            IN  TXT     "google-site-verification=..."
www         CNAME   oli.re.
; ... other web records ...
```

Reloaded BIND on ns1:

```bash
sudo systemctl reload bind9
```

✅ **COMPLETED:** DNS configured and resolving

```bash
# Verify DNS resolution
dig oli.re MX +short @ns1.magiiic.com
# Should output: 10 jerry.magiiic.com., 20 mungo.magiiic.com.

dig mail.oli.re +short @ns1.magiiic.com
# Should output: 138.199.220.75 and 2a01:4f8:1c1a:5e56::1
```

---

## Step 5: Quick Validation Tests (choose 1-2 to verify setup works)

**Test 1: Access Webmail (SOGo)**
```
1. Open browser: https://jerry.magiiic.com
2. Login: test@oli.re / your_password
3. Should see SOGo webmail interface
✅ If works: Webmail access confirmed
```

**Test 2: IMAP Connection Test**
```bash
# From any Linux machine with telnet/openssl:
openssl s_client -connect mail.oli.re:993 -quiet

# Should respond with:
# * OK [CAPABILITY IMAP4REV1 SASL-IR ...] Dovecot ready.

✅ If works: IMAP is accessible over TLS
```

**Test 3: DNS & SPF Validation**
```bash
# Verify MX records
dig oli.re MX +short
# Should output:
# 10 jerry.magiiic.com.
# 20 mungo.magiiic.com.

# Verify SPF record
dig oli.re TXT +short
# Should include: "v=spf1 mx -all"

✅ If works: DNS and mail routing configured
```

**Test 4: Send Test Email**
```
1. Login to SOGo webmail (test@oli.re)
2. Compose email to external address (your personal email)
3. Send
4. Check if it arrives (might be in spam initially due to new domain)
✅ If works: SMTP is functional and mail leaves jerry
```

**Test 5: Receive Test Email**
```bash
# From external email account, send to: test@oli.re
# Check SOGo webmail - should appear in inbox

✅ If works: DNS MX routing working, mail arrives at jerry
```

### Validation Checklist
```
✅ Mailcow deployed and all 18 containers running
✅ Can access admin UI with secure password
✅ oli.re domain created
✅ test@oli.re mailbox created
✅ mungo relaying oli.re to jerry
✅ DNS records configured (MX, SPF, SRV, autoconfig)
✅ Can access webmail (SOGo)
✅ DNS resolves correctly
✅ IMAP port 993 accessible
✅ Can send/receive email
```

---

## If All Tests Pass ✅

**You're ready to proceed immediately to van-helden.net migration**

Go to: `mailcow_van_helden_migration.md`

---

## If Issues Occur ❌

### Check Logs
```bash
# General mailcow logs
sudo docker-compose logs | tail -50

# Specific service logs
sudo docker-compose logs postfix
sudo docker-compose logs dovecot
sudo docker-compose logs nginx
```

### Common Issues

**Issue: Services not starting**
```bash
# Wait a bit longer (sometimes takes 3-5 minutes)
sleep 60
sudo docker-compose ps

# Check logs for errors
sudo docker-compose logs | grep -i "error"
```

**Issue: Can't access admin UI**
```bash
# Check if nginx is running
sudo docker-compose logs nginx

# Verify port 80/443 are accessible
sudo netstat -tlnp | grep -E ":(80|443)"
```

**Issue: IMAP not responding**
```bash
# Check dovecot
sudo docker-compose logs dovecot

# Check if port 143 is open
sudo netstat -tlnp | grep 143
```

**Issue: Email not sending**
```bash
# Check postfix logs
sudo docker-compose logs postfix | grep -i "error\|bounce"

# Check DNS records are set for oli.re
dig +short @8.8.8.8 oli.re MX
```

---

## Troubleshooting Commands

```bash
# Full system restart
sudo docker-compose down
sudo docker-compose up -d

# Check disk space
df -h

# Check memory usage
free -h

# Check container health
sudo docker-compose ps

# View specific container logs
sudo docker-compose logs -f postfix
# (press Ctrl+C to exit)
```

---

## Next Steps After Validation

Once all tests pass:

1. **Proceed immediately to**: `mailcow_van_helden_migration.md`
2. **Export van-helden.net data from mungo** (today/tonight)
3. **Import to jerry** (tomorrow)
4. **Begin testing** (tomorrow onwards)

