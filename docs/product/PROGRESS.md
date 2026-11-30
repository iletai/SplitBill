# PROGRESS (resume file, state as of 2026-11-30)

Branching: feature/mN-* from develop, merged --no-ff. Never push. Sim: iPhone Air 7352D980-7B2A-4A04-8C6D-1C038B438028.
Build/test: `mkdir -p build; xcodebuild test -scheme SplitBill-Dev -destination "platform=iOS Simulator,id=7352D980-7B2A-4A04-8C6D-1C038B438028" -derivedDataPath build/DerivedData -resultBundlePath build/T.xcresult -quiet CODE_SIGNING_ALLOWED=NO` (rm old xcresult first). Core tests: `cd Packages/SplitBillCore && swift test`. Lint: `swiftlint --strict --quiet`.
Disk is tight (~1.5 GB): `rm -rf ~/Library/Developer/Xcode/DerivedData/*` before big builds.
Strings: edit scripts/l10n/extra.tsv then `python3 scripts/l10n/merge_strings.py` (writes App + Widgets catalogs). Colours: `python3 scripts/gen_color_tokens.py`.

| M | Scope | Status |
|---|---|---|
| M1 | Packages/SplitBillCore money engine + 47 tests | merged |
| M2 | design system, SwiftData models, tab shell, groups, expense editor, activity | merged |
| M3 | VisionKit + Vision OCR, review on paper receipt, assign | merged |
| M4 | balances, person, VietQR settle, invite | merged |
| M5 | paywall, themes, charts, entitlement gating | merged |
| M6 | widget, App Intent, CSV/PDF export | merged |
| M7 | Supabase sync, icon render, manifest, gallery shoots (all 20 pass with UI_GALLERY=1), onboarding/help/about restyle | merged |

Verified 2026-11-30: swift test 54 pass; xcodebuild test SplitBill-Dev 78 pass / 0 fail / 20 skipped (gallery, opt-in); swiftlint --strict clean.
Open: owner gates only (GATES.md G4-G10); paywall shows a spinner without StoreKit products (sim/UI tests) - check in Xcode with Products.storekit.
Owner tasks and caveats: docs/product/GATES.md (G4-G10).
