# Script Migration Mailcow - Task List

**Script:** `/opt/magic/bin/install-memos/mail-migration-mailcow`  
**Purpose:** Migrate single domain from mungo/hal to jerry (Mailcow)  
**Based on:** `/opt/magic/bin/install-memos/mail-migration`

**Environment**

jerry.magiiic.com:
- `/home/magic/mail-migration-postfix-to-mailcow`: this project working directory
- `/opt/mailcow-dockerized/`: mailcow docker installation
- `/var/lib/docker/volumes`: separate partition for docker volumes, including mailcow vmail storage

mungo.magiiic.com:
- `/etc/postfix/virtual.d/*`    # domains served locally
- `/etc/postfix/relay`          # relay-only domains
- `/home/<client>/<domain>/email/<mail-user>`

izia.magiiic.com (aka ns1.magiiic.com):
- `/etc/bind/named.conf.local`. # active domains
- `/etc/bind/zones/*.zone`      # live zone files (might include inactive domains)
- `/etc/bind/templates/*.zone`  # templates used to create zone files

all servers:
- `/opt/magic/bin`: collection of common scripts and tools
- `/opt/magic/bin/helpers`: source bash script with common usage functions
- `/opt/magic/etc`: configs shared accross servers

**Servers**
- `jerry.magiiic.com`: new mail server, mailcow
- `izia.magiiic.com`: primary DNS server, aka ns1.magiiic.com
- `mungo.magiiic.com`: current mail server, pure postfix/dovecot/spamassassin
- `hal.magiiic.com`: current mail relay (MX 20), pure postfix/spamassassin
- `herbie.magiiic.com`: obsolete mail server, could be seen in some outdated configs

---

## Execution Modes

### Mode 1: Inventory
```bash
mail-migration-mailcow --list-all
```
Scans all servers and produces domain inventory report

### Mode 2: Migration
```bash
mail-migration-mailcow <domain>
```
Migrates single domain through all phases

---

## PHASE 0: Domain Inventory (--list-all only)

### Task 0.1: Collect domains from mungo
```bash
# List virtual files
ls -1 /etc/postfix/virtual.d/ | grep -v "\.moved$"

# Extract users per domain
for domain in $(ls -1 /etc/postfix/virtual.d/); do
  users=$(grep -v "^#\|^$" /etc/postfix/virtual.d/$domain | wc -l)
  echo "$domain: $users aliases"
done
```

### Task 0.2: Collect domains from hal
```bash
# SSH to hal
ssh hal.magiiic.com "ls -1 /etc/postfix/virtual.d/"

# Also check by IP (hal may have different hostname)
HAL_IP=$(dig +short hal.magiiic.com A)
ssh root@$HAL_IP "ls -1 /etc/postfix/virtual.d/"
```

### Task 0.3: Collect domains from izia DNS
```bash
# SSH to izia
ssh izia.magiiic.com "ls -1 /etc/bind/zones/*.zone | sed 's|.*/||; s|\.zone$||'"

# Filter those with MX on magiiic.com
for zone in $(ssh izia "ls -1 /etc/bind/zones/*.zone"); do
  domain=$(basename $zone .zone)
  mx=$(ssh izia "grep MX $zone" | grep magiiic)
  [ -n "$mx" ] && echo "$domain has MX on magiiic.com"
done
```

### Task 0.4: Cross-reference and deduplicate
```bash
# Merge all lists
cat mungo_domains.txt hal_domains.txt izia_domains.txt | sort -u > all_domains.txt
```

### Task 0.5: Verify domain status
For each domain:
```bash
# Check public DNS
dig +short @8.8.8.8 $domain MX

# Check SOA
dig +short @8.8.8.8 $domain SOA

# Check whois (not expired)
whois $domain | grep -i "expir\|status"
```

### Task 0.6: Calculate sizes
```bash
# For each domain on mungo
for user in $(grep "@$domain" /etc/passwd | cut -d: -f1); do
  homedir=$(grep "^$user:" /etc/passwd | cut -d: -f6)
  size=$(du -sh $homedir 2>/dev/null | cut -f1)
  echo "$user: $size"
done

# Count users
user_count=$(grep "@$domain" /etc/passwd | wc -l)
```

