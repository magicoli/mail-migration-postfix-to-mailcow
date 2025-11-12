# Van-Helden.net Migration: Detailed Steps
## Week 1 - Personal Domain Testing

### Prerequisites
- ✅ Mailcow deployed on jerry.magiiic.com
- ✅ oli.re quick tests passed
- ✅ You have access to mungo.magiiic.com
- ✅ You can export van-helden.net data from mungo

---

## Phase 1: Export Data from Mungo (1-2 hours)

### Step 1.1: Identify Van-Helden.net Users & Aliases from Mungo

```bash
# Check what's currently set up for van-helden.net on mungo

# Option 1: If using Postfix virtual file
grep "van-helden.net" /home/magic/workspace/mungo/etc/postfix/virtual

# Option 2: If using virtual.d directory
cat /home/magic/workspace/mungo/etc/postfix/virtual.d/* | grep "van-helden.net"

# Option 3: Check what mailboxes exist
ls -la /home/vmail/van-helden.net/ 2>/dev/null || echo "Check path on mungo"

# Create a list of all users and aliases
# Document them in a text file or CSV
```

**Expected output format:**
```
webmaster@van-helden.net -> your_actual_user@van-helden.net
postmaster@van-helden.net -> your_actual_user@van-helden.net
user@van-helden.net (actual mailbox)
```

### Step 1.2: Create CSV File for Import

**Create file: `van-helden-users.csv`**
```csv
domain,local_part,password,name,quota_bytes,active
van-helden.net,user1,SecurePassword123,User One,1000000000,1
van-helden.net,user2,SecurePassword456,User Two,2000000000,1
van-helden.net,admin,AdminPassword789,Admin,5000000000,1
```

**Quota bytes reference:**
- 1GB = 1000000000
- 2GB = 2000000000
- 5GB = 5000000000
- 10GB = 10000000000

### Step 1.3: Export Mail Data from Mungo

```bash
# On mungo, create a backup of van-helden.net mail

# Option A: Using tar (simplest)
cd /home/vmail
sudo tar -czf /tmp/van-helden.net-mail.tar.gz van-helden.net/
sudo chown $(whoami):$(whoami) /tmp/van-helden.net-mail.tar.gz

# Option B: Using rsync (if large volume)
# This is more efficient for large mailboxes
rsync -avz /home/vmail/van-helden.net/ /backup/van-helden.net-export/
tar -czf /tmp/van-helden.net-mail.tar.gz /backup/van-helden.net-export/
```

### Step 1.4: Transfer Files to Jerry

```bash
# From jerry (or wherever you're running commands):
scp user@mungo:/tmp/van-helden.net-mail.tar.gz /tmp/
scp van-helden-users.csv jerry:/tmp/

# Verify transfer
ls -lh /tmp/van-helden*
```

---

## Phase 2: Create Domain & Users in Mailcow Jerry (30-45 minutes)

### Step 2.1: Add van-helden.net Domain

```
Login: https://jerry.magiiic.com/admin

1. Mailbox > Domains
2. "Add Domain" button
3. Fill in:
   - Domain name: van-helden.net
   - Max mailboxes: 10
   - Default mailbox format: Maildir
   - Quota: 100GB (for whole domain)
   - Save
```

### Step 2.2: Import Mailboxes from CSV

```
1. Mailbox > Mailboxes
2. Look for "Import from CSV" or similar option
   (If not visible, use API method below)

3. Upload: van-helden-users.csv
4. Mailcow validates format
5. Import (should complete in seconds)
```

**If no CSV import UI visible, use API:**

```bash
#!/bin/bash
# Create mailboxes via API

API_KEY="get_from_admin_panel_settings"
BASE_URL="https://jerry.magiiic.com/api/v1"

# Read CSV and create each mailbox
while IFS=, read -r domain local password name quota active; do
    # Skip header
    [[ "$domain" == "domain" ]] && continue
    
    curl -X POST "$BASE_URL/add/mailbox" \
      -H "X-API-Key: $API_KEY" \
      -H "Content-Type: application/json" \
      -d "{
        \"domain\": \"$domain\",
        \"local_part\": \"$local\",
        \"password\": \"$password\",
        \"name\": \"$name\",
        \"quota\": $quota,
        \"active\": $active
      }"
    
    echo "Created: $local@$domain"
done < van-helden-users.csv
```

