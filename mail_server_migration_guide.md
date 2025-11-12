# Mail Server Migration Guide: AI-Based Antispam Solutions

**Current Setup Analysis:**
- Mail Server: Postfix + Dovecot + SpamAssassin
- Scale: 40 mailboxes, ~300 aliases, 50 domains
- Pain Point: Inefficient antispam protection
- Strategy: Safe testing on 1 domain before full migration

---

## Solution Comparison

### 1. **Mailcow (Your Initial Idea)**

**Pros:**
- All-in-one solution (mail server + web UI + antispam suite)
- Modern web interface for management
- Built-in antispam: SpamAssassin + ClamAV + Fail2Ban
- Docker-based (easy deployment)
- Good for your scale
- Active community support
- Can integrate AI-based filtering via plugins

**Cons:**
- Docker dependency (not everyone prefers containers)
- Heavier resource requirements than bare metal
- Learning curve if you're used to manual config
- Less direct control vs manual setup

**AI Capabilities:**
- SpamAssassin uses Bayes machine learning
- Can integrate external ML services (rspamd instead of SA)
- Add-ons available for advanced filtering

**Estimated Resources:**
- CPU: 2-4 cores (small VPS sufficient)
- RAM: 4-8GB minimum
- Storage: 100GB+ (with mail history)

**Cost:** Free/Open-source

---

### 2. **rspamd + Postfix/Dovecot (Advanced Alternative)**

**Why Consider This:**
- Modern, lightweight replacement for SpamAssassin
- Better ML algorithms built-in
- Can integrate with neural networks
- Faster processing than SA
- Better false positive rates

**Setup:**
- Keep: Postfix + Dovecot
- Replace: SpamAssassin → rspamd
- Add: rspamd-web UI (optional)

**AI Features:**
- Built-in Bayes filtering
- Neural network spam detection
- LSTM-based classification available
- Fuzzy matching for mass mail detection
- Reputation scoring

**Pros:**
- Lighter weight than mailcow
- Familiar Postfix/Dovecot workflow
- Good ML capabilities
- Easier incremental migration

**Cons:**
- Still manual configuration
- No all-in-one UI (unless you add it)
- Learning rspamd syntax

**Estimated Resources:**
- CPU: 1-2 cores
- RAM: 2-4GB
- Storage: 50GB+

**Cost:** Free/Open-source

---

### 3. **Docker Mailserver + rspamd + Traefik**

**Why Consider This:**
- Minimal Docker stack
- Easy backup/restore
- Good balance of automation + control
- Single config file approach

**Pros:**
- Reproducible setup
- Easy domain testing
- Simpler than mailcow for small deployments
- Good documentation
- Can scale to your needs

**Cons:**
- Docker knowledge required
- Smaller community than mailcow

**Cost:** Free/Open-source

---

### 4. **Mailcow vs Paid Solutions (for comparison)**

**Paid Options (if considering):**
- **Gandi/OVH Managed Services** - Expensive, limited control
- **Proofpoint/Mimecast** - Enterprise pricing (overkill for 40 users)
- **Akenza/Sophos** - Better for larger deployments
- **AWS SES/Google Workspace** - Vendor lock-in

**Verdict:** For your scale and budget, open-source wins.

---

## Recommendation for Your Setup

### **Best Option: Mailcow**

**Reasons:**
1. Your scale (40 mailboxes) is perfect for mailcow
2. Unified management interface
3. Easy migration path from Postfix/Dovecot
4. Built-in antispam with ML capabilities
5. Easy testing on one domain before production
6. Mature and well-documented

### **Alternative: rspamd + Keep Current Stack**

**If you prefer:**
- Minimal changes to existing setup
- Lighter resource footprint
- Gradual migration approach

---

## Migration Strategy for Your Use Case

### Phase 1: Test Environment (Recommended)
```
Timeline: 1-2 weeks

1. Deploy mailcow on test server
2. Configure one of your 50 domains
3. Set MX records to test server
4. Test mailbox creation, SMTP, IMAP, POP3
5. Test antispam with sample mail
6. Evaluate performance and UX
```

### Phase 2: Production Migration
```
Timeline: 2-4 weeks (rolling migration)

For each domain:
1. Set up mailbox users in mailcow
2. Enable mail forwarding from old server
3. Gradually move users to new server
4. Run parallel for 2 weeks
5. Switch MX records
6. Monitor logs for issues
```

### Phase 3: Decommission Old Server
```
Timeline: After 1 month confirmation
- Archive old mail data
- Power down Postfix/Dovecot server
- Keep as backup for 3 months if possible
```

---

## Implementation Checklist

### Pre-Migration
- [ ] Backup current mail data
- [ ] Document current Postfix/Dovecot settings
- [ ] Document user accounts and aliases
- [ ] Document virtual domains configuration
- [ ] Test mailcow on staging environment

