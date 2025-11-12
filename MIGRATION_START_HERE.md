# Mailcow Migration: Clean Start Guide
## Mungo → Jerry (Today's Deployment)

---

## Overview

You're migrating from **mungo.magiiic.com** (Postfix/Dovecot/SpamAssassin) to **jerry.magiiic.com** (Mailcow) with a 3-phase approach:

| Phase | Timeline | Action | Status |
|-------|----------|--------|--------|
| **1** | TODAY | Deploy Mailcow, test oli.re (3-4 hrs) | Start now |
| **2** | Week 1 | Migrate van-helden.net, test (3-5 days) | After Phase 1 ✅ |
| **3** | Week 2+ | Full 50-domain cutover + parallel ops (2-4 wks) | After Phase 2 ✅ |

---

## Quick Start: TODAY

**Go directly to:** `mailcow_quick_installation.md`

This document has:
- ✅ Docker installation
- ✅ Mailcow deployment (15-30 min)
- ✅ Test domain setup (oli.re)
- ✅ Quick validation tests
- ✅ Troubleshooting

**Expected completion: 3-4 hours**

---

## After Phase 1 Succeeds

**Go to:** `mailcow_van_helden_migration.md`

This document has:
- ✅ Export van-helden.net from mungo
- ✅ Import to mailcow
- ✅ Migrate mail data
- ✅ DNS configuration (secondary MX)
- ✅ Comprehensive testing (3-5 days)
- ✅ Troubleshooting & rollback plan

**Duration: 3-5 days total**

---

## After Phase 2 Succeeds

**Go to:** `mailcow_full_50domain_migration.md`

This document has:
- ✅ Export ALL 50 domains from mungo
- ✅ Create all domains in mailcow
- ✅ Import all mailboxes & aliases
- ✅ Migrate complete mail data
- ✅ **Simultaneous DNS cutover** (all domains at once)
- ✅ Parallel operation (2-4 weeks safety net)
- ✅ Decommission mungo

**Duration: ~1 hour cutover + 2-4 weeks parallel ops**

---

## Why This 3-Phase Approach?

### Phase 1: Validate Mailcow Works
- Quick test with non-critical domain (oli.re)
- Prove installation and basic functionality
- NO customer impact if issues

### Phase 2: Test with Real Data (YOUR domain)
- Full migration with real mailboxes
- Extensive testing from YOUR perspective
- Validate antispam improvement
- Gain confidence before customer migration

### Phase 3: Full Production Cutover
- ALL 50 domains switch simultaneously
- Avoids confusion (single source of truth)
- Both systems active 2-4 weeks (safety net)
- Can rollback if needed

---

## Key Advantages of Mailcow

✅ **Better Antispam:** rspamd (AI-based) vs SpamAssassin  
✅ **User Self-Service:** Password, auto-reply, filters, forwarding  
✅ **Professional UI:** Web admin interface + user portal  
✅ **Docker-based:** Easy to backup, restore, move  
✅ **All-in-one:** No separate components to manage  
✅ **Free:** Open source, no licensing costs  
✅ **Scales:** Works for 40 users today, 500+ later  

---

## Important Notes

### mungo stays UNCHANGED
- No modifications during migration
- Backup safety net if needed
- Can power down after 2-4 weeks of parallel ops

### DNS Simultaneous Cutover
- All 50 domains switch at once
- Customers don't need individual instructions
- Handles mail.their-domain + mail.magiiic.com configs automatically

### Parallel Operation
- Both servers active for 2-4 weeks
- Low risk approach
- Easy to rollback if issues found

---

## Document Index

1. **mailcow_quick_installation.md** - Start HERE (deploy today)
2. **mailcow_van_helden_migration.md** - Phase 2 (after oli.re test)
3. **mailcow_full_50domain_migration.md** - Phase 3 (after van-helden.net test)

---

## Questions?

Each document has:
- Detailed step-by-step commands
- Testing checklists
- Troubleshooting sections
- Rollback procedures

**Next action:** Open `mailcow_quick_installation.md` and start with Docker installation.

