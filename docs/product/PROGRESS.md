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
| M7 | Supabase sync (SyncService, SupabaseSyncService, SyncCoordinator, SQL migration), icon, manifest, gallery, polish | uncommitted in working tree; build + tests were green before the polish edits (onboarding/help/about restyle, gallery shoots, icon render) |

Open: re-run lint + full tests after polish edits, commit M7, screenshot check (light/dark) of key screens.
Owner tasks and caveats: docs/product/GATES.md (G4-G10).
