# Migration Checklists: Quick Reference

## Phase 1: Mailcow Installation & oli.re Test
**Document:** `mailcow_quick_installation.md`  
**Duration:** 3-4 hours  
**Timeline:** TODAY

### Pre-Deployment
- [ ] jerry.magiiic.com server ready (fresh Debian)
- [ ] IP fixed and resolving correctly
- [ ] Reverse DNS resolving correctly
- [ ] Ports open: 25, 143, 993, 110, 995, 80, 443
- [ ] SSH access verified

### Deployment
- [ ] Docker installed
- [ ] docker-compose installed
- [ ] Current user added to docker group
- [ ] Mailcow cloned from GitHub
- [ ] generate_config.sh executed
- [ ] Services started (docker-compose up -d)
- [ ] All containers showing "Up" status
- [ ] Admin UI accessible (https://jerry.magiiic.com/admin)
- [ ] Admin password changed

### Test Domain (oli.re)
- [ ] oli.re domain created in mailcow
- [ ] test@oli.re mailbox created
- [ ] Webmail accessible
- [ ] IMAP port 143 responding
- [ ] Can send test email to external address
- [ ] Received test email from external address
- [ ] SPF/DKIM records visible in UI

### Validation Tests
- [ ] Webmail: Login works, can compose/receive
- [ ] IMAP: Client connects, can read mail
- [ ] SMTP: Client connects, can send mail
- [ ] Logs show no critical errors
- [ ] All tests pass ✅

### Sign-Off
- [ ] Ready to proceed to Phase 2
- [ ] Export van-helden.net data tonight (preparation)

---

## Phase 2: van-helden.net Migration & Testing
**Document:** `mailcow_van_helden_migration.md`  
**Duration:** 3-5 days  
**Timeline:** Week 1

### Pre-Migration (Day 1)
- [ ] Identify van-helden.net users from mungo
- [ ] Identify van-helden.net aliases from mungo
- [ ] Export mail data from mungo (/home/vmail/van-helden.net/)
- [ ] Create CSV: van-helden-users.csv
- [ ] Transfer exports to jerry (/tmp/)
- [ ] Verify transfers completed

### Create Domain & Users (Day 1)
- [ ] van-helden.net domain created in mailcow
- [ ] All mailboxes imported (via CSV or API)
- [ ] All aliases created
- [ ] Mail data extracted to docker volume
- [ ] Permissions fixed (chown 5000:5000)
- [ ] dovecot restarted

### DNS Configuration (Day 1)
- [ ] Added jerry as secondary MX (priority 20)
- [ ] Kept mungo as primary MX (priority 10)
- [ ] Updated SPF record to include jerry's IP
- [ ] Added DKIM records for jerry
- [ ] DNS changes submitted to registrar
- [ ] TTL set to 300 for faster propagation

### Basic Tests (Day 2)
- [ ] Webmail login works
- [ ] All mailboxes accessible
- [ ] All previous mail appears
- [ ] Can send/receive emails
- [ ] IMAP/POP3 access works
- [ ] No errors in logs

### Feature Tests (Day 3)
- [ ] Auto-reply setting works
- [ ] Email forwarding works
- [ ] Mail filters/Sieve rules work
- [ ] External emails pass SPF/DKIM check
- [ ] Antispam appears effective

### Extended Testing (Day 4-5)
- [ ] Daily log checks for errors
- [ ] IMAP client (Thunderbird/Outlook) works
- [ ] Mobile IMAP access works
- [ ] Performance acceptable
- [ ] No data loss detected
- [ ] Ready for Phase 3 ✅

### Sign-Off
- [ ] All tests passed
- [ ] Zero issues found
- [ ] Confident in system
- [ ] Ready for full 50-domain migration

---

## Phase 3: Full 50-Domain Cutover
**Document:** `mailcow_full_50domain_migration.md`  
**Duration:** ~1 hour cutover + 2-4 weeks parallel ops  
**Timeline:** Week 2 onwards

### Pre-Cutover Preparation (Day 1-2)
- [ ] Exported all users from mungo
- [ ] Exported all aliases from mungo
- [ ] Exported all mail data from mungo
- [ ] Created comprehensive CSV files
- [ ] Transferred all data to jerry
- [ ] Verified data integrity

### Import to Mailcow (Day 2)
- [ ] All 50 domains created
- [ ] All ~40 mailboxes imported
- [ ] All ~300 aliases imported
- [ ] All mail data extracted to volume
- [ ] Permissions fixed
- [ ] Services restarted
- [ ] Verified all domains present

### Pre-Cutover Verification (Day 2, 30 min before cutover)
- [ ] All docker containers running
- [ ] Logs show no errors
- [ ] Disk space available
- [ ] IMAP/SMTP responding
- [ ] Test mailbox accessible
- [ ] Jerry ready for traffic

### Scheduled Cutover (Off-peak: Sunday 2am recommended)
- [ ] All DNS changes prepared
- [ ] Scheduled maintenance window announced
- [ ] Update mail.magiiic.com A record to jerry
- [ ] Update all MX records to jerry
- [ ] Remove mungo from backup MX
- [ ] Monitor DNS propagation
- [ ] Watch postfix logs for delivery
- [ ] Check for errors in dovecot logs
- [ ] Send test emails to sample domains

### Post-Cutover Validation (1 hour after cutover)
- [ ] All domains resolving to jerry
- [ ] Mail arriving at jerry
- [ ] mungo receiving minimal traffic
- [ ] No bounce-back errors
- [ ] External tests confirm SPF/DKIM/DMARC pass
- [ ] Cutover successful ✅

### Parallel Operation: Week 1-4

**Daily Checks:**
- [ ] Morning: Review overnight error logs
- [ ] Check domain count (should be 50+)
- [ ] Spot-check 1-2 random mailboxes
- [ ] Verify mail arrival (grep postfix logs)
- [ ] Monitor mungo activity (should be minimal)

**Weekly Checks:**
- [ ] Email 2-3 customers: "Everything working?"
- [ ] Review full week's error logs
- [ ] Check disk usage growth
- [ ] Test mobile IMAP access
- [ ] Backup verification
- [ ] Performance review

**Week 4 Final Check:**
- [ ] Full week with zero critical errors
- [ ] Zero customer complaints
- [ ] Antispam working effectively
- [ ] Quotas accurate
- [ ] Backups completing successfully

### Decommission mungo (After Week 4)
- [ ] Verified no traffic to mungo (logs confirm)
- [ ] Removed mungo from all DNS MX records
- [ ] Updated SPF records (remove mungo IP)
- [ ] Archived mungo data to backup location
- [ ] Verified backup integrity
- [ ] Powered down mungo
- [ ] Released/deallocated resources

### Final Sign-Off
- [ ] All 50 domains live on jerry ✅
- [ ] All 40 mailboxes working ✅
- [ ] All 300 aliases working ✅
- [ ] Mail delivery fully functional ✅
- [ ] Users report no issues ✅
- [ ] Antispam improved ✅
- [ ] Backups secure ✅
- [ ] Migration COMPLETE ✅

---

## Troubleshooting Decision Tree

### Webmail not loading
- [ ] Check nginx container status: `docker-compose ps | grep nginx`
- [ ] Check nginx logs: `docker-compose logs nginx | tail -50`
- [ ] Verify port 80/443 open: `netstat -tlnp | grep -E ":(80|443)"`
- [ ] Restart nginx: `docker-compose restart nginx`

### IMAP/POP3 not responding
- [ ] Check dovecot: `docker-compose ps | grep dovecot`
- [ ] Check dovecot logs: `docker-compose logs dovecot`
- [ ] Verify ports open: `netstat -tlnp | grep -E ":(143|993|110|995)"`
- [ ] Restart dovecot: `docker-compose restart dovecot`

### Mail not being delivered
- [ ] Check postfix: `docker-compose ps | grep postfix`
- [ ] Check postfix logs: `docker-compose logs postfix | grep -i "bounce\|error"`
- [ ] Verify MX records: `dig +short domain.com MX`
- [ ] Check SPF/DKIM: `dig +short domain.com TXT`
- [ ] Restart postfix: `docker-compose restart postfix`

### Mail not appearing after import
- [ ] Verify extracted to correct location: `docker exec mailcow_vmail-vol_1 ls -la /var/vmail/`
- [ ] Check permissions: `docker exec mailcow_vmail-vol_1 find /var/vmail -type d | head -5`
- [ ] Force dovecot index: `docker-compose exec dovecot doveadm index -A`
- [ ] Wait 5 minutes, check webmail

### Quota issues
- [ ] Recalculate: `docker-compose exec dovecot doveadm quota recalc -A`
- [ ] Check actual usage: `du -sh /var/lib/docker/volumes/mailcow-dockerized_vmail-vol-1/_data/domain/`

### DNS not propagating
- [ ] Wait longer (up to 48 hours with high TTL)
- [ ] Test specific nameserver: `dig +short @8.8.8.8 domain.com MX`
- [ ] Lower TTL for faster next change
- [ ] Check DNS provider console for propagation status

---

## Emergency: Need to Rollback?

### Phase 1 Rollback
```
Just delete oli.re from mailcow admin
No customers affected
No action needed on mungo
```

### Phase 2 Rollback
```
1. Change van-helden.net MX priority back to mungo=10, jerry=20
2. Wait 30 minutes for DNS propagation
3. Users continue on mungo
4. Troubleshoot jerry, try again next week
```

### Phase 3 Rollback (During or just after cutover)
```
1. Change ALL MX records back to mungo
2. Update mail.magiiic.com A record back to mungo
3. Wait 30-60 minutes for DNS propagation
4. Mail routes back to mungo
5. Users won't lose mail (brief delays only)
6. Investigate issues, retry when resolved
```

---

## Success Metrics

### Phase 1 Success
- ✅ Mailcow installed without errors
- ✅ oli.re test domain works
- ✅ Mail can be sent and received
- ✅ All basic features tested

### Phase 2 Success
- ✅ van-helden.net fully migrated
- ✅ All mail data present
- ✅ All users can access accounts
- ✅ 3-5 days of testing completed
- ✅ Zero issues found
- ✅ You're confident in the system

### Phase 3 Success
- ✅ All 50 domains live on jerry
- ✅ DNS cutover completed
- ✅ Mail flowing correctly
- ✅ 2-4 weeks of parallel ops completed
- ✅ Zero customer complaints
- ✅ Antispam working better
- ✅ mungo powered down
- ✅ All backups secured

