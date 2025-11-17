# Mailcow Server installation, setup and migration from standard postfix/dovecot

**Servers:** mungo.magiiic.com → jerry.magiiic.com | **DNS:** izia (ns1.magiiic.com)  
**Scope:** ~50 domains, ~40 mailboxes, ~300 aliases  
**Updated:** 2025-11-13

---

## Infrastructure

### Mungo (Current)
- Users: `/etc/passwd`, `/etc/shadow`, `/etc/group`
- Maildirs: `/home/<user>@<domain>/` or `/home/<user>-<domain>/`
- Spool: `/var/spool/mail/`
- Aliases: `/etc/postfix/virtual.d/<domain>`
- Old script: `/opt/magic/bin/install-memos/mail-migration`

### Jerry (New)
- Install: `/opt/mailcow-dockerized/`
- Storage: Docker volume `mailcow-dockerized_vmail-vol-1`
- Config: MySQL DB (API-driven)
- Admin: https://jerry.magiiic.com/
- Stack: Postfix, Dovecot, rspamd, SOGo, Nginx

### DNS (izia)
- Zones: `/etc/bind/zones/<domain>.zone`

---

## Migration Phases

1. **Mailcow install + oli.re test** ✅ DONE
2. **Antispam real-world test** ⏳ CURRENT
3. **Migration script development**
4. **Secondary domain test**
5. **Primary domain (van-helden.net)**
6. **Progressive rollout** (personal → friends → clients)
7. **Decommission mungo**

---

## Phase 1: Mailcow + oli.re ✅

**Done:**
- Docker + Mailcow installed
- oli.re domain created
- test@oli.re mailbox working
- Basic tests passed

---

## Phase 2: Antispam Test ⏳

**Goal:** Validate rspamd > SpamAssassin

**Setup:**
1. Forward magic@van-helden.net → test@oli.re
2. Keep original on mungo (no disruption)
3. Collect 1-2 weeks data

**Daily:**
- Check test@oli.re for leaked spam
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

**Script:** `/opt/magic/bin/install-memos/mail-migration-mailcow`  
**Based on:** `/opt/magic/bin/install-memos/mail-migration`

**Input:** domain name


**Does:**
1. Validate domain on mungo
2. Collect users, mail, aliases
3. Create in Mailcow (API):
   - Domain
   - Mailboxes
   - Aliases
4. Rsync mail data to volume
5. Fix permissions (5000:5000)
6. Update DNS (jerry as MX 20, mungo stays 10)
7. Configure mungo relay
8. Verify everything works

**Output:** Log, status, rollback info

**Test:** Dry-run, on a domain not already moved on jerry (not oli.re)

---

## Phase 4: Secondary Domain Test

**Goal:** Full script test with real domain

**Criteria:**
- Not critical
- Has mailboxes
- Has mail history
- Not van-helden.net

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
- proper handling of the mail received in the transition phase (mungo must properly relay them, even if DNS update is not fully propagated)

---

## Phase 5: Primary Domain

**Domain:** van-helden.net  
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

## Phase 7: Reinstall Mungo with mailcow

**After:** Phase 6 + 2-4 weeks stable

Mungo is now the official relay and should not serve any domain or user as main. The transition has been done during the previous phases. Just give a few time to make sure both main and relay servers function as expected, then reinstall from scratch as a new mailcow relay, keeping only the list of relayed domains.

---

## Future Tasks (Not Immediate)

### Autoconfig/Autodiscover
- Configure Mailcow to provide mail.domain instead of jerry.magiiic.com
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

**Phase 4:** Change MX back (mungo=10), minimal impact

**Phase 5:** Change MX back, 30-60 min transition

**Phase 6 (single domain):** Change MX back for affected domain

**Phase 6 (critical):**
1. STOP migrations
2. ALL MX back to mungo
3. mail.magiiic.com A to mungo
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
/opt/magic/bin/install-memos/mail-migration-mailcow <domain>

# DNS check
dig +short <domain> MX

# Fix permissions
docker exec mailcowdockerized-dovecot-mailcow-1 chown -R 5000:5000 /var/vmail/<domain>/
```

**URLs:**
- Admin: https://jerry.magiiic.com/
- Webmail: https://jerry.magiiic.com/SOGo/

**Key Locations:**
- Mailcow: `/opt/mailcow-dockerized/`
- New script: `/opt/magic/bin/install-memos/mail-migration-mailcow`
- Old script: `/opt/magic/bin/install-memos/mail-migration`
- DNS zones: `root@ns1:/etc/bind/zones/`
- Mungo virtuals: `/etc/postfix/virtual.d/`

---

*Document will move to /opt/magic/bin/install-memos/ when migration complete*
