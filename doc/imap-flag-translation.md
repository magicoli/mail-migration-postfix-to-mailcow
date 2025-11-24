# Translating Apple Mail flags ($MailFlagBit*) to Thunderbird tags

**Title:** Apple Mail flags to Thunderbird tags translation  
**Date:** 2025-11-17  
**Author:** Technical memo

## Quick Summary

- **Objective:** Ensure that multi-bit colored flags used by Apple Mail (e.g., `$MailFlagBit0/$MailFlagBit1/$MailFlagBit2`) are translated into IMAP keywords readable by Thunderbird (e.g., `tb/blue`) so all users see shared server-side tagging.
- **Constraints:** Apple Mail stores colors in proprietary bits; Thunderbird uses IMAP keywords. Server-side mapping can be implemented, but Mail.app may not display arbitrary keywords as its native colors.

## Technical Context

- **Apple Mail:** Uses 3 flag bits (often exposed as keywords `$MailFlagBit0`, `$MailFlagBit1`, `$MailFlagBit2`) to create 7 possible colors. On non-Apple clients, these flags appear as a simple `\Flagged`.
- **Thunderbird:** Supports tags via IMAP keywords (e.g., `$Label1` or `tb/blue`) and displays them as labels/stars. Thunderbird reads and writes these keywords on the server if supported.
- **Dovecot / Mailcow:** Server-side flags/keywords are stored and can be manipulated via Sieve (pigeonhole) at delivery time or via admin tools (`doveadm`) in post-processing.

## Possible Strategies

### 1) Sieve (runtime at delivery) — ideal if necessary extensions exist
- Check for Sieve extensions (e.g., `imap4flags`, `imapflags`, `variables`) in Pigeonhole.
- **Advantage:** Immediate action at delivery, no latency, no cron.
- **Limitation:** Depends on ability to test/access proprietary `$MailFlagBit*` keywords from Sieve.

### 2) Periodic script (cron) using `doveadm` — robust and controllable
- List messages containing Apple keywords, translate and add Thunderbird keywords via `doveadm keyword add`.
- **Advantage:** Works even if Sieve cannot directly test certain keywords, can process historical data.
- **Limitation:** Latency depends on cron frequency.

### 3) Mix: Sieve for new traffic + script for historical catch-up

## Proposed Mapping (example)

- `$MailFlagBit0` → `tb/blue`
- `$MailFlagBit1` → `tb/green`
- `$MailFlagBit2` → `tb/red`
- Bit combinations → multiple keywords or composite keyword as preferred (e.g., `tb/blue+green` or `tb/color/3`)

## Pseudo-Sieve Procedure (concept — adapt according to extensions)

Steps:
1. Require necessary extensions (`imap4flags` or equivalent).
2. Test for presence of keywords `$MailFlagBit0..2`.
3. Add corresponding `tb/*` keywords.
4. Deliver message.

Illustrative pseudo-example (verify syntax/availability):
- Detect and add corresponding keyword:
  - if `$MailFlagBit0` present → addflag `tb/blue`
  - if `$MailFlagBit1` present → addflag `tb/green`
  - if `$MailFlagBit2` present → addflag `tb/red`

## Pseudo-doveadm Procedure (conceptual cron script)

Steps:
1. Search mailboxes for messages containing Apple keywords:
   - `doveadm search -u user mailbox INBOX KEYWORD "$MailFlagBit0"`
2. For each message found, execute:
   - `doveadm keyword add -u user tb/blue mailbox INBOX UID <uid>`
3. Repeat for each bit/mapping.

**Notes:** Exact commands and options depend on installed Dovecot/doveadm version.

## Pre-Deployment Verification Points

1. **Verify which keywords are actually stored and visible in Dovecot:**
   - Test by flagging a message via Mail.app and read keywords via `doveadm fetch` / `doveadm search`.

