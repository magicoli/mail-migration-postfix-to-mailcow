# Full 50-Domain Migration: Simultaneous Cutover
## After van-helden.net Successfully Tested

---

## Prerequisites

**Before starting this phase:**
- ✅ Mailcow deployed on jerry.magiiic.com
- ✅ oli.re quick test completed
- ✅ van-helden.net fully tested for 3-5 days
- ✅ Zero issues reported by you
- ✅ Confident in the process

---

## Phase 1: Export All Data from Mungo (1-2 hours)

### Step 1.1: Export All Users and Aliases

```bash
# Get complete list of all users/domains/aliases from mungo

# If using Postfix virtual file:
cat /home/magic/workspace/mungo/etc/postfix/virtual > /tmp/all-virtual.txt
cat /home/magic/workspace/mungo/etc/postfix/virtual.d/* > /tmp/all-virtual-d.txt

# If using MySQL backend:
sudo mysql -u postfix -p >> /tmp/all_users.sql << 'EOF'
SELECT * FROM virtual_users;
SELECT * FROM virtual_aliases;
EOF

# Count total mailboxes (verify completeness)
grep -c "^[a-z]" /tmp/all-virtual.txt
# This should match your ~40 + 300 aliases expectation
```

### Step 1.2: Export All Mail Data

```bash
# Full backup of all mail (including van-helden.net already tested)

# Option A: Complete tar (recommended if disk space allows)
cd /home/vmail
sudo tar -czf /tmp/all-vmail-data.tar.gz ./
sudo chown $(whoami):$(whoami) /tmp/all-vmail-data.tar.gz

# Check size
ls -lh /tmp/all-vmail-data.tar.gz
# If > 50GB, consider rsync instead

# Option B: Using rsync (for large volumes)
rsync -avz --delete /home/vmail/ /backup/complete-vmail-export/
tar -czf /tmp/all-vmail-data.tar.gz /backup/complete-vmail-export/
```

### Step 1.3: Create Comprehensive CSV for Import

```bash
# Extract all users into CSV format for mailcow import

# Create script: extract_users.sh
cat > /tmp/extract_users.sh << 'SCRIPT'
#!/bin/bash

# Read from virtual file and create CSV
echo "domain,local_part,password,name,quota_bytes,active" > /tmp/all_users.csv

# If using plain virtual file (simplified example)
while read line; do
    # Parse line: user@domain    password:path
    email=$(echo "$line" | awk '{print $1}')
    domain=$(echo "$email" | cut -d@ -f2)
    local=$(echo "$email" | cut -d@ -f1)
    
    # Passwords typically hashed - you may need interactive reset
    # For now, mark for manual password set
    echo "$domain,$local,CHANGE_ME,User,2000000000,1" >> /tmp/all_users.csv
done < /tmp/all-virtual.txt

# Sort and remove duplicates
sort -u /tmp/all_users.csv > /tmp/all_users_clean.csv
SCRIPT

chmod +x /tmp/extract_users.sh
/tmp/extract_users.sh

# Review the CSV
head -20 /tmp/all_users_clean.csv
```

**Important: Password handling**
```
⚠️ Postfix typically hashes passwords
⚠️ You CANNOT recover original passwords

Options:
1. Reset all passwords to temporary ones
   - Mailcow generates new hashes
   - Send temporary passwords to users
   
2. Use mailcow's import with auto-generated passwords
   - Mailcow creates strong random passwords
   - Give to users for first login

3. LDAP/Database sync (if available)
   - More complex but preserves passwords
```

### Step 1.4: Transfer All Files to Jerry

```bash
# Transfer exports to jerry
scp /tmp/all-vmail-data.tar.gz user@jerry:/tmp/
scp /tmp/all-virtual.txt user@jerry:/tmp/
scp /tmp/all_users_clean.csv user@jerry:/tmp/

# Verify transfer
ssh user@jerry "ls -lh /tmp/all*"
```

---

## Phase 2: Import All Domains & Users to Mailcow (1-2 hours)

### Step 2.1: Create All Domains

