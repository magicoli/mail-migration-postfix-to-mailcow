# IMAP Flag Translation: Apple Mail ($MailFlagBit*) → Thunderbird keywords

Date: 2025-11-17  
Author: migration engineer

## Context & user preferences
- Source conversation: this memo was created from a support/engineering discussion to capture the agreed approach for mapping Apple Mail colored flags to Thunderbird-visible IMAP keywords.
- User preferences to preserve:
  - Documentation must be in English and shareable.
  - Do not change user workflows: mapping should be transparent and non-disruptive.
  - Keep solutions minimal and reversible; prefer non-destructive checks and a test-first rollout.

## Goal (one line)
Provide a server-side mapping so Apple Mail's proprietary color flags (exposed as `$MailFlagBit0..2`) are translated into IMAP keywords that Thunderbird understands (for example `tb/blue`), enabling a shared, server-side visible tag system across different clients.

## Assumptions
- Mailcow (Dovecot + Pigeonhole) is the mail server in use.
- Clients use IMAP (not POP).
- Apple Mail stores colored flags using 3 proprietary bits often visible as keywords like `$MailFlagBit0`, `$MailFlagBit1`, `$MailFlagBit2`.
- Thunderbird uses IMAP keywords (tags) and will display keywords written to the server.
- Minimal disruption: users keep using Apple Mail and Thunderbird standard features as today; mapping simply mirrors flags between representations.

## High-level strategies
1. Sieve (Pigeonhole) rule at delivery time
   - Best when pigeonhole supports testing on message keywords/flags and supports `imap4flags` or equivalent.
   - Pros: immediate at delivery, no cron required, low latency for new messages.
   - Cons: depends on Sieve extensions and may not detect flag changes made after delivery.

2. Server-side post-processing script using `doveadm` (cron or systemd timer)
   - Scans mailboxes for Apple flag keywords and adds corresponding Thunderbird keywords.
   - Pros: flexible, can handle history and flag changes after delivery.
   - Cons: introduces latency (schedule-dependent), needs a system account and controlled permissions.

3. Hybrid
   - Use Sieve for delivery-time mapping and a periodic `doveadm` job to catch missed or retroactive changes and to handle removals and reverse mapping.

## Recommended mapping example
Choose and document a clear convention. Example:
- `$MailFlagBit0` → `tb/blue`
- `$MailFlagBit1` → `tb/green`
- `$MailFlagBit2` → `tb/red`

For combinations:
- Add multiple keywords (e.g. `tb/blue` plus `tb/green`) — preferred for simplicity and visibility.
- Or use a composite keyword (e.g. `tb/color/3`) if you need compact state.

## Important UX note
- Thunderbird will show `tb/*` keywords as tags.
- Apple Mail will not automatically show `tb/*` keywords as its colored flags. To reflect tags back into Apple Mail colors you must translate `tb/*` back to the `$MailFlagBit*` keywords on the server (reverse mapping).
- To maintain two‑way parity, implement both directions (Apple → TB and TB → Apple). If only one direction is needed, pick Apple → TB first (simpler and usually sufficient).

---

## Verification checklist (before production)
- [ ] Confirm that `$MailFlagBit*` keywords exist on messages after changing colors in Apple Mail (use `doveadm fetch` / `doveadm search`).
- [ ] Check which Sieve extensions are available in your Mailcow deployment (`imap4flags`, `imapflags`, `variables`, etc.).
- [ ] Pick mapping convention and document it in the team README (use `tb/<color>` naming).
- [ ] Implement and test on a single mailbox before broad roll-out.
- [ ] Ensure idempotence and rollback: scripts/rules must not duplicate keywords and should remove `tb/*` when Apple flags are removed.
- [ ] Add logging and a dry-run mode for the first executions.

---

## Example: Sieve pseudo-rule (delivery-time)
Note: Sieve capabilities vary. This is conceptual and must be adapted to the live Pigeonhole/Sieve implementation and available extensions.

```mail-migration-postfix-to-mailcow/imap-flag-translation.md#L251-320
# PSEUDO-SIEVE (illustrative only)
# require the extensions your installation provides
require ["fileinto", "imap4flags", "variables"];

# If Sieve can test for keywords/flags, check for Apple flag keywords
if anyof (hasflag "$MailFlagBit0") {
  # add a server-side IMAP keyword that Thunderbird will read
  addflag "tb/blue";
}
if anyof (hasflag "$MailFlagBit1") {
  addflag "tb/green";
}
if anyof (hasflag "$MailFlagBit2") {
  addflag "tb/red";
}

# Ensure normal delivery continues
keep;
```

How to proceed with Sieve:
- Replace `hasflag` / `addflag` with the exact function names your Pigeonhole supports (these differ between installations).
- Test delivery to a single test mailbox and then read keywords on the server.

---

## Example: `doveadm` post-processing script (cronable)
This script is conceptual — adapt users, paths, and options for your environment. It demonstrates searching for messages with an Apple flag keyword and adding a Thunderbird keyword.