### Task 0.7: Output table
```
DOMAIN               USERS  SIZE    CURRENT_MX           STATUS
-------------------- ------ ------- -------------------- --------
example.com          3      2.5G    mungo.magiiic.com    active
test.net             1      450M    hal.magiiic.com      active
old-domain.org       0      0       mungo.magiiic.com    expired
```

---

## PHASE 1: Pre-Migration (per domain)

### Task 1.1: Validate domain exists on mungo
```bash
# Check virtual file exists
[ -f /etc/postfix/virtual.d/$domain ] || exit 1

# Check DNS SOA
SOA=$(dig +short @8.8.8.8 $domain SOA)
echo "$SOA" | grep -q "ns1.magiiic.com" || { echo "SOA not on ns1"; exit 1; }
```

### Task 1.2: Collect users
```bash
# Get users for this domain
grep "@$domain\|[-]$domain" /etc/passwd > /tmp/$domain.passwd

# Example output:
# magic@van-helden.net:x:1001:1001::/home/magic@van-helden.net:/bin/bash
# olivier-van-helden.net:x:1002:1002::/home/olivier-van-helden.net:/bin/bash
```

### Task 1.3: Collect passwords
```bash
# Extract password hashes
for user in $(cut -d: -f1 /tmp/$domain.passwd); do
  grep "^$user:" /etc/shadow | cut -d: -f1,2
done > /tmp/$domain.shadow

# Example:
# magic@van-helden.net:$6$/QNYZe0d$lYmg4VSwrwtYlVvKoKD71...
```

### Task 1.4: Map users to email addresses
```bash
# Parse virtual file to determine mailboxes vs aliases
grep -v "^#\|^$" /etc/postfix/virtual.d/$domain > /tmp/$domain.virtual

# Identify mailboxes (user exists in passwd)
# Identify aliases (points to other address)

# Example logic:
# user@domain -> username  => mailbox
# alias@domain -> user@domain => alias
# forward@domain -> external@other.com => alias
```

### Task 1.5: Collect mail data
```bash
# For each user, find maildir
for user in $(cut -d: -f1 /tmp/$domain.passwd); do
  homedir=$(grep "^$user:" /etc/passwd | cut -d: -f6)
  
  # Maildir should be in home
  [ -d "$homedir/Maildir" ] && echo "$user: $homedir/Maildir"
  
  # Also check spool
  [ -f "/var/spool/mail/$user" ] && echo "$user: /var/spool/mail/$user (spool)"
done > /tmp/$domain.maildirs
```

### Task 1.6: Calculate total size
```bash
total_size=0
while read line; do
  path=$(echo $line | cut -d: -f2)
  size=$(du -sb "$path" 2>/dev/null | cut -f1)
  total_size=$((total_size + size))
done < /tmp/$domain.maildirs

echo "Total size: $(($total_size / 1024 / 1024))M"
```

---

## PHASE 2: Mailcow Setup

### Task 2.1: Get Mailcow API credentials
```bash
# Read API key from Mailcow config
API_KEY=$(docker exec mailcowdockerized-mysql-mailcow-1 \
  mysql -u mailcow -p$(grep DBPASS /opt/mailcow-dockerized/mailcow.conf | cut -d= -f2) mailcow \
  -sN -e "SELECT api_key FROM api WHERE active=1 LIMIT 1")

MAILCOW_HOST="jerry.magiiic.com"
API_URL="https://$MAILCOW_HOST/api/v1"
```

### Task 2.2: Create domain
```bash
curl -X POST "$API_URL/add/domain" \
  -H "X-API-Key: $API_KEY" \
  -H "Content-Type: application/json" \
  -d "{
    \"domain\": \"$domain\",
    \"description\": \"Migrated from mungo\",
    \"aliases\": 400,
    \"mailboxes\": 10,
    \"defquota\": 3072,
    \"maxquota\": 10240,
    \"quota\": 10240,
    \"active\": 1,
    \"relay_all_recipients\": 0
  }"

# Verify response
# Expected: {"type":"success","msg":"..."}
```