```bash
# Create script to add all domains via API

cat > /tmp/create_domains.sh << 'SCRIPT'
#!/bin/bash

API_KEY="YOUR_MAILCOW_API_KEY_HERE"
BASE_URL="https://jerry.magiiic.com/api/v1"

# List of all 50 domains
DOMAINS=(
    "ali.re"
    "carolinevanhoek.be"
    "cosy-rentals.com"
    # ... (add all 50 domains)
)

for domain in "${DOMAINS[@]}"; do
    echo "Creating domain: $domain"
    
    curl -X POST "$BASE_URL/add/domain" \
      -H "X-API-Key: $API_KEY" \
      -H "Content-Type: application/json" \
      -d "{\"domain\": \"$domain\"}" \
      2>/dev/null | jq .
    
    # Small delay to avoid rate limiting
    sleep 1
done
SCRIPT

# First, get your API key from mailcow
# Mailcow Admin > Settings > API Keys > Your API Key
# Edit script above with your key

# Execute
bash /tmp/create_domains.sh
```

### Step 2.2: Import All Mailboxes

**Option A: Via CSV Import (if UI supports batch)**

```
Mailcow Admin:
1. Mailbox > Mailboxes
2. Look for "Import Mailboxes" or "Batch Import"
3. Upload: /tmp/all_users_clean.csv
4. Mailcow validates and imports
```

**Option B: Via API (most reliable)**

```bash
cat > /tmp/import_mailboxes.sh << 'SCRIPT'
#!/bin/bash

API_KEY="YOUR_API_KEY"
BASE_URL="https://jerry.magiiic.com/api/v1"

# Read CSV (skip header)
tail -n +2 /tmp/all_users_clean.csv | while IFS=, read -r domain local password name quota active; do
    echo "Creating mailbox: $local@$domain"
    
    curl -X POST "$BASE_URL/add/mailbox" \
      -H "X-API-Key: $API_KEY" \
      -H "Content-Type: application/json" \
      -d "{
        \"domain\": \"$domain\",
        \"local_part\": \"$local\",
        \"password\": \"$password\",
        \"name\": \"$name\",
        \"quota\": $quota,
        \"active\": 1
      }" \
      2>/dev/null | jq -r '.status // .error // "Unknown"'
    
    sleep 0.5  # Rate limiting
done
SCRIPT

bash /tmp/import_mailboxes.sh
```

### Step 2.3: Import Aliases

```bash
# Extract aliases from mungo
cat > /tmp/extract_aliases.sh << 'SCRIPT'
#!/bin/bash

# From /tmp/all-virtual.txt, extract aliases
# Format: destination@domain    source1@domain, source2@domain

grep -E "^[a-z].*@" /tmp/all-virtual.txt | grep -v "^\." > /tmp/aliases.txt

# Create CSV: source_address, destination_address
echo "address,goto" > /tmp/aliases_import.csv

while read line; do
    dest=$(echo "$line" | awk '{print $1}')
    sources=$(echo "$line" | cut -d$'\t' -f2- | tr ',' '\n')
    
    for source in $sources; do
        source=$(echo "$source" | xargs)  # trim whitespace
        if [ -n "$source" ]; then
            echo "$source,$dest" >> /tmp/aliases_import.csv
        fi
    done
done < /tmp/aliases.txt
SCRIPT

bash /tmp/extract_aliases.sh

# Import aliases via API
cat > /tmp/import_aliases.sh << 'SCRIPT'
#!/bin/bash

API_KEY="YOUR_API_KEY"
BASE_URL="https://jerry.magiiic.com/api/v1"

tail -n +2 /tmp/aliases_import.csv | while IFS=, read -r address goto; do
    echo "Creating alias: $address -> $goto"
    
    curl -X POST "$BASE_URL/add/alias" \
      -H "X-API-Key: $API_KEY" \
      -H "Content-Type: application/json" \
      -d "{
        \"address\": \"$address\",
        \"goto\": \"$goto\",
        \"active\": 1
      }" \
      2>/dev/null | jq -r '.status // "OK"'
    
    sleep 0.5
done
SCRIPT

bash /tmp/import_aliases.sh
```

### Step 2.4: Restore Mail Data

```bash
# Copy all mail into mailcow docker volume
ssh user@jerry "cd /tmp && tar -tzf all-vmail-data.tar.gz | head" 
# Verify tar integrity first

# Extract to mailcow volume
ssh user@jerry << 'REMOTE'
# On jerry:
cd /tmp
docker cp all-vmail-data.tar.gz mailcow_vmail-vol_1:/var/vmail/

# Extract
docker exec mailcow_vmail-vol_1 tar -xzf /var/vmail/all-vmail-data.tar.gz -C /var/vmail/

# Fix permissions (critical)
docker exec mailcow_vmail-vol_1 chown -R 5000:5000 /var/vmail/

# Verify structure
docker exec mailcow_vmail-vol_1 find /var/vmail -type d -maxdepth 1 | wc -l
# Should show ~50 domains
REMOTE
```

