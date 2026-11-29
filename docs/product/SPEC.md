# SplitBill SPEC (working name; see GATES.md G0)

One-liner: scan a restaurant receipt, tap who ate what, get each person's exact share (couples as one unit) and a QR to pay, synced with the group.
Target user: friend groups in Vietnam first (VND, VN receipts, VietQR), expats and travelers second.
Sources: scope.md (v1 scope), research.md (competitor gaps).

## Screen inventory (one job each)
1. Onboarding (3 pages): promise, scan demo, no login wall.
2. Groups list: groups + net balance per group; empty state with CTA.
3. Group detail: members/households, expenses feed, balances, settle button.
4. Create/Edit group: name, emoji/cover, currency, members, households (couples/family = weighted unit).
5. Scan receipt: VisionKit document camera, flash/edge guides, import from Photos.
6. Receipt review: parsed items editable (name, qty, price), tax/tip/service/discount lines, total check vs printed total.
7. Assign items: tap person chips per item, split one item across people (shares/percent), live per-person totals.
8. Expense detail/edit: payer(s) (multi-payer), split mode (equal/item/percent/shares/exact), date, category, note, receipt photo.
9. Add manual expense: same editor, no scan.
10. Balances: per-person and per-household owed/owing; toggle "simplify debts" vs pairwise.
11. Settle up: who pays whom, VietQR (amount + note prefilled), share card image, mark as paid.
12. Share/Invite: invite link/QR; guest share card.
13. Activity/History: search and filter expenses.
14. Members/Person detail: balance with this person, shared expenses.
15. Paywall (Pro): StoreKit 2 SubscriptionStoreView, monthly/yearly/lifetime, restore, terms/privacy.
16. Settings, Help/FAQ, About (baseline contract).
17. Widgets: group balance, quick add; App Intents: add expense.
18. Export (Pro): CSV/PDF.

## Strings
Do not invent marketing copy in code; vi + en in Localizable.xcstrings.
