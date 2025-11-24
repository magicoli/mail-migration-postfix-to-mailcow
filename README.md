# Mailcow Server installation, setup and migration from standard postfix/dovecot

**DISCLAIMER**: YOUR MILEAGE MAY VARY. REVIEW ANY SCRIPTS BEFORE USING IT.

This is the memo of steps to migrate from standard postfix/dovecot to mailcow. It is not 
a comprehensive guide, but might help you get started with the migration process.
Feel free to contribute to this guide by submitting pull requests.

**Note:** This guide assumes you have a basic understanding of Linux and Docker.

**Servers:** oldmx.example.com → newmx.example.com | **DNS:** ns1 (ns1.example.com)  
**Scope:** ~50 domains, ~40 mailboxes, ~300 aliases  
**Updated:** 2025-11-13

---

## Important Prerequisites & Warnings

⚠️ **CRITICAL: Check disk space before migration!**

The migration script will fail if the destination volume runs out of space during rsync operations. While it would normally stop with an error message, it would leave the destination volume in an inconsistent state, while the source might already be marked as already migrated, complicating further troubleshooting.

**Before starting migration:**
1. Estimate total mail data size on oldmx: `du -sh /home/*/Maildir`
2. Add at least 20% margin for indexes, temporary files, and growth
3. Ensure Docker volume has sufficient space:
   ```bash
   df -h /var/lib/docker/volumes
   ```
4. If needed, expand the volume BEFORE migrating large domains

**Script execution location:**
- All scripts must be executed FROM the new Mailcow server (newmx)
- Scripts require SSH root access to oldmx and the DNS server (ns1)

**Error handling:**
- The migration script uses `set -euo pipefail` and will **immediately stop on any error**
- This is a safety feature to prevent silent failures and incomplete migrations
- Always check logs after migration to ensure completion

**Post-migration verification:**
- Use `tests/check-missing-mails-by-id` to verify mail integrity by comparing Maildir unique IDs
- This catches incomplete rsync operations that might have failed due to disk space or other issues

---

## Infrastructure

### Original mail server
- Users: `/etc/passwd`, `/etc/shadow`, `/etc/group`
- Maildirs: `/home/<user>@<domain>/` or `/home/<user>-<domain>/`
- Spool: `/var/spool/mail/`
- Aliases (virtual hosts): `/etc/postfix/virtual.d/<domain>`

We assume postfix virtual hosts on oldmx are saved in separate files in `/etc/postfix/virtual.d/<domainname>` (which is not the standard single `/etc/postfix/virtual` file). Adjust the script accordingly or split your current virtual hosts into multiple files in the expected location.

### New Mailcow mail server
- Install: `/opt/mailcow-dockerized/`
- Storage: Docker volume `mailcow-dockerized_vmail-vol-1`
- Config: MySQL DB (API-driven)
- Admin: https://newmx.example.com/
- Stack: Postfix, Dovecot, rspamd, SOGo, Nginx

### Bind nameserver
- Zones: `/etc/bind/zones/<domain>.zone`

Note: the name server configuration is not covered in this guide. The script assumes that you have ssh access to the primary name server, that it is already configured and functional, and that the primary name server would properly notify the slave nameservers on `rndc notify`.

---

## Migration Phases

Strategy: test the scripts with an existing, expandable domain (`test-domain.tld`), containing a few mailboxes and aliases, but without critical implications in case of failure, before expanding to a larger domain (`primary-domain.tld`) for real-life testing, then the full migration of remaining domains.

1. **Mailcow install + test-domain.tld test** ✅ DONE
2. **Antispam real-world test** ⏳ CURRENT
3. **Migration script development**
4. **Secondary domain test**
5. **Primary domain (primary-domain.tld)**
6. **Progressive rollout** (personal → friends → clients)
7. **Decommission oldmx**

---

## Phase 1: Mailcow + test-domain.tld ✅

**Done:**
- Docker + Mailcow installed
- test-domain.tld domain created
- test@test-domain.tld mailbox working
- Basic tests passed

---

## Phase 2: Antispam Test ⏳

**Goal:** Validate rspamd > SpamAssassin

We choose an existing, active user on oldmx (user@primary-domain.tld), and set a CC to a test user on new server (test@test-domain.tld). This allows to control the spam flow with real-life data, and make adjustments as needed, without interfering with actual user accounts.

**Setup:**
1. On oldmx: forward user@primary-domain.tld → test@test-domain.tld
2. Keep original on oldmx (no disruption)
3. Collect 1-2 weeks data

**Daily:**
- Check test@test-domain.tld for leaked spam
- Check spam folder for false positives
- Count caught vs missed

**Success:** 80%+ reduction, <1% false positives, confident

**Test options:**
- Real forward (best)
- GTUBE string test
- Mail-Tester.com

**Notes:**
- ✅ GAL is per-domain only

---

## Phase 3: Migration Script

**Script:** `./migration/mail-migration-mailcow`  

