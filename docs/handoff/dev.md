# Dev handoff

Current state of the Dev room (POS and ERP share one Dev room). Overwrite this file; do not append history.

_Last updated: 2026-12-20 (fork Max999club/PaynEat)_

## In progress

- Fork `Max999club/PaynEat`: real-shop installer on Docker Desktop (`deploy/shop/`, release `shop`,
  `docs/DECISIONS.md` #103). PR from `claude/project-thread-6gpcv9` waits for the fork owner's review.
- Upstream POS work is still paused at the gate in `docs/DECISIONS.md` #99.

## Next step (fork)

1. Hardening from `docs/DECISIONS.md` #104 is in the same PR. Left: per-branch socket rooms, longer minimum password, LAN HTTPS.
2. Print receipts from the server to a LAN ESC/POS printer, so the web app on Android tablets can print.
3. Dark mode, and a daily sales summary (owner to choose: e-mail or in-app at closing).
4. VAT shops: POS machine number (ภ.พ.06) on abbreviated tax invoices if the owner registers for it.

## Open questions

- Fork owner: channel for the daily summary (e-mail or in-app).
- Fork owner: which 80 mm ESC/POS receipt printer they buy (their TSC TDP-247 is a label printer).

## Waiting on

- Fork owner: review and merge the installer PR, then run the one-line installer on the shop PC.
- Upstream items unchanged: lift the pause (#99), tag `community-baseline-2026-10`, merge #171.