```mail-migration-postfix-to-mailcow/imap-flag-translation.md#L321-420
#!/bin/sh
# PSEUDO-SCRIPT: apple-flag-to-tb-keyword.sh
# Requires doveadm available and permission to run searches for target mailboxes.
# Run as a system account with appropriate permissions (or via sudo for doveadm).

MAILUSER="bob@example.com"           # example user (loop across users in production)
MAILBOX="INBOX"

# map Apple keywords to TB keywords
map_apple_to_tb() {
  apple_keyword="$1"    # e.g. $MailFlagBit0
  tb_keyword="$2"       # e.g. tb/blue

  # find messages (UIDs) with apple keyword in a mailbox
  uids=$(doveadm search -u "$MAILUSER" mailbox "$MAILBOX" KEYWORD "$apple_keyword")
  # doveadm search output is one UID per line; loop and add keyword
  for uid in $uids; do
    # Add TB keyword if not already present (doveadm keyword add is idempotent)
    doveadm keyword add -u "$MAILUSER" "$tb_keyword" mailbox "$MAILBOX" UID "$uid"
  done
}

# Example calls (repeat for the three Apple bits)
map_apple_to_tb '$MailFlagBit0' 'tb/blue'
map_apple_to_tb '$MailFlagBit1' 'tb/green'
map_apple_to_tb '$MailFlagBit2' 'tb/red'

# Optional: handle removal by searching messages that no longer have the Apple bit
# and removing the tb/* keyword accordingly (not shown).
```

Deployment notes:
- Run periodically (every minute for near real-time, or every 5m/15m to reduce load).
- Log actions and failures.
- Test on dev before production. Ensure Dovecot version supports `keyword add` and the `KEYWORD` search predicate.

---

## Bidirectional sync (Apple ↔ Thunderbird)
- Apple → Thunderbird:
  - Map `$MailFlagBit*` → `tb/*` via Sieve or `doveadm` script (as above).
- Thunderbird → Apple:
  - Thunderbird tags (`tb/*`) are IMAP keywords. Apple Mail does not map arbitrary keywords to color flags automatically.
  - To reflect Thunderbird changes into Apple Mail colors, implement a reverse translation:
    - Periodic script: find messages that have `tb/blue` and ensure `$MailFlagBit0` exists (use `doveadm keyword add` with Apple keyword names).
    - Handle removals: remove `$MailFlagBit0` when `tb/blue` is removed.
  - Reverse mapping is required only if you want color changes made in Thunderbird to show as Apple Mail colors.

Caveat: Apple Mail’s color flags are a proprietary 3-bit scheme. Writing those bits back to the server works when the server accepts the `$MailFlagBit*` keywords; test carefully.

---

## Testing steps (practical)
1. Pick a test mailbox; do not use production mailboxes.
2. On macOS with Apple Mail:
   - Apply a colored flag to a test message.
3. On the server/admin shell, run:
   - `doveadm fetch -u user flags mailbox INBOX all` or
   - `doveadm search -u user mailbox INBOX KEYWORD "$MailFlagBit0"`  
   to confirm presence of Apple keyword(s).
4. Run the Sieve rule (if delivery-time) or run the `doveadm` script manually and check:
   - `doveadm search -u user mailbox INBOX KEYWORD "tb/blue"`
5. Open Thunderbird connected to the same account and confirm the tag appears.
6. Test removals and reverse mapping flows if desired.

---

## Limitations & risks
- Not all Sieve/Pigeonhole deployments expose `$MailFlagBit*` to Sieve tests — pre-check required.
- Bulk keyword operations can affect performance; measure load first.
- Incorrect mapping may cause stale keywords; scripts must be idempotent and include logging and retention policies.
- Apple Mail UX: mapping TB keywords to Apple colors is not automatic; reverse mapping is needed for full parity.
- Security: running `doveadm` requires appropriate permissions; avoid unsafe execution contexts.

---

## Action plan (recommended minimal rollout)
1. Verify visibility of `$MailFlagBit*` with `doveadm` on a test mailbox.
2. If visible from Sieve, implement a delivery-time Sieve rule and test.
3. If not visible or history must be processed, implement the `doveadm` script and run it on the test mailbox.
4. Add a periodic reconciliation job and optionally implement reverse mapping for TB → Apple.
5. Document the keyword convention (e.g. `tb/<color>`) and add a short note to onboarding docs.

---

## Conversation notes to pick up later (metadata for the next engineer)
- The user confirmed they will not act now; they want the memo complete and shareable in English so anyone can pick up later.
- Key expectation: do not change user workflows; the mapping must be transparent.
- If asked later to implement, required inputs:
  - Sample output from `doveadm search -u <user> mailbox INBOX KEYWORD "$MailFlagBit0"` (to confirm keyword names).
  - Dovecot version and `doveadm` feature set.
  - Active Pigeonhole/Sieve extensions list (to decide Sieve vs doveadm).
- If implementing, prefer:
  - Test-first on a single mailbox.
  - Sieve mapping if possible; otherwise doveadm script + reconciliation.
  - Add logging, dry-run, and safe rollback steps.

---

To prepare the ready-to-run `doveadm` script or the final Sieve rule later, provide:
- a short sample of `doveadm search` output for a test mailbox after setting an Apple Mail color flag, and
- the server's Dovecot / Pigeonhole/Sieve extension list (or permission to check them).