### Step 2.5: Restart Mailcow Services

```bash
# On jerry
sudo docker-compose restart dovecot postfix

# Wait 2 minutes
sleep 120

# Verify all services running
sudo docker-compose ps
```

---

## Phase 3: DNS Simultaneous Cutover (30-60 minutes)

### CRITICAL: All Domains Switch at Once

```
Why simultaneous?
✅ All domains move at same time
✅ No confusion about which server has which domain
✅ No need to contact customers per-domain
✅ All MX records point to single source of truth (jerry)
✅ Easy to rollback if needed (switch MX back to mungo)
```

### Step 3.1: Schedule Cutover Window

```
Recommended timing:
- Sunday 2:00-4:00 AM (off-peak)
- Allows full morning for monitoring
- Minimize customer impact if issues

Notify customers (send Friday):
"Scheduled mail server maintenance
Date: [Sunday]
Time: [2:00-4:00 AM]
Expected duration: 1 hour
Your mail provider: [no change needed]
Action required: None - automatic transition"
```

### Step 3.2: Pre-Cutover Verification (30 minutes before)

```bash
# On jerry, verify ready:
sudo docker-compose ps
# All containers must show "Up"

# Check logs for errors
sudo docker-compose logs | grep -i "error" | tail -20

# Verify disk space
df -h /var/lib/docker/volumes/

# Test IMAP/SMTP locally
docker exec mailcow_dovecot telnet localhost 143
# Should respond with * OK ... Dovecot

# Create test mailbox for quick validation
# (use one mailbox from imported data)
```

### Step 3.3: Execute DNS Cutover

```
At scheduled cutover time (e.g., 2:00 AM):

1. Update DNS PROVIDER records for ALL domains simultaneously:

For domains using mail.magiiic.com:
   Update: mail.magiiic.com A record → jerry's IP
   Priority: Set TTL to 300 (5 minutes) for faster propagation

For domains with their own mail.domain.com:
   Update: mail.domain.com A record → jerry's IP
   
For all domains' MX records:
   Change: MX 10 jerry.magiiic.com (from mungo.magiiic.com)
   Delete: MX 20 mungo.magiiic.com (remove backup)

2. Verify all changes submitted to DNS provider

3. Monitor propagation (next 30-60 minutes)
```

### Step 3.4: Monitor Propagation

```bash
# Check DNS propagation across different servers

# Wait 5 minutes, then start checking
watch -n 10 "dig +short @8.8.8.8 mail.magiiic.com A"
# Should return jerry's IP

# Check MX records
watch -n 10 "dig +short @8.8.8.8 mail.magiiic.com MX"
# Should show only jerry

# For specific customer domains, test some:
dig +short @8.8.8.8 carolinevanhoek.be MX
dig +short @8.8.8.8 cosy-rentals.com MX
# Should all return jerry's MX
```

### Step 3.5: Post-Cutover Validation (1 hour after cutover)

```bash
# On jerry, monitor mail arrival:
sudo docker-compose logs -f postfix | grep "message delivered"
# Should see continuous stream of delivered messages

# Test sending emails
# Send test emails to multiple domains
# Check they arrive and show correct DKIM/SPF

# Check for errors
sudo docker-compose logs postfix | grep -i "error\|bounce\|failed"
# Should be minimal

# Monitor both servers' logs
# mungo should show DECREASING traffic
# jerry should show INCREASING traffic
```

---

## Phase 4: Parallel Operation (2-4 weeks)

### Week 1: Intensive Monitoring

```
Daily checks:
□ Morning: Check mailcow logs for overnight errors
  docker-compose logs --since 8h | grep -i error

□ Verify domain counts
  docker-compose exec dovecot find /var/vmail -maxdepth 1 -type d | wc -l
  Should show ~50 domains

□ Check disk usage growth (normal daily variation)
  du -sh /var/lib/docker/volumes/mailcow-dockerized_vmail-vol-1/_data/

□ Spot-check random mailbox
  - Login webmail as different user each day
  - Verify mail arrives
  - Test send/receive

□ Monitor mungo (should be quiet)
  - Check if any mail arriving (should be minimal)
  - logs indicate decreased activity
```