2. **Verify available Sieve extensions in Mailcow stack (pigeonhole):**
   - If `imap4flags` or `imapflags` is available, Sieve is the cleanest solution.

3. **Define keyword naming convention and document** (e.g., `tb/<color>`).

4. **Plan for rollback/idempotence** (don't duplicate keywords, plan for removal if user removes flag).

5. **Test on a test account first** before production deployment.

## UX Limitations

- **Thunderbird** will see the keywords and can display them as tags.
- **Mail.app** will not automatically convert `tb/*` keywords into Apple colors. If a user changes color in Mail.app, it modifies `$MailFlagBit*` — our mechanism (Sieve or script) must then translate these bits to Thunderbird keywords to propagate the change.
- **Bidirectional sync:** Plan for translation in both directions if needed (Apple → TB and TB → Apple). TB → Apple is more complex as Mail.app may not read arbitrary keywords to map to its colors; would need to add `$MailFlagBit*` server-side if we want Mail.app to display color set from Thunderbird.

## Recommended Actions (concrete)

1. **Verify:** For a test account, flag an address in Mail.app and list keywords via `doveadm fetch` / `doveadm search` to confirm presence of `$MailFlagBit*`.

2. **If visible:** Create minimal test Sieve that maps these bits to `tb/*` and deploy for this account.

3. **Otherwise (bits not testable):** Write a small `doveadm` script (cron) that:
   - Searches for messages with visible Apple keywords
   - Adds corresponding Thunderbird keywords
   - Maintains a log for verification

4. **Test flag removal/withdrawal** to ensure reverse translation works (remove TB keyword if Apple removes color).

5. **Document keyword convention** for the team.

## Pre-Activation Checklist Example

- [ ] Mapping choice (colors → keywords)
- [ ] Validate `$MailFlagBit*` visibility via `doveadm`
- [ ] Method choice (Sieve vs cron)
- [ ] Script/Sieve rule ready and tested on pilot account
- [ ] Rollback plan and monitoring (logs)

---

## Appendix: Default label/tag sets and mappings

### SOGo default mail labels
IMAP keyword → display name, color:
- `$label1` → ("Important", "#FF0000")
- `$label2` → ("Work", "#FF9900")
- `$label3` → ("Personal", "#009900")
- `$label4` → ("To Do", "#3333FF")
- `$label5` → ("Later", "#993399")
- `$forwarded` → ("Forwarded", "#B01FE3")
- `$mdnsent` → ("Return Receipt Sent", "#006600")

### Thunderbird default tags
IMAP keyword → display name, typical color:
- `$Label1` → "Important" (red)
- `$Label2` → "Work" (orange)
- `$Label3` → "Personal" (green)
- `$Label4` → "To Do" (blue)
- `$Label5` → "Later" (purple)

**Notes:**
- Thunderbird's "Star" corresponds to the standard IMAP flag `\Flagged` (not a tag/keyword).
- Thunderbird displays IMAP keywords as Tags when matching tag names are defined in Settings → Tags.

### Apple Mail colored flags
Display colors → IMAP representation:
- **Display colors:** Red, Orange, Yellow, Green, Blue, Purple, Grey.
- **IMAP representation:** Apple stores colors using proprietary IMAP keywords as bit combinations (e.g., `$MailFlagBit0`, `$MailFlagBit1`, `$MailFlagBit2`). The exact bit-to-color mapping is Apple-internal and may change; non-Apple clients typically only see a generic `\Flagged` without color unless a server-side mapping translates these bits into IMAP keywords.

### Cross-client mapping notes

- **Server-side plan:** Map Apple's `$MailFlagBit*` → shared IMAP keywords (e.g., `tb/blue`, `tb/green`, …) so SOGo and Thunderbird can display consistent tags; optionally implement reverse mapping if Thunderbird/SOGo tags should appear as Apple colored flags.
- **SOGo:** Stores tags as IMAP keywords and will surface them to other IMAP clients; define a small common vocabulary and reuse it across clients.