### Step 2.3: Add Aliases

```bash
# If you have aliases for van-helden.net, add them now

# In Mailcow Admin UI:
# Mailbox > Aliases
# Add Alias button

# Fill in:
# - Domain: van-helden.net
# - Alias address: webmaster (becomes webmaster@van-helden.net)
# - Goto: user@van-helden.net (where it forwards)
# - Active: Yes
# - Save

# Repeat for each alias
```

---

## Phase 3: Migrate Mail Data (30-60 minutes depending on volume)

### Step 3.1: Prepare Mail Directory on Jerry

```bash
# On jerry, check mailcow mail directory structure
docker exec mailcow_vmail-vol_1 ls -la /var/vmail/

# Note: Docker volume path is different from direct filesystem
# We'll use docker to handle this properly
```

### Step 3.2: Restore Mail via Tar (Preferred Method)

```bash
# Copy tar file into docker volume
cd /tmp
docker cp van-helden.net-mail.tar.gz mailcow_vmail-vol_1:/var/vmail/

# Extract inside container
docker exec mailcow_vmail-vol_1 tar -xzf /var/vmail/van-helden.net-mail.tar.gz -C /var/vmail/

# Fix permissions (very important)
docker exec mailcow_vmail-vol_1 chown -R 5000:5000 /var/vmail/van-helden.net/

# Verify extraction
docker exec mailcow_vmail-vol_1 ls -la /var/vmail/van-helden.net/
```

### Step 3.3: Restart Mail Services

```bash
# Restart dovecot to reload mailboxes
sudo docker-compose restart dovecot

# Wait 30 seconds
sleep 30

# Check if indexing is happening
sudo docker-compose logs dovecot | tail -20
```

### Step 3.4: Verify Mail Data

```bash
# Access webmail
https://jerry.magiiic.com

# Login with one of your migrated users
# Should see all their previous mail

# Check a few different users to confirm all data migrated
```

---

## Phase 4: DNS Configuration (15-30 minutes)

### Step 4.1: Current State (mungo is primary)

**Before making any changes, verify:**
```bash
# Check current MX records
dig +short van-helden.net MX

# Should show mungo as primary
# Example output:
# 10 mungo.magiiic.com
```

### Step 4.2: Add Jerry as Secondary MX

**Update van-helden.net DNS records:**

```
Add new MX record:
  Priority: 20 (higher than mungo's 10)
  Value: jerry.magiiic.com
  
This makes both servers accept mail temporarily

Now you have:
  MX 10: mungo.magiiic.com (PRIMARY)
  MX 20: jerry.magiiic.com (SECONDARY)
```

### Step 4.3: Update SPF Record

**Current SPF (example):**
```
v=spf1 ip4:mungo-ip -all
```

**Updated SPF (add jerry):**
```
v=spf1 ip4:mungo-ip ip4:jerry-ip -all
```

### Step 4.4: Add DKIM Records for Jerry

**In Mailcow Admin UI:**
```
1. Mailbox > Domains > van-helden.net
2. Scroll down to "DKIM"
3. View the public key
4. Copy to clipboard
```

**Add to van-helden.net DNS as TXT record:**
```
Name: default._domainkey
Value: (paste DKIM key from mailcow)
```

### Step 4.5: Wait for DNS Propagation

```bash
# Monitor DNS propagation
watch -n 5 "dig +short @8.8.8.8 van-helden.net MX"
# Ctrl+C to stop

# Should eventually show both:
# 10 mungo.magiiic.com
# 20 jerry.magiiic.com

# Wait at least 1 hour (typically 15-30 min with TTL=300)
```

---

## Phase 5: Testing (3-5 days)

### Day 1: Basic Functionality

```
✅ Webmail access
   - Login: https://jerry.magiiic.com
   - Verify all mail appears
   - Send test email

✅ IMAP access
   - Server: jerry.magiiic.com:993 (SSL)
   - Username: your@van-helden.net
   - Password: your_password
   - Should connect and show all mail

✅ POP3 access (if used)
   - Server: jerry.magiiic.com:995 (SSL)
   - Same credentials
   - Retrieve test message

✅ SMTP access
   - Server: jerry.magiiic.com:587 (TLS)
   - Username: your@van-helden.net
   - Send test email
```

