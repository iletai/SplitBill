# App Store screenshot storyboard (iPhone 6.9", 1320x2868, RGB no alpha)
Status: storyboard only. Frames must be real captures from the accepted build (`-demoSeed` + `axe-ios-simulator`), composed with `ios-new-app/assets/template/scripts/compose_screenshot.py --gradient-custom` using the Night Market palette, rotating gradients (never the same twice in a row). `docs/brand/screenshots-manifest.json` still holds SleepLoop copy and must be replaced from `captions.*.json`.

| # | Story beat | Caption vi | Caption en | Capture (screen, state) |
|---|---|---|---|---|
| 1 | Promise | Quét hóa đơn trong vài giây | Scan the bill in seconds | scan-reading, 3 of 5 rows printed |
| 2 | Core action | Chạm để chia từng món | Tap to split every item | assign.p2, per-person tray |
| 3 | Proof | Thấy đúng phần của mỗi người | See everyone's exact share | split-breakdown.p2 (VAT, service, rounding) |
| 4 | Payoff | Trả nhanh bằng mã VietQR | Pay fast with VietQR | settle.p2 ticket |
| 5 | Differentiator | Gộp nợ, chuyển ít lần hơn | Simplify debts, send less | balances-explain.p2 or balances.p2 |
| 6 | Trust | Giữ dữ liệu ngay trên máy | Keep your data on your phone | data-privacy.p2 (only if sync stays opt-in and wording matches App Privacy) |
| 7 | Upsell | Mở khóa Pro khi cần | Unlock Pro when you need it | paywall.p2, prices from StoreKit sandbox |

Frames 1-3 carry the whole pitch (scan, split, exact shares); "first 3 show in search" is [unverified]. Captions are <= 6 words, verb-first, no invented claims. Households (members.p2, household.p2) are a candidate swap for frame 5 if debt simplification tests weaker.
App preview (optional, 15-30 s): shot list = scan receipt, tap chips, open breakdown, show VietQR, mark as paid with stamp. No audio claims.