### Task 2.3: Create mailboxes with passwords
```bash
# For each user in passwd
while IFS=: read user hash; do
  # Convert username to email
  email="$user"  # Assuming user format is already email or user@domain
  
  # Extract just username part if needed
  local_part=$(echo $email | sed "s/@.*//")
  
  # Convert password hash
  mailcow_hash="{SHA512-CRYPT}$hash"
  
  # Create mailbox
  curl -X POST "$API_URL/add/mailbox" \
    -H "X-API-Key: $API_KEY" \
    -H "Content-Type: application/json" \
    -d "{
      \"local_part\": \"$local_part\",
      \"domain\": \"$domain\",
      \"name\": \"$local_part\",
      \"quota\": 3072,
      \"password\": \"temporary\",
      \"password2\": \"temporary\",
      \"active\": 1
    }"
  
  # Update password directly in MySQL (API doesn't accept custom hashes)
  docker exec mailcowdockerized-mysql-mailcow-1 \
    mysql -u mailcow -p$(grep DBPASS /opt/mailcow-dockerized/mailcow.conf | cut -d= -f2) mailcow \
    -e "UPDATE mailbox SET password='$mailcow_hash' WHERE username='$email';"
    
done < /tmp/$domain.shadow
```

### Task 2.4: Create aliases
```bash
# Parse virtual file
while read line; do
  # Skip comments and empty lines
  echo "$line" | grep -q "^#\|^$" && continue
  
  # Format: address  destination
  address=$(echo $line | awk '{print $1}')
  destination=$(echo $line | awk '{print $2}')
  
  # Skip if destination is a local user (that's a mailbox, not alias)
  grep -q "^$destination:" /tmp/$domain.passwd && continue
  
  # Create alias
  curl -X POST "$API_URL/add/alias" \
    -H "X-API-Key: $API_KEY" \
    -H "Content-Type: application/json" \
    -d "{
      \"address\": \"$address\",
      \"goto\": \"$destination\",
      \"active\": 1
    }"
    
done < /tmp/$domain.virtual
```

### Task 2.5: Verify API responses
```bash
# Check domain exists
curl -s "$API_URL/get/domain/$domain" -H "X-API-Key: $API_KEY" | jq .

# Check mailboxes created
curl -s "$API_URL/get/mailbox/all" -H "X-API-Key: $API_KEY" | jq ".[] | select(.domain==\"$domain\")"

# Check aliases created
curl -s "$API_URL/get/alias/all" -H "X-API-Key: $API_KEY" | jq ".[] | select(.domain==\"$domain\")"
```

---

## PHASE 3: Initial Mail Sync

### Task 3.1: Prepare Docker volume path
```bash
# Volume location
VMAIL_VOL="/var/lib/docker/volumes/mailcowdockerized_vmail-vol-1/_data"

# Create domain directory structure
mkdir -p "$VMAIL_VOL/$domain"
```

### Task 3.2: Rsync mail data
```bash
# For each maildir
while read line; do
  user=$(echo $line | cut -d: -f1)
  maildir=$(echo $line | cut -d: -f2 | xargs)  # trim spaces
  
  # Determine target path
  # Mailcow structure: /var/vmail/domain/user/
  target="$VMAIL_VOL/$domain/$user/"
  
  mkdir -p "$target"
  
  # Rsync with archive and verbose
  echo "Syncing $user..."
  rsync -av --progress "$maildir/" "$target/"
  
  # Also sync spool if exists
  if [ -f "/var/spool/mail/$user" ]; then
    # Import spool to Maildir format
    # This needs mb2md or manual import
    echo "WARNING: Spool file exists for $user, needs manual import"
  fi
  
done < /tmp/$domain.maildirs

echo "Initial sync complete"
```

### Task 3.3: Fix permissions
```bash
# Mailcow uses vmail user (UID 5000)
echo "Fixing permissions..."
chown -R 5000:5000 "$VMAIL_VOL/$domain"

# Verify
ls -la "$VMAIL_VOL/$domain"
```

### Task 3.4: Restart Dovecot
```bash
cd /opt/mailcow-dockerized
docker-compose restart dovecot-mailcow

# Wait for restart
sleep 10

# Check status
docker-compose ps dovecot-mailcow
```