**Input:** domain name


**Does:**
1. Validate domain on oldmx
2. Collect users, mail, aliases
3. Create in Mailcow (API):
   - Domain
   - Mailboxes
   - Aliases
4. Rsync mail data to volume
5. Fix permissions (5000:5000)
6. Update DNS (newmx as MX 10, oldmx as MX 20)
7. Configure oldmx as relay
8. Verify everything works

**Output:** Log, status, rollback info

**Test:** Dry-run, on a domain not already moved on newmx (not test-domain.tld)

---

## Phase 4: Secondary Domain Test

**Goal:** Full script test with real domain

**Criteria:**
- Not critical
- Has mailboxes
- Has mail history
- Not primary-domain.tld

**Process:**
1. Run script
2. Day 1 verification
3. 3-5 days monitoring
4. Document issues

**Success:** Works without manual intervention, stable

Validation
- proper transfer of current mailboxes
- seamless transition on user-level (no noticeable changes from the user point of view, password kept...)
- proper relay on old server, proper reception on new server0
- proper handling of the mail received in the transition phase (oldmx must properly relay them, even if DNS update is not fully propagated)

---

## Phase 5: Primary Domain

**Domain:** primary-domain.tld  
**Duration:** 1-2 weeks

**Goal:** Live with it before client migrations

**Process:**
1. Run script
2. Daily monitoring
3. Use exclusively
4. Gain confidence

**Success:** No critical issues, confident

---

## Phase 6: Progressive Rollout

**Wave 1: Personal** (1 week)
- Your remaining domains
- Low risk

**Wave 2: Friends** (1-2 weeks)
- Non-paying
- 5-10/day
- Send heads-up

**Wave 3: Clients** (2-4 weeks)
- Paying
- 3-5/day
- Professional notice
- Close monitoring

**Per domain:**
1. Morning: Run script
2. Verify immediately
3. Monitor 24hrs
4. Next domain

**Both servers active:** Parallel operation throughout

---

## Phase 7: Reinstall oldmx with mailcow

**After:** Phase 6 + 2-4 weeks stable

oldmx is now the official relay and should not serve any domain or user as main. The transition has been done during the previous phases. Just give a few time to make sure both main and relay servers function as expected, then reinstall from scratch as a new mailcow relay, keeping only the list of relayed domains.

---

## Future Tasks (Not Immediate)

### Autoconfig/Autodiscover
- Configure Mailcow to provide mail.domain instead of newmx.example.com
- Per-domain mail server hostnames

### Invoice Ninja Integration
- Billing integration
- Automated invoicing
- Customer portal

### GAL Configuration
- Already per-domain (verified)
- Can disable per domain if needed
- Setting: E-mail > Domains > Edit > Global Address List

---

## Troubleshooting

### Services not starting
```bash
docker-compose ps
docker-compose logs <service>
netstat -tlnp | grep -E ":(25|80|443|143|993)"
docker-compose restart
```

### Mail not appearing
```bash
# Check data
docker exec mailcowdockerized-dovecot-mailcow-1 ls -la /var/vmail/<domain>/<user>/

# Fix permissions
docker exec mailcowdockerized-dovecot-mailcow-1 chown -R 5000:5000 /var/vmail/<domain>/

# Rebuild indexes
docker-compose exec dovecot-mailcow doveadm index -A
```

### Authentication failing
```bash
docker-compose logs dovecot-mailcow | tail -50
docker-compose exec dovecot-mailcow doveadm auth test user@domain.com
```

### DNS not propagating
```bash
dig +short <domain> MX
dig +short @8.8.8.8 <domain> MX
# Wait up to 48hrs with high TTL
```

---

## Rollback

**Phase 2:** Remove forward, no impact

**Phase 4:** Change MX back (oldmx=10), minimal impact

**Phase 5:** Change MX back, 30-60 min transition

**Phase 6 (single domain):** Change MX back for affected domain

**Phase 6 (critical):**
1. STOP migrations
2. ALL MX back to oldmx
3. mail.example.com A to oldmx
4. Wait 1-2hrs
5. Investigate

---

## Quick Reference

**Commands:**
```bash
# Status
docker-compose ps

# Logs
docker-compose logs <service>

# Restart
docker-compose restart <service>

# Migrate
,/migration/mail-migration-mailcow <domain>

# DNS check
dig +short <domain> MX

# Fix permissions
docker exec mailcowdockerized-dovecot-mailcow-1 chown -R 5000:5000 /var/vmail/<domain>/
```

**URLs:**
- Admin: https://newmx.example.com/
- Webmail: https://newmx.example.com/SOGo/

**Key Locations:**
- This repo: `~/mail-migration-postfix-to-mailcow/`
- Mailcow: `/opt/mailcow-dockerized/`
- DNS zones: `root@ns1:/etc/bind/zones/`
- oldmx virtuals: `/etc/postfix/virtual.d/`
