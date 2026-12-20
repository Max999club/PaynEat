# Dev handoff

Current state of the Dev room (POS and ERP share one Dev room). Overwrite this file; do not append history.

_Last updated: 2026-12-20 (fork Max999club/PaynEat)_

## In progress

- Fork `Max999club/PaynEat`, one PR from `claude/project-thread-6gpcv9` waiting for the fork owner's review:
  real-shop installer (`deploy/shop/`, release `shop`, #103), hardening (#104), daily summary e-mail plus
  `Update PaynEat.cmd` / `Collect logs for support.cmd` and the kitchen smoke test in `shop-images.yml` (#105), dark mode (#106).
- Upstream POS work is still paused at the gate in `docs/DECISIONS.md` #99.

## Next step (fork)

1. After merge: check that `shop-images.yml` passes on `main` (the kitchen smoke test runs there) and release `shop` has new assets.
2. Print receipts and kitchen tickets from the server to a LAN ESC/POS printer, so the web app on Android tablets can print.
3. Hardening left from #104: per-branch socket rooms, longer minimum password, LAN HTTPS.
4. VAT shops: POS machine number (ภ.พ.06) on abbreviated tax invoices if the owner registers for it.

## Open questions

- Fork owner: which 80 mm ESC/POS receipt printer they buy (their TSC TDP-247 is a label printer).
- Fork owner: a Gmail account and app password for the daily summary go in the shop PC's `.env` (`deploy/shop/SHOP-INSTALL.md` step 8).

## Waiting on

- Fork owner: review and merge the PR, then run the one-line installer on the shop PC.
- Upstream items unchanged: lift the pause (#99), tag `community-baseline-2026-10`, merge #171.