### Task 3.5: Verify mail appears
```bash
# Test with webmail
echo "Please verify in webmail: https://jerry.magiiic.com/SOGo/"
echo "Login with any migrated account to check mail appears"

# Or test via IMAP
# doveadm mailbox list -u user@domain
```

---

## PHASE 4: Configure Relay

### Task 4.1: Add domain to mungo relay
```bash
# SSH to mungo
ssh mungo.magiiic.com

# Check if /etc/postfix/relay exists
[ ! -f /etc/postfix/relay ] && touch /etc/postfix/relay

# Add domain if not present
grep -q "^$domain " /etc/postfix/relay || echo "$domain OK" >> /etc/postfix/relay

# Verify
cat /etc/postfix/relay | grep $domain
```

### Task 4.2: Move virtual file
```bash
# Create moved directory if needed
ssh mungo.magiiic.com "mkdir -p /etc/postfix/virtual.moved"

# Move virtual file
ssh mungo.magiiic.com "mv /etc/postfix/virtual.d/$domain /etc/postfix/virtual.moved/"

# Verify it's gone
ssh mungo.magiiic.com "ls /etc/postfix/virtual.d/$domain" 2>&1 | grep -q "No such file"
```

### Task 4.3: Reload Postfix on mungo
```bash
ssh mungo.magiiic.com "postfix reload"

# Or if postfix-reload script exists
ssh mungo.magiiic.com "/opt/magic/bin/postfix-reload"

# Verify
ssh mungo.magiiic.com "postfix status"
```

### Task 4.4: Verify relay works
```bash
# Send test email to domain
echo "Test relay" | mail -s "Relay test" test@$domain

# Check mungo logs
ssh mungo.magiiic.com "tail -f /var/log/mail.log | grep $domain"

# Should show: "relay=jerry.magiiic.com"
```

---

## PHASE 5: Final Sync

### Task 5.1: Wait for queue to clear
```bash
# Check mungo mail queue
queue_size=$(ssh mungo.magiiic.com "mailq | tail -1 | awk '{print \$5}'")

echo "Waiting for queue to clear (current: $queue_size)..."

while [ $queue_size -gt 0 ]; do
  sleep 30
  queue_size=$(ssh mungo.magiiic.com "mailq | tail -1 | awk '{print \$5}'")
  echo "Queue size: $queue_size"
done

echo "Queue clear"
```

### Task 5.2: Final incremental rsync
```bash
# Same as Task 3.2 but incremental
echo "Starting final sync..."

while read line; do
  user=$(echo $line | cut -d: -f1)
  maildir=$(echo $line | cut -d: -f2 | xargs)
  target="$VMAIL_VOL/$domain/$user/"
  
  # Incremental rsync (only new/changed files)
  rsync -av --delete --progress "$maildir/" "$target/"
  
done < /tmp/$domain.maildirs

echo "Final sync complete"
```

### Task 5.3: Verify sync
```bash
# Compare counts
echo "Verifying sync..."

for user in $(cut -d: -f1 /tmp/$domain.maildirs); do
  source_count=$(find $(grep "^$user:" /tmp/$domain.maildirs | cut -d: -f2) -type f | wc -l)
  target_count=$(find "$VMAIL_VOL/$domain/$user" -type f | wc -l)
  
  echo "$user: source=$source_count target=$target_count"
  
  if [ $source_count -ne $target_count ]; then
    echo "WARNING: Counts don't match for $user!"
  fi
done
```

---

## PHASE 6: DNS Cutover

### Task 6.1: Get current zone file
```bash
# SSH to izia
scp root@izia.magiiic.com:/etc/bind/zones/$domain.zone /tmp/$domain.zone.orig

# Backup
cp /tmp/$domain.zone.orig /tmp/$domain.zone.backup
```

### Task 6.2: Update MX records
```bash
# Edit zone file
# Change:
#   @ MX 10 mungo.magiiic.com.
# To:
#   @ MX 10 jerry.magiiic.com.
#   @ MX 20 mungo.magiiic.com.

sed -i 's/^\(\s*\)MX\s\+10\s\+mungo\.magiiic\.com\.$/\1MX\t10 jerry.magiiic.com.\n\1MX\t20 mungo.magiiic.com./' /tmp/$domain.zone.orig
```

