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

---

## Step 2: Quick Config Test with oli.re (30-45 minutes)

### Add Test Domain
```
1. Login to: https://jerry.magiiic.com/admin
2. Mailbox > Domains
3. "Add Domain" button
4. Enter: oli.re
5. Max mailboxes: 10
6. Quota: 50GB
7. Save
```

### Create Test Mailbox
```
1. Mailbox > Mailboxes
2. "Add Mailbox" button
3. Domain: oli.re
4. Local part: test
5. Password: (strong password)
6. Full name: Test User
7. Quota: 5GB
8. Save
```

### Quick Validation Tests (choose 1-2 to verify setup works)

**Test 1: Access Webmail**
```
1. Go to: https://jerry.magiiic.com
2. Login: test@oli.re / your_password
3. Should see SOGo webmail interface
✅ If works: Basic setup is OK
```

**Test 2: IMAP Connection**
```bash
# From any machine with telnet:
telnet jerry.magiiic.com 143

# Should respond:
# * OK [CAPABILITY IMAP4rev1 ...] Dovecot ready.

✅ If works: IMAP is accessible
```

**Test 3: Send Test Email**
```
1. Login to webmail
2. Compose email to external address (your personal email)
3. Send
4. Check if it arrives (might be in spam initially)
✅ If works: SMTP is functional
```

### Validation Checklist
```
✅ Mailcow deployed
✅ Can access admin UI
✅ oli.re domain created
✅ test@oli.re mailbox created
✅ Can access webmail
✅ Can send/receive email
✅ No critical errors in logs (docker-compose logs)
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