### Day 2-3: Feature Testing

```
✅ Auto-reply
   - In webmail: Set vacation message
   - Send test email from external address
   - Verify auto-reply is sent

✅ Email forwarding
   - In Mailcow admin: Create alias if needed
   - Or webmail user settings
   - Verify forwarding works

✅ Mail filters/rules
   - Create Sieve filter in webmail (if available)
   - Test filter execution

✅ External email delivery
   - Send email to Gmail, Outlook, etc.
   - Check: SPF pass, DKIM pass
   - Use: https://mxtoolbox.com/ to verify
```

### Day 4-5: Stability Testing

```
✅ Check logs daily
   - docker-compose logs postfix | grep -i error
   - docker-compose logs dovecot | grep -i error
   
✅ Monitor disk usage
   - du -sh /var/lib/docker/volumes/mailcow-dockerized_vmail-vol-1/_data/
   
✅ Test from mobile
   - Set up IMAP on phone/tablet
   - Verify push notifications work
   
✅ Test backup/restore (optional)
   - Mailcow > Backup
   - Verify backup completes successfully
```

### Validation Checklist

```
✅ All mailboxes exist in mailcow
✅ All mail data migrated correctly
✅ Can access webmail
✅ Can access via IMAP
✅ Can access via POP3 (if used)
✅ Can send SMTP
✅ Auto-reply works
✅ Filters work
✅ SPF/DKIM/DMARC pass external verification
✅ No errors in logs
✅ Performance acceptable
✅ All users report functionality working
✅ No mail delivery failures
✅ Antispam not blocking legitimate mail
```

---

## After Successful Testing: Next Steps

**If all tests pass and you're satisfied:**

1. **Proceed to full migration**: All 50 domains
2. **Follow**: `mailcow_full_50domain_migration.md`

**If issues found:**

1. **Keep testing** on this domain
2. **Troubleshoot** as needed
3. **Don't proceed** until fully confident

---

## Troubleshooting

### Mail not visible after import

```bash
# Check if dovecot indexed the mail
sudo docker-compose logs dovecot | grep -i "index\|scan"

# Force re-index (heavy operation, do once)
sudo docker-compose exec dovecot doveadm index -A

# Wait a few minutes, then check webmail again
```

### IMAP not working

```bash
# Check dovecot is running
sudo docker-compose ps | grep dovecot

# Check logs
sudo docker-compose logs dovecot | tail -50

# Test IMAP port
telnet jerry.magiiic.com 993
# Or
telnet jerry.magiiic.com 143
```

### SMTP not working

```bash
# Check postfix
sudo docker-compose ps | grep postfix

# Check logs
sudo docker-compose logs postfix | grep -E "error|rejected|failed"

# Test SMTP port
telnet jerry.magiiic.com 587
```

### Mail not being delivered

```bash
# Check both mungo and jerry are receiving

# On jerry:
sudo docker-compose logs postfix | grep "message delivered"

# Check if DNS is pointing correctly
dig +short van-helden.net MX

# Send test email and check logs immediately
sudo docker-compose logs -f postfix
# (send email in different window)
# Watch for delivery messages
```

### Quota issues

```bash
# Check quota usage in mailcow admin UI
# Mailbox > Mailboxes > van-helden.net user
# Should show quota used vs allocated

# If showing wrong, recalculate:
sudo docker-compose exec dovecot doveadm quota recalc -A
```

---

## Duration Estimate

- Export from mungo: 15-30 min
- Import to jerry: 15-30 min
- DNS setup: 15-30 min
- DNS propagation: 30 min - 2 hours
- Basic testing day 1: 1-2 hours
- Extended testing days 2-5: 30 min - 1 hour per day
- **Total**: 6-8 hours active work + 3-5 days testing

---

## Rollback Plan (If Issues)

**If something goes wrong, fall back to mungo:**

```bash
# On van-helden.net DNS:

# Change MX priority back:
MX 10: mungo.magiiic.com (PRIMARY)
# Remove jerry's MX record or set to priority 100

# Within 30 minutes, all mail routes to mungo
# Users won't experience outage, just delays

# Then:
# 1. Investigate issues on jerry
# 2. Fix configuration
# 3. Retry migration
```

