# Mailcow Migration Project: Complete Documentation

## 📋 Start Here

**👉 Open this file first:** `MIGRATION_START_HERE.md`

This gives you the complete overview and links to all other documents.

---

## 📁 Documentation Files

### Quick Reference & Tracking
- **`MIGRATION_START_HERE.md`** - Overview of 3-phase approach + links to all docs
- **`MIGRATION_CHECKLISTS.md`** - Printable checklists for each phase + troubleshooting

### Phase-Specific Guides
- **`mailcow_quick_installation.md`** - Deploy Mailcow TODAY (3-4 hours)
  - Docker setup
  - Mailcow installation  
  - oli.re test domain validation
  
- **`mailcow_van_helden_migration.md`** - Test with YOUR domain (3-5 days)
  - Export van-helden.net from mungo
  - Import to mailcow
  - Comprehensive testing
  - Rollback plan

- **`mailcow_full_50domain_migration.md`** - Full production cutover
  - Export all 50 domains
  - Simultaneous DNS cutover
  - Parallel operation (2-4 weeks)
  - Decommission mungo

### Reference Material
- **`mail_server_migration_guide.md`** - Original comprehensive guide
  - Solution comparison (Mailcow vs Mailu vs alternatives)
  - Mailcow vs Mailu detailed analysis
  - User management capabilities
  - Billing integration notes

---

## 🚀 Quick Start Path

### TODAY: Deploy Mailcow
```
1. Open: mailcow_quick_installation.md
2. Install Docker
3. Deploy Mailcow on jerry.magiiic.com
4. Test with oli.re domain
5. Validate everything works
Duration: 3-4 hours
```

### WEEK 1: Test with van-helden.net
```
1. Open: mailcow_van_helden_migration.md
2. Export van-helden.net from mungo
3. Import mailboxes to jerry
4. Migrate mail data
5. Set up secondary MX (both servers active)
6. Test for 3-5 days
Duration: 3-5 days
```

### WEEK 2+: Full Production Migration
```
1. Open: mailcow_full_50domain_migration.md
2. Export all 50 domains
3. Import all to mailcow
4. Simultaneous DNS cutover (all domains at once)
5. Run both servers in parallel (2-4 weeks)
6. Decommission mungo
Duration: 1 hour cutover + 2-4 weeks parallel ops
```

---

## ✅ Checklists

**Use:** `MIGRATION_CHECKLISTS.md`

Contains:
- Phase 1 checklist (installation)
- Phase 2 checklist (van-helden.net)
- Phase 3 checklist (full migration)
- Troubleshooting decision tree
- Rollback procedures

---

## 🎯 Key Decisions Made

✅ **Solution:** Mailcow (not Mailu)
- Better admin UI and user self-service
- Professional antispam (rspamd vs SpamAssassin)
- More flexible and scalable
- Same cost (both free open-source)

✅ **Approach:** 3-Phase with testing
- Phase 1: Quick tech validation (oli.re)
- Phase 2: Full user testing (van-helden.net)
- Phase 3: Production cutover (all 50 domains)

✅ **Cutover:** Simultaneous (all domains at once)
- Avoids per-domain confusion
- No need to contact each customer
- Single DNS switch point
- Easy to rollback if needed

✅ **Safety:** Parallel operation
- Both servers active for 2-4 weeks
- Safety net for troubleshooting
- Can switch back instantly if issues

---

## 📊 Timeline

| Phase | Duration | When | Status |
|-------|----------|------|--------|
| 1: Deploy & Test | 3-4 hrs | TODAY | ⏳ Ready to start |
| 2: van-helden.net | 3-5 days | Week 1 | ⏳ After Phase 1 ✅ |
| 3: Full Migration | ~1 hr cutover + 2-4 wks | Week 2+ | ⏳ After Phase 2 ✅ |
| **Total** | ~50 hrs + monitoring | 8 weeks | ✅ Timeline |

---

## 🔧 Technical Stack

**Current (mungo):**
- Postfix
- Dovecot
- SpamAssassin

**New (jerry):**
- Mailcow (Docker-based)
  - Postfix (SMTP)
  - Dovecot (IMAP/POP3)
  - rspamd (Advanced antispam)
  - ClamAV (Antivirus)
  - Web UI (Admin + User portal)

---

## 💡 Key Files Location

### Current Mail Server
```
/home/magic/workspace/mungo/etc/postfix/    - Current Postfix config
/home/magic/workspace/mungo/etc/postfix/virtual.d/ - Domain aliases
/home/magic/workspace/mungo/etc/dovecot/    - Current Dovecot config
```

### New Mail Server
```
jerry.magiiic.com:
  /opt/mailcow-dockerized/                  - Mailcow installation
  /var/lib/docker/volumes/                  - Docker persistent data
```

---

## 🆘 Need Help?

### During Each Phase
1. Check the phase-specific document for step-by-step commands
2. Refer to the troubleshooting section in that document
3. Use MIGRATION_CHECKLISTS.md for quick reference

### Common Issues
- **Webmail not loading?** → See: mailcow_quick_installation.md (troubleshooting)
- **Mail not appearing?** → See: mailcow_van_helden_migration.md (troubleshooting)
- **DNS not propagating?** → See: mailcow_full_50domain_migration.md (DNS section)

---

## 📋 Before You Start

**Confirm you have:**
- ✅ jerry.magiiic.com server ready (fresh Debian)
- ✅ jerry's IP fixed and resolving
- ✅ jerry's reverse DNS set up
- ✅ Ports 25, 143, 993, 110, 995, 80, 443 open
- ✅ SSH access to both mungo and jerry
- ✅ Access to DNS registrar (to update records)

---

## 🎉 Success Looks Like

After full migration:
- ✅ All 50 domains on jerry.magiiic.com
- ✅ All 40 mailboxes working
- ✅ All 300 aliases working
- ✅ Mail delivery fully functional
- ✅ Antispam significantly improved
- ✅ Users report no issues
- ✅ mungo powered down
- ✅ All data backed up

---

**Next Step:** Open `MIGRATION_START_HERE.md` and begin Phase 1 deployment today!

