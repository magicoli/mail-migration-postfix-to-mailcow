# IMAP Flag Translation: Apple Mail ($MailFlagBit*) → Thunderbird keywords

Date: 2025-11-17  
Author: migration engineer

## Goal (one line)
Provide a server-side mapping so Apple Mail's proprietary color flags (exposed as `$MailFlagBit0..2`) are translated into IMAP keywords that Thunderbird understands (for example `tb/blue`), allowing a shared, server-side visible tag system across different clients.

## Assumptions
- Mailcow (Dovecot + Pigeonhole) is the mail server in use.
- Clients use IMAP (not POP).
- Apple Mail stores colored flags using 3 proprietary bits often visible as keywords like `$MailFlagBit0`, `$MailFlagBit1`, `$MailFlagBit2`.
- Thunderbird uses IMAP keywords (tags) and will display keywords written to the server.
- You want minimal change to users' workflows; mapping should be transparent.

## High-level strategies
1. Sieve (Pigeonhole) rule at delivery time
   - Best when pigeonhole supports testing on message keywords/flags and supports `imap4flags` or equivalent.
   - Pros: immediate, no cron, works for new messages.
   - Cons: depends on Sieve extensions; may not detect flags changed after delivery.

2. Server-side post-processing script using `doveadm` (cron or systemd timer)
   - Scans mailboxes for Apple flag keywords and adds corresponding Thunderbird keywords.
   - Pros: flexible, can operate on history and newly changed flags.
   - Cons: introduces some latency (depends on schedule), requires a system account and permissions.

3. Hybrid
   - Use Sieve for delivery-time mapping and a periodic `doveadm` job to catch missed or retroactive changes and to handle removals.

## Recommended mapping example
Choose a clear convention and document it for the team. Example:
- `$MailFlagBit0` → `tb/blue`
- `$MailFlag1` -> `tb/green`
- `$MailFlag2` -> `tb/red`

For combinations, either:
- Add multiple keywords (e.g. `tb/blue` plus `tb/green`) or
- Create composite keywords (e.g. `tb/color/3`) — prefer separate keywords for simplicity.

## Important UX note
- Thunderbird will show `tb/*` keywords as tags.
- Apple Mail will not automatically show `tb/*` keywords as its colored flags. To reflect tags back into Apple Mail colors you must translate `tb/*` back to the `$MailFlagBit*` keywords on the server (reverse mapping). See "bidirectional sync" later.

---

## Verification checklist (before production)
- [ ] Confirm that `$MailFlagBit*` keywords exist on messages after changing colors in Apple Mail (use `doveadm fetch` / `doveadm search`).
- [ ] Check which Sieve extensions are available in your Mailcow deployment (`imap4flags`, `imapflags`, `variables`, etc.).
- [ ] Pick mapping convention and document it in a team README.
- [ ] Implement and test on a single mailbox before broad roll-out.
- [ ] Provide rollback: script/rule should be idempotent and able to remove `tb/*` keywords when Apple flags are removed.

---

## Example: Sieve pseudo-rule (delivery-time)
Note: Sieve capabilities vary. This is a conceptual example that must be adapted to your Sieve implementation and available extensions.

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

How to proceed:
- Replace `hasflag` / `addflag` with the exact function names your Pigeonhole supports (they vary).
- Test by delivering a message to a test account, marking colors in Apple Mail, and verifying keywords on the server.

---

## Example: `doveadm` post-processing script (cronable)
This script is conceptual — adapt paths, user lists, and options for your environment. It demonstrates searching for messages with an Apple flag keyword and adding a Thunderbird keyword.

```mail-migration-postfix-to-mailcow/imap-flag-translation.md#L321-420
#!/bin/sh
# PSEUDO-SCRIPT: apple-flag-to-tb-keyword.sh
# Requires doveadm available and permission to run searches for target mailboxes.
# Run as a system account with appropriate permissions (or sudo for doveadm).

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
- Run periodically (e.g. every minute for near real-time, or every 5m/15m to reduce load).
- Log actions and failures to a central log file.
- Ensure `doveadm` calls are tested on a dev instance and that the version of Dovecot supports `keyword add` and the `KEYWORD` search predicate.

---

## Bidirectional sync (Apple ↔ Thunderbird)
- Apple → Thunderbird:
  - Map `$MailFlagBit*` → `tb/*` via Sieve or `doveadm` script (covered above).
- Thunderbird → Apple:
  - When a Thunderbird tag (`tb/*`) is added or removed, Mail.app will not automatically convert it into `$MailFlagBit*`.
  - To reflect Thunderbird changes in Apple Mail, implement a reverse translation:
    - Periodic script: find messages that have `tb/blue` and ensure `$MailFlagBit0` exists (use `doveadm keyword add` with Apple keyword names).
    - Also handle removal: when `tb/blue` is removed, remove `$MailFlagBit0`.
  - Reverse mapping is required only if you want color changes made in Thunderbird to appear as Apple Mail colors.

Caveat: Apple Mail’s color flags are a proprietary 3-bit scheme. When you set color on a Mac, the server may show `$MailFlagBit*`. Reverse-writing those bits works when the server accepts those keywords; test carefully.

---

## Testing steps (practical)
1. Pick a test mailbox (do not use production mailboxes).
2. On Mac with Apple Mail:
   - Apply a colored flag to a test message.
3. On the server (or via an admin shell), run:
   - `doveadm fetch -u user flags mailbox INBOX all` or `doveadm search -u user mailbox INBOX KEYWORD "$MailFlagBit0"` to confirm presence of Apple keyword.
4. Run your Sieve rule or run the `doveadm` script manually and check:
   - `doveadm search -u user mailbox INBOX KEYWORD "tb/blue"`
5. Open Thunderbird connected to the same account and confirm the tag appears.
6. Test removals and reverse mapping if desired.

---

## Limitations & risks
- Not all Sieve/Pigeonhole deployments expose `$MailFlagBit*` to Sieve tests — pre-check required.
- Adding/removing keywords in bulk has performance impact; test load.
- Incorrect mapping or bugs may create keyword duplication or stale keywords; scripts must be idempotent and include logging.
- Apple Mail UX: mapping TB keywords to Apple colors is not automatic; reverse mapping is necessary for full parity.
- Security: running `doveadm` scripts requires proper permissions; avoid running as root without controls.

---

## Action plan (recommended minimal rollout)
1. Verify visibility of `$MailFlagBit*` with `doveadm` on a test mailbox.
2. If visible via Sieve, implement Sieve rule for delivery-time mapping and test.
3. If not visible or if you need history processing, write the `doveadm` script and run it on a test mailbox.
4. Add a periodic job to reconcile changes and to implement reverse mapping if needed.
5. Document the keyword convention for the team and add a short note to onboarding docs.

---

If you want, I can provide:
- A ready-to-run `doveadm` script adapted to your Dovecot version (I will need the exact `doveadm search` output sample and version).
- The final Sieve script tuned to your Pigeonhole extensions (I will need the list of active Sieve extensions).
