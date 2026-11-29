# MoMo / ZaloPay / bank apps: design implications (source: docs/product/competitor-vn-wallets.md, NLM research, unverified in-app)

What they already do: equal-split "Chia hóa đơn" (MoMo), pre-funded group pots "Quỹ MoMo", ZaloPay in-chat split with manual shares, bank apps with one-off VietQR requests.

Where SplitBill's design must win (and where the screens already put the focus):
- **Itemized receipt**: no VN wallet reads line items, VAT or service charge. Scan -> Review -> Assign (Lantern Receipt, tap-to-assign chips) is the hero flow and must stay faster than typing a total into MoMo.
- **Households**: wallets treat every account as one person. The household badge (two avatars on one pill base) appears in groups, balances and settle.
- **Any bank, no app lock-in**: wallets require MoMo-to-MoMo or ZaloPay-to-ZaloPay. The settle screen says "scan with any banking app" and shows the VietQR ticket, not a wallet brand.
- **No KYC, no sign-up**: wallets need CCCD/face-match for group funds. Onboarding page 3 promises "no sign-up needed". Never add a verification step to the settle flow.
- **Flexible splits and multi-payer**: wallets default to equal splits. The 5-mode split picker and multi-payer rows sit in the expense editor.

Where we lose (do not imitate): we hold no money, run no escrow and cannot push-pay in-app. Settle UI must never look like a wallet balance or claim a transfer happened. "Mark as paid" is a manual confirmation.
Visual trust cues to match (qualities only): a large, high-contrast QR with a quiet zone, payee bank and account holder in plain text, and the amount as the largest element.