### Week 2-3: Reduced Monitoring

```
Every 2-3 days:
□ Check postfix/dovecot logs
□ Send test email to multiple domains
□ Verify IMAP client still works
□ Check if customers reporting issues (should be none)
```

### Week 4: Stability Check

```
Final verification:
□ Full week with zero errors
□ No customer complaints
□ Antispam working effectively
□ Quotas accurate
□ Backups completing successfully
```

### Monitoring Commands

```bash
# General health
sudo docker-compose ps

# Recent mail activity
sudo docker-compose logs --tail 100 postfix | grep -E "from=|to="

# Error summary
sudo docker-compose logs postfix | grep -i "error" | wc -l
# Should be < 5 per day (normal errors)

# Dovecot index status
docker-compose logs dovecot | grep -i "index"

# Resource usage
docker stats --no-stream
```

---

## Phase 5: Decommission Mungo (After 2-4 weeks stable)

### Step 5.1: Verify No Traffic to Mungo

```bash
# On mungo, check recent mail activity
# Should show NONE or minimal traffic in last 24 hours

# Check postfix logs
sudo postlog | tail -100 | grep -i "delivered"
# Should be empty or very minimal

# Check mailbox access
# Should see no IMAP/POP3 connections
```

### Step 5.2: Remove Mungo from DNS

```bash
# Remove mungo from all DNS records

# Remove MX records pointing to mungo
# Update SPF records if they referenced mungo IP
  Old: "v=spf1 ip4:mungo-ip ip4:jerry-ip -all"
  New: "v=spf1 ip4:jerry-ip -all"

# This ensures no mail is delivered to mungo
```

### Step 5.3: Archive Mungo Data

```bash
# Create final backups
sudo tar -czf /archive/mungo-final-backup-$(date +%Y%m%d).tar.gz \
  /home/vmail /etc/postfix /etc/dovecot

# Verify archive
tar -tzf /archive/mungo-final-backup-*.tar.gz | head -20

# Store securely:
# - USB drive
# - Off-site storage
# - Keep for 3-6 months minimum
```

### Step 5.4: Power Down Mungo

```bash
# After archives confirmed:

# Graceful shutdown
sudo systemctl stop postfix dovecot

# Power down server
sudo poweroff

# Or in cloud environment:
# Delete instance/VM/droplet

# Keep in "offline" state for 1 month
# In case issue discovered and need to re-enable quickly
```

---

## Success Criteria

Migration is **complete and successful** when:

```
✅ All 50 domains on jerry.magiiic.com
✅ All 40 mailboxes working
✅ All ~300 aliases working
✅ Mail delivery fully functional
✅ Users can access webmail, IMAP, POP3
✅ IMAP/POP3 clients working
✅ SMTP sending working
✅ Auto-reply/filters/forwarding working
✅ Antispam more effective than before
✅ No errors in logs (< 5/day normal)
✅ Zero customer complaints
✅ Parallel operation stable (2-4 weeks)
✅ mungo successfully powered down
✅ All data backed up
```

---

## Rollback Procedure (If Critical Issue)

**If major problem detected during cutover:**

```
IMMEDIATE (within 1 hour):
1. Change DNS MX records back to mungo
2. Monitor: Mail should route to mungo within 30-60 min
3. Notify customers: Brief outage, resolving

POST-INCIDENT:
1. Investigate what went wrong on jerry
2. Fix issues
3. Retry full cutover next weekend
4. Learning: What to improve before retry
```

**Advantage of parallel operation:**
- Both servers active for 2-4 weeks
- Safe to troubleshoot jerry while mungo handles production
- Can try cutover multiple times if needed

---

## Estimated Timeline

```
Monday 2 AM:
  - Execute simultaneous DNS cutover
  - 30-60 min for propagation
  - ~1 hour post-cutover validation
  → By Monday 5 AM: Full cutover complete

Monday-Friday:
  - Daily monitoring (15-30 min/day)
  - Spot-check with users
  
Monday 2 AM (following week):
  - Preliminary stability check

Week 3-4:
  - Reduce monitoring frequency
  - Prepare decommissioning plan

Week 5+:
  - Archive mungo
  - Power down
  - Decommission complete
  
Total active work: ~3-4 hours during cutover + 1-2 hours/day monitoring × 5 days = ~10-15 hours
```