### Mailcow Setup
- [ ] Deploy mailcow (Docker)
- [ ] Configure SSL certificates (Let's Encrypt)
- [ ] Create mailboxes/aliases
- [ ] Configure antispam (rspamd/ClamAV)
- [ ] Setup backups
- [ ] Configure fail2ban

### Migration
- [ ] Configure domain on test
- [ ] Test all protocols (SMTP, IMAP, POP3)
- [ ] Test webmail access
- [ ] Test antispam rules
- [ ] Train Bayes filter
- [ ] Test forwarding from old server
- [ ] Verify SSL certificates
- [ ] Check DNS records

### Monitoring
- [ ] Monitor log files during migration
- [ ] Track delivery success rates
- [ ] Monitor false positives/negatives
- [ ] Performance metrics
- [ ] User issue reports

---

## Resources and Documentation

### Mailcow
- Official Docs: https://docs.mailcow.email/
- GitHub: https://github.com/mailcow/mailcow-dockerized
- Community: https://community.mailcow.email/

### rspamd (if choosing alternative)
- Official: https://rspamd.com/
- Docs: https://rspamd.com/doc/

### Setup Guides
- Mailcow Installation: https://docs.mailcow.email/en/getstarted/install/
- Migration: https://docs.mailcow.email/en/backup_restore/

---

## Estimated Timeline & Resources

### Hardware Requirements

**Option 1: Mailcow on VPS**
- VPS Size: 4GB RAM, 2 cores, 50GB SSD
- Cost: $10-20/month
- Setup Time: 4-6 hours
- Migration Time: 2-3 weeks (per-domain)

**Option 2: Existing Hardware**
- Dedicated VM or Server
- CPU: 2-4 cores
- RAM: 4GB (8GB recommended)
- SSD: 100GB (for mail + backups)

### Costs Summary
- **Software:** Free (all open-source)
- **Infrastructure:** $0 (reuse current) or $120-240/year (if VPS)
- **Time:** ~40 hours (setup + migration)
- **Training:** Low (mailcow UI is intuitive)

---

## Known Challenges & Solutions

### Challenge 1: Large Mail Migration
**Your situation:** 50 domains, potentially 100GB+ of mail
- Solution: Use `imapsync` or `doveadm backup` for gradual migration
- Can be scripted for automation

### Challenge 2: User Account Complexity
**Your situation:** 40 mailboxes + 300 aliases
- Solution: Mailcow can import from CSV
- Script to export from Postfix/Dovecot database

### Challenge 3: SPF/DKIM/DMARC Transition
**Your situation:** Existing records on 50 domains
- Solution: Mailcow auto-generates these
- Update DNS on per-domain basis during migration

### Challenge 4: Antispam Training
**Your situation:** New Bayes filter needs historical data
- Solution: Mailcow can import SpamAssassin learnings
- Train with existing spam/ham data

---

## Quick Start: Mailcow on Test Domain

```bash
# 1. Deploy mailcow
git clone https://github.com/mailcow/mailcow-dockerized
cd mailcow-dockerized
./generate_config.sh

# 2. Configure for test domain
# Edit docker-compose.yml for test domain setup

# 3. Start services
docker-compose up -d

# 4. Access web UI
https://your-test-domain.com/admin
```

---

## Final Recommendation

**✅ Go with Mailcow because:**
1. Perfect for your 40-user scale
2. Built-in advanced antispam (rspamd + ClamAV)
3. Zero cost
4. Easy rolling migration strategy
5. One domain testing possible
6. Better spam detection than SpamAssassin
7. Modern UI reduces admin burden

**Timeline:** Start with 1-2 week test on one domain, then 2-3 week full migration window.

**Next Steps:**
1. Review mailcow documentation
2. Provision test server (can be same hardware)
3. Deploy mailcow with one test domain
4. Run parallel systems for 2 weeks
5. Monitor metrics during and after
6. Gradually migrate remaining domains

---

**Questions to address before starting:**
- Do you have spare hardware/VPS for testing?
- What's your acceptable downtime window per domain?
- Do you want to migrate all mail history or start fresh per domain?
- Are your users on IMAP or POP3 primarily?
- Any special authentication backends (LDAP, AD)?

---

## Mailcow Billing System Integration

### Direct Billing Integration

**Native Mailcow Features:**
- **NO built-in billing system** - Mailcow is mail-only focused
- No invoice generation
- No subscription management
- No payment processing
- No usage tracking/metering

**Why?** Mailcow intentionally separates concerns - it's a mail server, not a hosting platform.

---

### Integration Options

#### Option 1: **WHMCS Integration (Recommended if you use it)**
```
If you currently use WHMCS:
✅ Works well
- WHMCS can manage mailcow via API
- Create/suspend/delete accounts
- Automate provisioning
- Track billing separately in WHMCS

Setup:
- WHMCS Provisioning Module exists
- API calls to mailcow for account changes
- Billing/invoicing in WHMCS
- Reports/stats pulled from mailcow
```

**Resources:**
- WHMCS Mailcow Module: https://github.com/search?q=mailcow+whmcs+module
- Documentation: https://docs.mailcow.email/en/third_party/third_party_overview/

#### Option 2: **Custom Integration (Most Common)**
```
Architecture:
┌─────────────────┐
│  Billing App    │ (Your choice: Odoo, Invoice Ninja, custom)
│  (invoicing,    │
│   payments)     │
└────────┬────────┘
         │ API calls
         ↓
┌─────────────────┐
│  Integration    │ (Custom script/webhook handler)
│  Layer          │
└────────┬────────┘
         │ REST API
         ↓
┌─────────────────┐
│  Mailcow        │ (Mail server)
│                 │
└─────────────────┘
```

**Popular Billing Systems Used with Mailcow:**

| System | Complexity | Cost | Integration |
|--------|-----------|------|-------------|
| **Invoice Ninja** | Low | Free/Paid | REST API to mailcow |
| **Odoo** | Medium | Free/Paid | Custom connector |
| **Stripe/Paddle** | Low | Variable | Webhook-based |
| **Directadmin** | High | Paid | Built-in (for shared hosting) |
| **Plesk** | High | Paid | Has mailcow support |
| **Custom PHP app** | High | Variable | Full control |

#### Option 3: **Directadmin + Mailcow**
```
If considering Directadmin:
✅ Better for small hosters
- Directadmin handles billing
- Mailcow handles mail
- Integration via API

Less complexity than pure mailcow
More expensive (~$50-100/month license)
```

#### Option 4: **Plesk + Mailcow**
```
If considering Plesk:
✅ Enterprise option
- Plesk: Billing + user management
- Mailcow: Mail delivery
- Tight integration available

Cost: ~$70-500/month depending on license
More heavyweight than needed for 40 users
```

---

### Your Specific Scenario (40 users, 50 domains)

**Question: Do you charge customers per mailbox?**

**If YES - Simple Invoice:**
```
Option A: Simple Billing (Recommended)
- Use Invoice Ninja or Wave (free)
- Manual invoicing monthly
- Track users in spreadsheet/DB
- Mailcow handles the mail
- Time investment: ~2 hrs/month

Option B: Custom Integration
- Simple Python/PHP script
- Cron job monthly
- Reads mailcow DB
- Generates invoices automatically
- Time investment: ~10-20 hrs setup + 1 hr/month maintenance

Option C: Use Directadmin
- Simpler but adds licensing cost
- More integrated UX
- Better for future growth (100+ users)
```

**If NO - Flat-rate hosting:**
```
Option A: Simple (Recommended)
- No integration needed
- One flat invoice per customer
- Mailcow handles mail
- Any invoicing tool works

Option B: Usage-based metering
- Complex: track storage/bandwidth
- Mailcow doesn't natively report these
- Would need custom scripts
- Not recommended for your scale
```

---

### Mailcow API Capabilities

**What Mailcow API can do:**
```python
# Example: Create mailbox via API
POST /api/v1/add/mailbox
{
  "domain": "example.com",
  "local_part": "john",
  "password": "secure_password",
  "name": "John Doe"
}

# List all mailboxes
GET /api/v1/get/mailbox/all

# Get usage stats
GET /api/v1/get/domain/stats

# Suspend/unsuspend
POST /api/v1/edit/mailbox

# Delete mailbox
POST /api/v1/delete/mailbox
```

**Billing-Relevant Stats Available:**
- Storage usage per mailbox
- Message count
- Login timestamps
- Bandwidth (limited)

**NOT Available (would require custom monitoring):**
- Detailed bandwidth tracking
- Service uptime metrics
- Support tickets
- Abuse reports

---

### Practical Integration Example (Python)

```python
#!/usr/bin/env python3
"""
Monthly billing script: Queries mailcow, generates invoice
"""

import requests
import json
from datetime import datetime

MAILCOW_API = "https://your-mailcow.com/api/v1"
API_KEY = "your-mailcow-api-key"

def get_all_mailboxes():
    """Get all mailboxes and their usage"""
    headers = {"X-API-Key": API_KEY}
    response = requests.get(f"{MAILCOW_API}/get/mailbox/all", headers=headers)
    return response.json()

def get_domain_stats(domain):
    """Get usage stats for domain"""
    headers = {"X-API-Key": API_KEY}
    response = requests.get(f"{MAILCOW_API}/get/domain/stats/{domain}", headers=headers)
    return response.json()

def generate_monthly_invoice():
    """Generate invoice from mailcow data"""
    mailboxes = get_all_mailboxes()
    invoice_date = datetime.now().strftime("%Y-%m")
    
    invoice = {
        "date": invoice_date,
        "items": []
    }
    
    for mailbox in mailboxes:
        domain = mailbox["domain"]
        address = mailbox["address"]
        storage_mb = mailbox["quota_used"] / 1024 / 1024
        
        # $5/mailbox flat rate or $0.10/GB storage
        cost = 5.0  # Simple flat rate
        
        invoice["items"].append({
            "email": address,
            "domain": domain,
            "storage_gb": storage_mb / 1024,
            "cost": cost
        })
    
    invoice["total"] = sum(item["cost"] for item in invoice["items"])
    print(json.dumps(invoice, indent=2))
    # Connect to your billing system here

if __name__ == "__main__":
    generate_monthly_invoice()
```

---

### Comparison: Billing Integration Options

| Approach | Setup Time | Monthly Effort | Cost | Scalability |
|----------|-----------|----------------|------|-------------|
| **Mailcow Only + Manual** | 0 hrs | 2 hrs | $0 | ~100 users |
| **Mailcow + Invoice Ninja** | 2 hrs | 0.5 hrs | Free | ~200 users |
| **Mailcow + Custom Script** | 15 hrs | 0.5 hrs | $0 | ~500 users |
| **Directadmin + Mailcow** | 8 hrs | 0 hrs | $50-100/mo | ~1000 users |
| **Plesk + Mailcow** | 12 hrs | 0 hrs | $70-500/mo | ~10k users |

---

### Deep Dive: Invoice Ninja

**Is It Free Self-Hosted?** ✅ **YES**

| Aspect | Details |
|--------|---------|
| **License** | Open Source (Elastic License) |
| **Source Code** | Available on GitHub |
| **Self-Hosted** | ✅ Free |
| **Cloud Hosted** | Paid (~$15-20/month) |
| **Cost (Self-Hosted)** | $0 |
| **Setup Difficulty** | Easy (Docker or manual PHP) |
| **Database** | MySQL/PostgreSQL required |

**GitHub:** https://github.com/invoiceninja/invoiceninja

---

### Invoice Ninja Self-Hosted Setup

#### Option A: Docker (Easiest - ~15 minutes)
```yaml
# docker-compose.yml for Invoice Ninja
version: '3.8'
services:
  app:
    image: invoiceninja/invoiceninja:5
    environment:
      APP_KEY: base64:your-secret-key-here
      DB_HOST: db
      DB_DATABASE: invoiceninja
      DB_USERNAME: invoiceninja
      DB_PASSWORD: securepass
    ports:
      - "8000:80"
    depends_on:
      - db
  
  db:
    image: mysql:8.0
    environment:
      MYSQL_DATABASE: invoiceninja
      MYSQL_USER: invoiceninja
      MYSQL_PASSWORD: securepass
      MYSQL_ROOT_PASSWORD: rootpass
    volumes:
      - db_data:/var/lib/mysql

volumes:
  db_data:
```

**Deploy:**
```bash
docker-compose up -d
# Access at http://localhost:8000
# Create admin account on first login
```

#### Option B: Traditional Install (Linux)
```bash
# Prerequisites
sudo apt-get install php8.1 php8.1-mysql nginx mysql-server

# Clone repository
git clone https://github.com/invoiceninja/invoiceninja.git
cd invoiceninja
git checkout v5  # Latest stable

# Install dependencies
composer install
cp .env.example .env
php artisan key:generate

# Setup database
mysql -u root -p < database.sql
php artisan migrate

# Start
php artisan serve
```

---

### Invoice Ninja Features for Your Use Case

**Built-In Features:**
- ✅ Client management (40 customers)
- ✅ Multiple currencies
- ✅ Custom invoice templates
- ✅ Recurring invoices (for monthly hosting)
- ✅ Email invoices directly to clients
- ✅ Payment tracking (unpaid/paid)
- ✅ Expense tracking
- ✅ Multi-user support
- ✅ API for automation
- ✅ Tax handling
- ✅ Client portal (they can view invoices online)

**Billing-Related Features:**
- Create invoice manually
- Generate recurring invoices monthly
- Track payment status
- Send reminders for overdue payments
- Generate reports

**NOT in Invoice Ninja:**
- Payment processing (no Stripe integration built-in, but webhooks available)
- Subscription management (but can be done via recurring invoices)
- Automated domain/mailbox provisioning

---

### Integration: Invoice Ninja + Mailcow + Stripe

**Complete Billing Workflow:**

```
┌──────────────────┐
│  Stripe Account  │ (Free account for receiving payments)
└────────┬─────────┘
         │ Webhook
         ↓
┌──────────────────┐
│ Your Server      │ (Custom script)
└────────┬─────────┘
         │ Update paid status
         ↓
┌──────────────────┐      ┌──────────────┐
│ Invoice Ninja    │      │  Mailcow     │
│ (Self-Hosted)    │◄────►│ (Mail server)│
│ - Track invoices │      │ - Mail       │
│ - Track payments │      │   delivery   │
└──────────────────┘      └──────────────┘

Workflow:
1. Invoice Ninja generates monthly invoice
2. Email sent to customer
3. Payment link (Stripe) included
4. Customer pays via Stripe
5. Webhook notifies your server
6. Invoice marked paid in Invoice Ninja
7. Mailbox remains active (or automatic renewal)
```

**Setup Time:** ~3-4 hours total

---

### Complete Budget Solution

**Your Setup:**
```
Hardware: 
  - 2GB RAM VPS or existing server
  - 20GB disk minimum
  - ~$0-5/month (if separate VPS)

Software:
  - Invoice Ninja: Free (self-hosted)
  - Mailcow: Free (self-hosted)
  - Stripe: Free account + 2.7% per transaction
  - Docker: Free
  - Total Cost: ~$0/month (+ Stripe fees on revenue)

Time Investment:
  - Setup: ~30 hours (one-time)
  - Maintenance: ~1 hour/month
  - Per-domain migration: ~2 hours each
```

**Example Monthly Cost for 40 Users:**
```
If charging $10/user/month:
  Revenue: $400/month
  Stripe fees: ~$10.80
  Your profit: $389.20

If charging $20/user/month:
  Revenue: $800/month
  Stripe fees: ~$21.60
  Your profit: $778.40
```

---

### Invoice Ninja: Pros & Cons

**Pros:**
- ✅ Free to self-host
- ✅ Open source (no vendor lock-in)
- ✅ Lightweight (2GB RAM sufficient)
- ✅ Professional invoices
- ✅ Client portal
- ✅ Recurring invoices perfect for your use case
- ✅ API available for automation
- ✅ Multiple user accounts
- ✅ Backup/restore easy

**Cons:**
- ❌ No automatic payment processing (manual Stripe setup needed)
- ❌ No automatic mailbox provisioning from invoices
- ❌ Requires separate payment processing
- ❌ Learning curve for advanced features (not needed for your scale)
- ❌ Requires maintenance (database backups, updates)

---

### Comparison: Invoice Ninja vs Alternatives

| Feature | Invoice Ninja | Wave | Square | Zoho |
|---------|---------------|------|--------|------|
| **Self-Hosted** | ✅ Free | ❌ No | ❌ No | ❌ No |
| **Setup Cost** | $0 | $0 | $0 | $0 |
| **Monthly Cost** | $0 | $0 | $0 | ~$10 |
| **Payment Processing** | ❌ Manual | ✅ Free* | ✅ Paid | ✅ Paid |
| **Recurring Invoices** | ✅ Yes | ✅ Yes | ✅ Yes | ✅ Yes |
| **Client Portal** | ✅ Yes | ✅ Yes | ✅ Yes | ✅ Yes |
| **API** | ✅ Yes | ⚠️ Limited | ✅ Yes | ✅ Yes |
| **Simplicity** | ⭐⭐⭐ | ⭐⭐⭐⭐ | ⭐⭐ | ⭐⭐ |

*Wave: Free invoicing + free payment processing, but limited features, cloud-only

---

### Recommendation for Your Setup

**✅ Use Invoice Ninja Self-Hosted**

**Why:**
1. **Cost:** $0 (self-hosted on your server or cheap VPS)
2. **Control:** All your data stays with you
3. **Scalability:** Works for 40 to 10,000+ clients easily
4. **Flexibility:** API available if you need automation later
5. **Professional:** Generates proper invoices (good for B2B clients)
6. **Maintenance:** Minimal (Docker makes it easy)

**Setup Path:**

```
Week 1:
  - Deploy Invoice Ninja (Docker) on server
  - Create client accounts for your 40 customers
  - Create invoice templates matching your brand
  - Setup Stripe account (free) for payment processing
  - Test invoice generation

Week 2:
  - Migrate to mailcow (as planned)
  - Create corresponding mailbox records
  - Send first invoice batch from Invoice Ninja
  - Monitor payment processing

Ongoing:
  - Generate recurring invoices monthly (5 min in Invoice Ninja UI)
  - Track payments
  - Mark invoices paid when Stripe confirms
  - Mailcow users remain active as long as account is paid
```

---

### Recommendation for Your Setup

---

## Mailcow vs Mailu: Detailed Comparison

### Overview
Both are Docker-based mail solutions, but with **very different philosophies**:
- **Mailcow:** "Everything included" (full control, more features)
- **Mailu:** "Simplified stack" (easier to understand, less customization)

---

### Admin Interface Comparison

#### Mailcow Admin Interface
**Features:**
- ✅ Modern web UI (responsive, mobile-friendly)
- ✅ Dashboard with statistics
- ✅ Domain management (add/edit/delete)
- ✅ Mailbox management (create/edit/delete/quotas)
- ✅ Alias management (catch-all, list aliases)
- ✅ User/admin management (multiple admin accounts)
- ✅ Log viewer (mail, authentication, service logs)
- ✅ Antispam configuration (rspamd rules, spamassassin)
- ✅ SSL certificate management
- ✅ Backup/restore interface
- ✅ Real-time server statistics
- ✅ Two-factor authentication (2FA/TOTP)
- ✅ API documentation + testing interface
- ✅ Email forwarding rules
- ✅ Advanced filters/Sieve rules editor
- ✅ Quota visualization
- ✅ Failed login monitoring

**UI Quality:** Professional, polished, feature-rich

**Learning Curve:** Moderate (lots of options, but well-organized)

---

#### Mailu Admin Interface
**Features:**
- ✅ Simple web UI (minimal design)
- ✅ Basic dashboard
- ✅ Domain management (add/edit/delete)
- ✅ Mailbox management (create/edit/delete)
- ✅ Alias management (basic)
- ✅ Admin user management
- ✅ Basic settings
- ❌ No built-in log viewer
- ❌ No antispam configuration (rspamd not exposed)
- ❌ No SSL certificate management (auto via Let's Encrypt only)
- ❌ No backup/restore interface
- ❌ No real-time statistics
- ❌ Limited 2FA support
- ❌ No Sieve rules editor
- ❌ No email forwarding rules UI (manual config)
- ❌ No quota visualization

**UI Quality:** Minimal, clean, basic

**Learning Curve:** Very easy (5-10 minutes to learn)

---

### User Self-Service Portal

#### Mailcow User Portal
**What Users Can Do:**
- ✅ Change password
- ✅ Set auto-reply/vacation message
- ✅ Configure email forwarding addresses
- ✅ Manage Sieve filters (custom mail rules)
- ✅ Download SOGo Webmail access
- ✅ View quota usage
- ✅ View login history
- ✅ Enable 2FA/TOTP for their account
- ✅ Configure device passwords (app-specific passwords)
- ✅ Set custom email signatures
- ✅ Configure spam settings (whitelist/blacklist)
- ✅ View all connected devices/sessions

**Portal Quality:** Full-featured, professional

**User Complexity:** Moderate (users have lots of control)

---

#### Mailu User Portal
**What Users Can Do:**
- ✅ Change password
- ✅ Set auto-reply/vacation message
- ⚠️ Email forwarding (only admin can configure)
- ❌ No Sieve filter editor
- ❌ No device password management
- ❌ No 2FA setup
- ❌ No quota view
- ❌ No login history
- ❌ No session management

**Portal Quality:** Minimal, basic

**User Complexity:** Very simple (limited options, less support needed)

---

### Feature Comparison Table

| Feature | Mailcow | Mailu |
|---------|---------|-------|
| **Admin Interface** | ⭐⭐⭐⭐⭐ | ⭐⭐ |
| **User Portal** | ⭐⭐⭐⭐⭐ | ⭐⭐ |
| **Setup Complexity** | ⭐⭐⭐ | ⭐⭐ |
| **Configuration Customization** | ⭐⭐⭐⭐⭐ | ⭐ |
| **Postfix/Dovecot Access** | ✅ Full | ❌ Obfuscated |
| **Antispam Controls** | ✅ Advanced | ❌ Basic only |
| **Sieve/Filtering** | ✅ Full UI | ❌ Manual only |
| **Backup/Restore** | ✅ UI + API | ❌ Docker volume |
| **Statistics** | ✅ Detailed | ⚠️ Basic |
| **Certificate Management** | ✅ Full control | ✅ Auto only |
| **API** | ✅ Complete | ⚠️ Limited |
| **2FA Support** | ✅ Yes | ⚠️ Limited |
| **Webmail** | ✅ SOGo | ✅ Roundcube |
| **Resource Usage** | ~4GB RAM | ~2GB RAM |
| **Community Size** | Large | Small |
| **Professional Support** | Available | Community only |

---

### User Management Capabilities

#### Mailcow User Self-Service
```
User Login: https://your-server.com/user
    ├── Change Password (🔑)
    ├── Set Auto-Reply (✉️)
    ├── Email Forwarding (↪️)
    ├── Sieve Filters (🔧)
    │   ├── Create custom rules
    │   ├── Match on subject/sender
    │   ├── Folder organization
    │   └── Auto-delete spam
    ├── Security (🔒)
    │   ├── View login history
    │   ├── Enable 2FA/TOTP
    │   ├── App passwords
    │   └── Session management
    ├── Quota Info (📊)
    └── Account Preferences (⚙️)
```

**Example:** User can set rule: "If email from X, move to folder Y"

#### Mailu User Self-Service
```
User Login: https://your-server.com/user
    ├── Change Password (🔑)
    ├── Set Auto-Reply (✉️)
    └── Very Limited Options
```

**Example:** Users cannot set custom rules; they email you for help

---

### Real-World Impact for Your 40 Users

#### Scenario 1: User Requests Auto-Reply

**Mailcow:**
- User logs into portal
- Clicks "Auto-reply"
- Types message + date range
- Saves
- ✅ Done in 2 minutes, no admin involvement

**Mailu:**
- User emails you request
- You log into admin panel
- Edit user account
- Set auto-reply message
- User doesn't see it in UI
- ⚠️ Takes 15-30 minutes, requires admin

---

#### Scenario 2: User Sets Email Filter

**Mailcow:**
- User logs into portal
- Clicks "Sieve Filters"
- Creates rule: "Newsletter emails → Folder/Archive"
- ✅ Done in 5 minutes, no admin

**Mailu:**
- User cannot do this
- User emails admin request
- Admin must manually configure via CLI/config files
- ⚠️ Takes hours, requires admin expertise

---

#### Scenario 3: User Needs Custom Forwarding Rules

**Mailcow:**
- User logs in
- Sets up multiple forwarding addresses
- Can set conditions per filter
- ✅ Self-service, professional UX

**Mailu:**
- Admin-only feature
- Admin must edit configuration files
- User has no visibility
- ⚠️ Admin-heavy workflow

---

### Administrative Burden Comparison

#### Mailcow Support Load (40 users)
```
Monthly requests:
  - Password resets: 5-10 (users forget to reset themselves)
  - Auto-reply setup: 2-3 (can do themselves but ask)
  - Forwarding changes: 1-2 (some prefer not to self-serve)
  - Filter help: 0-1 (mostly self-service)
  - Total admin work: 2-3 hours/month
```

#### Mailu Support Load (40 users)
```
Monthly requests:
  - Password resets: 5-10 (same)
  - Auto-reply setup: 15-20 (admin-only, users ask)
  - Forwarding changes: 10-15 (admin-only)
  - Filter help: 20-30 (not possible via UI)
  - Quota increases: 10-15 (admin-only)
  - Total admin work: 15-20 hours/month
```

**Impact:** Mailu creates ~5-10x more support requests for your scale

---

### Backend Configuration Access

#### Mailcow: Configuration Flexibility
```
✅ Can customize:
  - Postfix parameters (mail routing, relay settings)
  - Dovecot settings (IMAP/POP3 tuning)
  - Rspamd rules (spam filtering)
  - SSL certificate handling
  - Backup rotation
  - Log levels
  - Rate limiting
  - Virtual transport maps
  - Access policies
  
Access Method:
  - Via web UI for common settings
  - Direct file editing for advanced
  - Docker volumes accessible
  - CLI tools available
```

#### Mailu: Configuration Locked
```
❌ Cannot easily customize:
  - Postfix is in Docker, configs obfuscated
  - Dovecot settings fixed in image
  - Rspamd uses defaults (no UI to change)
  - Must rebuild Docker image for changes
  - Limited configuration flexibility
  
Access Method:
  - Environment variables only
  - Would require Docker image rebuild
  - Limited CLI tools
  - Source code diving required
```

**Real Example:** If you need to whitelist a specific IP for relay:
- **Mailcow:** 5 minutes in web UI or config file
- **Mailu:** 30+ minutes rebuilding Docker image

---

### Antispam Capabilities Comparison

#### Mailcow Antispam
```
✅ Available Controls:
  - Rspamd web UI (configure rules)
  - SpamAssassin (Bayes training)
  - ClamAV (antivirus)
  - Fail2ban (bruteforce protection)
  - Rate limiting
  - DKIM/SPF/DMARC enforcement
  - Custom rules per domain
  - User-level whitelist/blacklist

UI: Full control via web interface
Time to adjust: 2-5 minutes per rule
```

#### Mailu Antispam
```
✅ Available:
  - Rspamd (running)
  - ClamAV (running)
  - SpamAssassin (running)

❌ BUT:
  - No UI to configure rules
  - Cannot adjust thresholds
  - Cannot add custom rules
  - Cannot view rspamd statistics
  - Must edit source code to change
  
UI: None (black box)
Time to adjust: 30+ minutes (rebuild image)
```

---

### For Your Use Case: Should You Use Mailu Instead?

#### When Mailu Makes Sense:
```
✅ Choose Mailu if:
  - You prefer simplicity over features
  - Your users are non-technical
  - You don't mind handling all user requests
  - You have extra admin time (15-20 hrs/month)
  - You never need advanced customization
  - You like "set and forget" approach
  - You prefer smaller resource footprint
```

#### When Mailcow Makes Sense:
```
✅ Choose Mailcow if:
  - You want to minimize support burden
  - You want users self-service options
  - You value flexibility/customization
  - You have limited admin time
  - You want professional-grade features
  - You want full control over configs
  - You plan to grow beyond 100 users
```

---

### Side-by-Side: Same Task

**Task: "User needs to forward all emails to another address"**

**Mailcow:**
```
1. User logs in: https://mailserver/user
2. Clicks: Account Settings > Forwarding
3. Enters target address + save
4. ✅ Done (1 minute, no admin involvement)
```

**Mailu:**
```
1. User emails admin: "Please set up forwarding"
2. Admin logs in: https://mailserver/admin
3. Finds user account
4. Edits user
5. Sets forwarding address
6. Saves + notifies user
7. ⚠️ Done (15 minutes, admin involvement)
```

---

### Recommendation for Your 40-User Setup

**⭐ Choose MAILCOW because:**

1. **User Experience:** Users can handle their own password, auto-reply, filters
2. **Admin Burden:** Dramatically fewer support requests (2-3 hrs/month vs 15-20 hrs)
3. **Professional:** Better for B2B clients who expect self-service
4. **Future-Proof:** Scales to 200+ users without redesign
5. **Customization:** When you need to tweak antispam, you can
6. **Control:** Full access to Postfix/Dovecot for advanced needs
7. **Cost:** Same price (both free), so no downside
8. **Community:** Larger community means better documentation + help

**⭐ Only choose MAILU if:**
- You're hosting for family/close friends (non-technical users)
- You have significant extra admin time
- Simplicity is your top priority
- You're OK with "admin does everything" model

---

### Resource Comparison

| Aspect | Mailcow | Mailu |
|--------|---------|-------|
| **Minimum RAM** | 4GB | 2GB |
| **Disk Space** | 100GB (with mail) | 50GB (with mail) |
| **CPU** | 2 cores | 1 core |
| **Container Count** | 12 containers | 9 containers |
| **Startup Time** | ~60 seconds | ~40 seconds |
| **Memory per User** | ~100MB | ~50MB |

**For 40 users:** Either solution is fine resource-wise. Choose based on features/UX, not resources.

---

### Migration Path Implications

**If you choose Mailcow:**
- From current Postfix/Dovecot: Easy (familiar tools)
- From Mailu later: Easy (both Docker)

**If you choose Mailu:**
- From current Postfix/Dovecot: Easy
- From Mailu to Mailcow later: Easy (but more work during migration)

**Recommendation:** Start with Mailcow so you don't need to migrate later.

---

**For 40 users with simple billing:**

---

## Your Specific Migration Plan: Mungo → Jerry (Mailcow)

### Current Setup
```
Current Server: mungo.magiiic.com
  - Postfix/Dovecot/SpamAssassin
  - 50 domains
  - 40 mailboxes + ~300 aliases
  
New Server: jerry.magiiic.com (fresh Debian)
  - Will run Mailcow
  - Clean install
  
Strategy:
  PHASE 1 TODAY: Deploy Mailcow + test oli.re (3-4 hours)
  PHASE 2 WEEK 1: Test van-helden.net (3-5 days)
  PHASE 3 WEEK 2: Full 50-domain cutover + parallel operation (2-4 weeks)
```

### Documentation Structure

This migration is broken into **three focused documents**:

1. **mailcow_quick_installation.md** ← START HERE
   - Deploy Mailcow on jerry today (few hours)
   - Quick test with oli.re domain
   - Validation checklist

2. **mailcow_van_helden_migration.md** ← AFTER PHASE 1 SUCCEEDS
   - Export van-helden.net from mungo
   - Import to jerry
   - Comprehensive testing (3-5 days)
   - Rollback plan

3. **mailcow_full_50domain_migration.md** ← AFTER PHASE 2 SUCCEEDS
   - Export all 50 domains + 40 mailboxes + 300 aliases
   - Simultaneous DNS cutover (all at once)
   - Parallel operation 2-4 weeks
   - Decommission mungo

---

## Phase 1: Mailcow Installation & Test Domain (oli.re)

### Step 1: Prepare jerry.magiiic.com

**Prerequisites:**
```bash
# On jerry (fresh Debian)
sudo apt-get update
sudo apt-get install -y docker.io docker-compose git curl

# Add user to docker group
sudo usermod -aG docker $(whoami)
# Log out and back in to apply group changes
```

**Network Setup:**
```bash
# Ensure jerry has static IP and DNS configured
# Jerry needs to be accessible from internet:
#   - DNS: jerry.magiiic.com points to jerry's IP
#   - Ports: 25 (SMTP), 143/993 (IMAP), 110/995 (POP3), 80/443 (HTTP/HTTPS)
```

### Step 2: Deploy Mailcow on Jerry

```bash
# Clone mailcow repository
cd /opt
sudo git clone https://github.com/mailcow/mailcow-dockerized
cd mailcow-dockerized

# Generate configuration
sudo ./generate_config.sh
# When prompted:
#   FQDN: jerry.magiiic.com
#   Time zone: Your timezone
```

**Edit mailcow configuration:**
```bash
# Edit .env file
sudo nano .env

# Important settings:
# - MAILCOW_HOSTNAME=jerry.magiiic.com
# - TZ=Europe/Brussels (or your timezone)
# - SKIP_CLAMD=n (keep antivirus)
# - SKIP_SOLR=y (save resources for 40 users)
```

**Start Mailcow:**
```bash
# Pull images and start services
sudo docker-compose up -d

# Wait for services to start (2-5 minutes)
sudo docker-compose ps
# All containers should show "Up"

# Access web UI
# https://jerry.magiiic.com/admin
# Default credentials in logs:
sudo docker-compose logs | grep -i "admin\|password"
# Change password on first login
```

### Step 3: Configure Test Domain (oli.re)

**Add Domain in Mailcow UI:**
```
Login: https://jerry.magiiic.com/admin
1. Mailbox > Domains
2. Click "Add Domain"
3. Enter: oli.re
4. Max mailboxes: 10
5. Quota: 50GB
6. Save
```

**DNS Configuration for oli.re:**
```
You need to update oli.re DNS records to point to jerry.magiiic.com:

MX Record:
  Priority: 10
  Value: jerry.magiiic.com

A Record (if jerry is primary):
  Name: mail
  Value: jerry's IP address

SPF Record (TXT):
  "v=spf1 ip4:jerry-ip -all"

DKIM: Generated automatically by mailcow
  - View in: Mailbox > Domains > oli.re > DKIM
  - Add to DNS as TXT record

DMARC: Optional but recommended
  TXT record: "v=DMARC1; p=quarantine"
```

### Step 4: Test Domain (oli.re) - Basic Testing

**Create test mailbox:**
```
1. Mailbox > Mailboxes
2. Add mailbox: test@oli.re
3. Password: strong_password
4. Quota: 5GB
5. Save
```

**Test 1: Receive Mail**
```bash
# From any external email provider, send test mail to test@oli.re
# Verify in mailcow logs:
sudo docker-compose logs postfix | tail -20
# Should see: "delivered to external LMTP"
```

**Test 2: Access Webmail**
```
1. Go to: https://jerry.magiiic.com
2. Login: test@oli.re / password
3. Should see SOGo webmail interface
4. Can receive/send test emails
```

**Test 3: IMAP/POP3 Access**
```bash
# Test IMAP:
telnet jerry.magiiic.com 143
# Should connect and respond with IMAP banner

# Or use mail client:
# - Server: jerry.magiiic.com
# - Username: test@oli.re
# - Password: (your password)
# - IMAP Port: 993 (SSL)
# - SMTP Port: 587 (TLS)

# Test should show emails received
```

**Test 4: Send Mail**
```bash
# From webmail or IMAP client, send test email to external address
# Verify delivery (check spam folder)
# Check SPF/DKIM/DMARC status at: https://mxtoolbox.com/

# Check mail logs in mailcow:
sudo docker-compose logs postfix | grep "sent"
```

**Test 5: Antispam**
```bash
# Send test spam to test@oli.re
# Forward tests to: https://www.spamhaus.org/query/ip/jerry-ip

# In mailcow UI:
# - Mailbox > Domains > oli.re > view statistics
# Should see rspamd statistics
```

**Validation Checklist:**
```
Phase 1 Success when:
✅ Mailbox created in mailcow
✅ Can receive external mail
✅ Can access webmail
✅ IMAP/POP3 clients can connect
✅ Can send mail to external addresses
✅ SPF/DKIM records properly published
✅ No mail delivery issues in logs
✅ Antispam filtering working
```

---

## Phase 2: Personal Domain Migration (van-helden.net)

### Step 1: Export Data from Mungo (Current Server)

**Export mailboxes and mail from mungo:**
```bash
# On mungo server, export mail data for van-helden.net

# Export users list:
sudo postconf -e "virtual_mailbox_maps = mysql:/etc/postfix/mysql-virtual-mailbox-maps.cf"
sudo postmap -q -q "@van-helden.net" /etc/postfix/virtual

# Or query Dovecot directly if available:
# List of files: /home/vmail/van-helden.net/*/Maildir

# Export via doveadm (if available):
sudo doveadm backup -u '*' mdbox:~/van-helden-backup/ 2>/dev/null
# Or use custom script to tar the mailboxes:
sudo tar -czf /home/magic/van-helden.net-mail.tar.gz /home/vmail/van-helden.net/
```

**Export user/password information:**
```bash
# Check Postfix virtual file:
cat /home/magic/workspace/mungo/etc/postfix/virtual | grep "van-helden.net"

# Check if using SQL backend:
grep "van-helden.net" /etc/postfix/mysql-virtual-mailbox-maps.cf
# If so, export MySQL:
sudo mysql -u postfix -p -e "SELECT * FROM virtual_users WHERE domain='van-helden.net';"
```

**Prepare CSV for import to Mailcow:**
```
Format needed for mailcow import:
domain,local,password,name,quota,active

Example:
van-helden.net,user1,password123,User One,1000000000,1
van-helden.net,user2,password456,User Two,2000000000,1
```

### Step 2: Create Domain & Mailboxes in Mailcow

**Add domain:**
```
Mailcow Admin UI:
1. Mailbox > Domains
2. Add Domain: van-helden.net
3. Max mailboxes: 10
4. Quota: 200GB (total)
5. Save
```

**Import mailboxes:**
```
Via UI (easier):
1. Mailbox > Mailboxes
2. "Import from CSV" button
3. Upload CSV file
4. Mailcow validates and imports

Via API (if you prefer):
POST /api/v1/add/mailbox
{
  "domain": "van-helden.net",
  "local_part": "user1",
  "password": "password123",
  "name": "User One"
}
```

**Set up aliases:**
```bash
# If using catch-all or specific aliases:
mungo aliases → Extract from postfix/virtual file:

cat /home/magic/workspace/mungo/etc/postfix/virtual | grep "van-helden.net"
# Should show format like:
# webmaster@van-helden.net user1@van-helden.net

# Import each to Mailcow UI:
# Mailbox > Aliases > Add Alias
```

### Step 3: Migrate Mail Data

**Option A: Via IMAP Sync (Recommended - Non-destructive)**
```bash
# Install imapsync on jerry:
sudo apt-get install imapsync

# Sync each user's mail from mungo to jerry:
imapsync \
  --host1 mungo.magiiic.com --user1 user1@van-helden.net --password1 "pass123" \
  --host2 jerry.magiiic.com --user2 user1@van-helden.net --password2 "new_pass123" \
  --all \
  --skipheader \
  --nosyncacls

# Run for each user:
# user1, user2, etc.
```

**Option B: Direct Maildir Copy (Faster but needs planning)**
```bash
# On mungo, copy maildir to temporary location:
sudo tar -czf /tmp/van-helden.net-mail.tar.gz /home/vmail/van-helden.net/

# Copy to jerry:
scp /tmp/van-helden.net-mail.tar.gz jerry:/tmp/

# On jerry, extract to mailcow structure:
# Mailcow stores mail in: /var/lib/docker/volumes/mailcow-dockerized_vmail-vol-1/_data/

# Extract and fix permissions:
sudo tar -xzf /tmp/van-helden.net-mail.tar.gz -C /tmp
sudo chown -R 5000:5000 /tmp/van-helden.net-mail
sudo mv /tmp/van-helden.net-mail/* /var/lib/docker/volumes/mailcow-dockerized_vmail-vol-1/_data/van-helden.net/

# Restart dovecot container:
sudo docker-compose restart dovecot
```

### Step 4: DNS Configuration for van-helden.net

**Before making changes (both servers active):**
```bash
# Keep mungo MX record active until Jerry is tested

# Add jerry as secondary MX:
MX Priority 10: jerry.magiiic.com (new)
MX Priority 20: mungo.magiiic.com (current)

# Update DKIM/SPF to include jerry:
SPF: "v=spf1 ip4:mungo-ip ip4:jerry-ip -all"

# DKIM: Create new key in mailcow for jerry:
# View in mailcow UI: Mailbox > Domains > van-helden.net > DKIM
# Add to DNS as additional TXT record

Wait 24 hours for DNS propagation
```

### Step 5: Testing van-helden.net on Jerry

**Test access:**
```
1. Create test mailbox: test@van-helden.net
2. Send email to it from external address
3. Access via:
   - Webmail: https://jerry.magiiic.com
   - IMAP: jerry.magiiic.com:993
   - POP3: jerry.magiiic.com:995
4. Verify all migrated mail appears
5. Test auto-reply, filters, forwarding
```

**Test for several days:**
```
✅ Extensive testing (3-5 days):
   - Check all mailboxes
   - Verify no mail loss
   - Test IMAP client (Thunderbird, Outlook, etc)
   - Test mobile access
   - Check spam filtering accuracy
   - Monitor server logs for errors
```

**Validation Checklist:**
```
Phase 2 Success when:
✅ All mailboxes created in mailcow
✅ All mail migrated successfully
✅ Can access all mail via IMAP/POP3/Webmail
✅ Auto-replies working
✅ Filters working
✅ Forwarding working
✅ No errors in logs
✅ Performance acceptable
✅ You're confident in the system
```

---

## Phase 3: Full Migration (All 50 Domains Simultaneously)

### Why Simultaneous Cutover?

**Your situation:**
```
✓ Some customers use: mail.their.domain (their own DNS)
✓ Some use: mail.magiiic.com (shared infrastructure)
✓ Some use: other aliases
✓ You have 50 domains total

Problem with phased approach:
❌ Different customers would be on different servers
❌ Confusing which domain is where
❌ Risk of old/new server desynchronization
❌ Mail could arrive on wrong server

Solution: Simultaneous cutover
✅ All domains switch at once (within 1 hour)
✅ No confusion about which server is current
✅ No need to tell each customer "switch now"
✅ Parallel run for safety (both servers active 2-4 weeks)
```

### Step 1: Export All Data from Mungo

**Export all domains:**
```bash
# On mungo, create complete export

# 1. Export user database:
sudo mysql -u postfix -p -e "SELECT * FROM virtual_users;" > /tmp/all_users.sql

# 2. Export aliases:
sudo mysql -u postfix -p -e "SELECT * FROM virtual_aliases;" > /tmp/all_aliases.sql

# 3. Export all mail:
sudo tar -czf /tmp/all-mail-data.tar.gz /home/vmail/
# This could be 100GB+ - consider rsync instead

# 4. Or use rsync (better for large data):
rsync -avz --delete /home/vmail/ jerry:/backup/vmail-from-mungo/
```

### Step 2: Import All Data to Jerry

**Create all domains and mailboxes in Mailcow:**
```bash
# Script to import via Mailcow API:

#!/bin/bash
API_KEY="your_mailcow_api_key"
BASE_URL="https://jerry.magiiic.com/api/v1"

# From your SQL export, create domains and users:

# Read all_users.sql and for each:
while IFS= read -r domain user password name; do
    # Create domain if not exists
    curl -X POST $BASE_URL/add/domain \
      -H "X-API-Key: $API_KEY" \
      -d "{\"domain\": \"$domain\"}"
    
    # Add mailbox
    curl -X POST $BASE_URL/add/mailbox \
      -H "X-API-Key: $API_KEY" \
      -d "{\"domain\": \"$domain\", \"local_part\": \"$user\", \"password\": \"$password\"}"
done < all_users.sql

# Add aliases similarly
while IFS= read -r source destination; do
    curl -X POST $BASE_URL/add/alias \
      -H "X-API-Key: $API_KEY" \
      -d "{\"address\": \"$source\", \"goto\": \"$destination\"}"
done < all_aliases.sql
```

### Step 3: Migrate Mail Data

**For all 50 domains:**
```bash
# Use rsync for large data (preferred):
rsync -avz --delete mungo:/home/vmail/ jerry:/backup/complete-migration/

# Once verified, copy to mailcow volume:
sudo cp -r /backup/complete-migration/* \
  /var/lib/docker/volumes/mailcow-dockerized_vmail-vol-1/_data/

# Fix permissions:
sudo chown -R 5000:5000 /var/lib/docker/volumes/mailcow-dockerized_vmail-vol-1/_data/

# Restart dovecot:
sudo docker-compose restart dovecot
```

### Step 4: Simultaneous DNS Cutover

**Preparation (all pre-planned):**
```bash
# For each of your 50 domains, prepare DNS changes:
# Domains with mail.magiiic.com pointing to mungo:
# - Update mail.magiiic.com A record to point to jerry's IP
# - Update MX to jerry

# Domains with mail.their-domain:
# - Update mail.their-domain.com A record to point to jerry's IP
# - Update MX records to jerry

# Create a spreadsheet with all changes

# Send email to customers using mail.their-domain:
# "Our mail server is moving on [DATE] at [TIME]"
# "No action required - it's automatic"
# "May see brief unavailability (2-5 minutes)"
```

**During cutover window (off-peak time recommended):**
```bash
# At your scheduled time (e.g., Sunday 2am):

# 1. On jerry, verify all services are running:
docker-compose ps
# All containers should be Up

# 2. Update mail.magiiic.com DNS A record to jerry's IP
#    TTL to 300 for quick propagation

# 3. Update all MX records for all 50 domains to jerry

# 4. Wait 30 minutes for DNS to propagate

# 5. Monitor logs:
docker-compose logs -f postfix | grep "message delivered"

# 6. Monitor for errors:
docker-compose logs -f dovecot | grep -i error

# 7. Test with external service:
# - Send test emails to all major domains
# - Check they arrive at jerry (not mungo)
```

### Step 5: Parallel Operation (2-4 Weeks)

**Keep both systems active:**
```
During parallel period:
├── mungo: Still receives some mail (backup MX)
├── jerry: Primary receiver (active MX priority 10)
├── Both: Maintain current configuration
├── Monitoring:
│   ├── Check mungo logs daily
│   │   └── Should show minimal mail (just backup MX traffic)
│   ├── Check jerry logs daily
│   │   └── Should show all legitimate traffic
│   ├── Spot-check users
│   │   └── Ask 2-3 customers: "Everything OK?"
│   └── Monitor storage/performance
│       └── Both servers should be stable
└── If problems detected:
    └── Can quickly switch back (DNS change)
```

### Step 6: Final Cutover & Decommission

**After 2-4 weeks of successful operation:**
```bash
# 1. Verify no mail is arriving at mungo (check logs):
sudo postfix status
# Should show minimal activity

# 2. Remove mungo as backup MX (reduce MX priority or remove):
#    Change MX records to only list jerry
#    Or remove mungo MX entirely

# 3. Archive mungo data for safety:
sudo tar -czf /archive/mungo-mail-backup-$(date +%Y%m%d).tar.gz /home/vmail/
sudo tar -czf /archive/mungo-config-$(date +%Y%m%d).tar.gz /etc/postfix /etc/dovecot

# 4. Keep mungo running as backup for 1 month (in case issues found)
#    But all production traffic now on jerry

# 5. After 1 month stable operation:
#    - Power down mungo
#    - Keep backups archived
#    - Deallocate resources (RAM, CPU, disk)
```

---

## Critical Configuration Files to Extract from Mungo

### Before starting, gather current config:

```bash
# Virtual domains (if using file-based):
cat /home/magic/workspace/mungo/etc/postfix/virtual

# Virtual alias DB:
cat /home/magic/workspace/mungo/etc/postfix/virtual.d/*

# Main Postfix config:
cat /home/magic/workspace/mungo/etc/postfix/main.cf

# Dovecot config:
cat /home/magic/workspace/mungo/etc/dovecot/dovecot.conf

# Check if using MySQL backend:
ls -la /home/magic/workspace/mungo/etc/postfix/ | grep mysql

# SPF/DKIM/DMARC records:
dig -t TXT your-domain.com
```

**Use this to verify all aliases/users are migrated correctly**

---

## Testing Checklist by Phase

### Phase 1 (oli.re test domain):
```
✅ Mailcow deployed on jerry
✅ Domain created in mailcow
✅ Test mailbox created
✅ Can receive external mail
✅ Can access webmail
✅ IMAP client connects (read mail)
✅ SMTP client sends mail
✅ SPF/DKIM records validated
✅ No errors in logs
✅ Antispam working (test with samples)
```

### Phase 2 (van-helden.net personal):
```
✅ Domain created in mailcow
✅ All mailboxes migrated
✅ All mail data migrated
✅ DNS updated (secondary MX)
✅ All users can access webmail
✅ All users can access IMAP
✅ All users can send emails
✅ Filters/auto-reply working
✅ No mail loss detected
✅ Performance acceptable
✅ Tested for 3-5 days
✅ Zero issues reported
```

### Phase 3 (all 50 domains):
```
✅ All domains in mailcow
✅ All mailboxes created
✅ All mail data migrated
✅ All DNS updated simultaneously
✅ Cutover completed successfully
✅ No delivery failures
✅ Both systems stable during parallel operation
✅ After 2-4 weeks: mungo removed from MX
✅ After 1 month: mungo powered down
✅ All backups archived
```

---

## Rollback Plan (If Issues Occur)

**If problems detected at any phase:**

```
Phase 1 Issue (oli.re):
  → Delete oli.re from mailcow
  → Keep mungo unchanged
  → Troubleshoot jerry (can take your time)
  → Never needed to tell oli.re users anything

Phase 2 Issue (van-helden.net):
  → Keep van-helden.net MX pointing to mungo (priority 10)
  → Users continue from mungo without change
  → Re-migrate data, try again next week
  → Minimal impact (only your domain)

Phase 3 Issue (all domains):
  → Change DNS MX priority (mungo back to 10, jerry to 20)
  → DNS propagates within 1 hour
  → Mail routes back to mungo
  → Investigate issues on jerry
  → Try cutover again after fixes
  → Users might experience 2-5 min delays but no data loss
```

---

## Timeline & Resource Plan

```
Week 1:
  Mon: Deploy mailcow on jerry (4 hours setup)
  Tue: Configure oli.re, basic testing (2 hours)
  Wed: Validate all tests pass (1 hour)
  Thu-Fri: Stabilize, prepare Phase 2

Week 2:
  Mon: Export van-helden.net from mungo (1 hour)
  Tue: Import to jerry, migrate mail (3 hours)
  Wed: Intensive testing (4 hours)
  Thu-Fri: Continue testing, prepare Phase 3

Week 3:
  Mon: Final data export from mungo (2 hours)
  Tue: Import all 50 domains to jerry (4 hours)
  Tue PM: Cutover DNS (1 hour)
  Wed-Fri: Monitor both systems (1-2 hours/day)

Week 4-7 (Parallel Operation):
  - Daily log checks (15 min/day)
  - Spot-check with customers (weekly)
  - Backup monitoring (weekly)

Week 8:
  - Remove mungo from MX
  - Archive data
  - Power down mungo

Total Time: ~50 hours active work spread over 8 weeks
Total Downtime: ~1 hour (during DNS cutover)
Risk Level: Low (parallel operation safety net)
```

---

## Success Indicators

**Migration is successful when:**
```
✅ All 50 domains are on jerry.magiiic.com
✅ All 40 mailboxes working
✅ All ~300 aliases working
✅ All mail is being delivered correctly
✅ No users reporting issues
✅ Antispam is working better than before
✅ Performance is stable
✅ Backups are in place
✅ mungo successfully powered down
✅ No need to access old server
```



**Stage 2 (If growth to 100+ users):**
```
✅ SEMI-AUTOMATED APPROACH
- Keep mailcow for mail
- Add simple Python API script
- Auto-sync users monthly
- Auto-generate invoices
- Time: ~30 min/month
- Cost: $0 (plus hosting)
- Can scale to ~500 users
```

**Stage 3 (If growth to 500+ users):**
```
✅ PROFESSIONAL APPROACH
- Replace mailcow with Directadmin
- Full billing integration
- Automated everything
- Time: ~0 hrs/month
- Cost: $50-100/month + hosting
- Can scale to 10k+ users
```

---

### Final Answer: Is Mailcow Billable-Integrable?

| Question | Answer |
|----------|--------|
| Has built-in billing? | **No** |
| Can integrate with external billing? | **Yes, via API** |
| Easy to integrate? | **Depends on your system** |
| Works with WHMCS? | **Yes** |
| Works with Directadmin? | **Sort of** (parallel deployment) |
| Supports metered billing? | **Partially** (basic stats only) |
| Good for fixed-rate plans? | **Excellent** |
| Good for usage-based pricing? | **Poor** (no detailed metering) |

**Practical for your 40-user scenario:** ✅ **YES** - Just use alongside any invoicing software.