### Task 6.3: Update SPF record
```bash
# Get jerry IP
JERRY_IP=$(dig +short jerry.magiiic.com A)

# Add to SPF if not present
# Example SPF: "v=spf1 mx a:mungo.magiiic.com ~all"
# Becomes: "v=spf1 mx a:jerry.magiiic.com a:mungo.magiiic.com ~all"

# This is complex, may need manual editing
echo "TODO: Update SPF to include jerry.magiiic.com"
```

### Task 6.4: Get DKIM key from Mailcow
```bash
# Get DKIM public key
docker exec mailcowdockerized-rspamd-mailcow-1 cat /data/dkim/keys/$domain.txt

# Extract key value
DKIM_KEY=$(docker exec mailcowdockerized-rspamd-mailcow-1 cat /data/dkim/keys/$domain.txt | grep -oP 'p=\K[^"]+')

# Add DKIM record to zone
# Format: dkim._domainkey IN TXT "v=DKIM1; k=rsa; p=MIIB..."
echo "dkim._domainkey\tIN TXT \"v=DKIM1; k=rsa; p=$DKIM_KEY\"" >> /tmp/$domain.zone.orig
```

### Task 6.5: Increment serial
```bash
# Get current serial
SERIAL=$(awk '/SOA/,/\)/ {if ($1 ~ /^[0-9]+$/) {print $1; exit}}' /tmp/$domain.zone.orig)

# Generate new serial (YYYYMMDDNN)
NEW_SERIAL=$(date +%Y%m%d01)

# If same day, increment
if [ $NEW_SERIAL -le $SERIAL ]; then
  NEW_SERIAL=$(($SERIAL + 1))
fi

# Update serial
sed -i "s/$SERIAL/$NEW_SERIAL/" /tmp/$domain.zone.orig
```

### Task 6.6: Verify zone file syntax
```bash
# Copy to izia temp
scp /tmp/$domain.zone.orig root@izia.magiiic.com:/tmp/$domain.zone.new

# Check syntax
ssh izia.magiiic.com "named-checkzone $domain /tmp/$domain.zone.new"

# If OK, deploy
if [ $? -eq 0 ]; then
  ssh izia.magiiic.com "cp /tmp/$domain.zone.new /etc/bind/zones/$domain.zone"
else
  echo "ERROR: Zone file syntax error!"
  exit 1
fi
```

### Task 6.7: Reload DNS
```bash
ssh izia.magiiic.com "rndc freeze $domain && rndc reload $domain && rndc thaw $domain"

# Notify secondaries
ssh izia.magiiic.com "rndc notify $domain"
```

### Task 6.8: Verify propagation
```bash
# Wait a bit
sleep 10

# Check local NS
dig @izia.magiiic.com $domain MX +short

# Check public DNS
dig @8.8.8.8 $domain MX +short

# Should show:
# 10 jerry.magiiic.com.
# 20 mungo.magiiic.com.
```

---

## PHASE 7: Verification

### Task 7.1: Test webmail logins
```bash
echo "Testing webmail logins..."
echo "URL: https://jerry.magiiic.com/SOGo/"

# For each user, attempt login (manual or automated)
# Can use curl to test:
for user in $(cut -d: -f1 /tmp/$domain.passwd); do
  echo "Test login for: $user@$domain"
  # Manual verification recommended
done
```

### Task 7.2: Test IMAP/SMTP
```bash
# Test IMAP
echo "Testing IMAP..."
telnet jerry.magiiic.com 143
# a LOGIN user@domain password
# a LIST "" "*"
# a LOGOUT

# Test SMTP
echo "Testing SMTP..."
telnet jerry.magiiic.com 25
# EHLO test
# MAIL FROM: test@$domain
# RCPT TO: external@example.com
# DATA
# Test message
# .
# QUIT
```

### Task 7.3: Send/receive test
```bash
# Send from domain
echo "Test from $domain" | mail -s "Test outbound" external@example.com

# Send to domain
echo "Test to $domain" | mail -s "Test inbound" test@$domain

# Check logs
docker-compose logs -f postfix-mailcow | grep $domain
docker-compose logs -f dovecot-mailcow | grep $domain
```

### Task 7.4: Check for errors
```bash
# Mailcow logs
cd /opt/mailcow-dockerized
docker-compose logs --tail=100 | grep -i "error\|fail\|warn" | grep $domain

# Mungo logs
ssh mungo.magiiic.com "tail -100 /var/log/mail.log | grep $domain"
```

### Task 7.5: Verify relay path
```bash
# Send email to domain
echo "Relay test" | mail -s "Test relay path" test@$domain

# Check mungo forwards to jerry
ssh mungo.magiiic.com "tail -f /var/log/mail.log" | grep $domain
# Should see: relay=jerry.magiiic.com

# Check jerry receives
docker-compose logs -f postfix-mailcow | grep $domain
# Should see: from=<...> to=<test@$domain> status=sent
```

---

## Error Handling

### API Errors
```bash
# If API call fails, check response
response=$(curl -s -w "\n%{http_code}" "$API_URL/...")
body=$(echo "$response" | head -n -1)
code=$(echo "$response" | tail -n 1)

if [ "$code" != "200" ]; then
  echo "API ERROR: $body"
  # Rollback?
fi
```

### Rsync Errors
```bash
# Use --log-file for debugging
rsync -av --log-file=/tmp/rsync-$domain.log ...

# Check for errors
grep -i error /tmp/rsync-$domain.log
```

### DNS Errors
```bash
# If zone syntax bad, don't deploy
named-checkzone $domain /tmp/zone || { echo "Bad zone"; exit 1; }

# If reload fails, rollback
ssh izia "rndc reload $domain" || {
  echo "Reload failed, restoring backup"
  scp /tmp/$domain.zone.backup root@izia:/etc/bind/zones/$domain.zone
  ssh izia "rndc reload $domain"
}
```

---

## Rollback Procedure

### If migration fails before DNS cutover
```bash
# 1. Remove domain from Mailcow
curl -X POST "$API_URL/delete/domain" \
  -H "X-API-Key: $API_KEY" \
  -d "{\"domain\": \"$domain\"}"

# 2. Restore virtual file on mungo
ssh mungo.magiiic.com "mv /etc/postfix/virtual.moved/$domain /etc/postfix/virtual.d/"

# 3. Remove from relay
ssh mungo.magiiic.com "sed -i '/$domain/d' /etc/postfix/relay"

# 4. Reload postfix
ssh mungo.magiiic.com "postfix reload"

# 5. Clean up jerry volume
rm -rf "$VMAIL_VOL/$domain"

# DONE - domain back on mungo
```

### If migration fails after DNS cutover
```bash
# 1. Restore DNS
scp /tmp/$domain.zone.backup root@izia:/etc/bind/zones/$domain.zone
ssh izia "rndc reload $domain"

# 2. Wait for propagation
sleep 60

# 3. Then do rollback above

# NOTE: Brief mail interruption possible
```

---

## Summary Checklist

**Pre-migration:**
- [ ] Domain validated on mungo
- [ ] Users/passwords collected
- [ ] Mail data located
- [ ] Aliases identified
- [ ] Size calculated

**Mailcow setup:**
- [ ] Domain created
- [ ] Mailboxes created with passwords
- [ ] Aliases created
- [ ] API responses verified

**Mail sync:**
- [ ] Initial rsync complete
- [ ] Permissions fixed
- [ ] Dovecot restarted
- [ ] Mail visible in webmail

**Relay:**
- [ ] Domain in mungo relay
- [ ] Virtual file moved
- [ ] Postfix reloaded
- [ ] Relay tested

**Final sync:**
- [ ] Queue cleared
- [ ] Final rsync complete
- [ ] Sync verified

**DNS:**
- [ ] Zone file updated
- [ ] Serial incremented
- [ ] DNS reloaded
- [ ] Propagation verified

**Verification:**
- [ ] Webmail logins work
- [ ] IMAP/SMTP work
- [ ] Send/receive tested
- [ ] No errors in logs

---

**Status:** Ready for development
**Next:** Start coding Phase 0 (inventory)
