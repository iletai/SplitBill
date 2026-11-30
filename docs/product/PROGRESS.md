# PROGRESS (resume file)

Branching: feature/mN-* from develop, merged --no-ff. Never push. Sim: iPhone Air 7352D980-7B2A-4A04-8C6D-1C038B438028.
Build/test: `xcodebuild test -scheme SplitBill-Dev -destination "platform=iOS Simulator,id=7352D980-7B2A-4A04-8C6D-1C038B438028" -derivedDataPath build/DerivedData -resultBundlePath build/T.xcresult -quiet CODE_SIGNING_ALLOWED=NO` (mkdir build first; rm old xcresult).
Package tests fast: `cd Packages/SplitBillCore && swift test`.

| M | Scope | Status |
|---|---|---|
| M1 | Packages/SplitBillCore: Decimal allocator, split engine, debts, VietQR, receipt parser, entitlements, CSV (47 tests) | done |
| M2 | SwiftData models, tab shell, groups/expenses | todo |
| M3 | scan (VisionKit+Vision), review, assign | todo |
| M4 | balances, settle, VietQR, invite, person | todo |
| M5 | paywall, entitlement wiring | todo |
| M6 | widgets, intents, export | todo |
| M7 | sync, polish, icon, UI gallery | todo |

Decisions: free scans = 5/month (EntitlementPolicy default); StoreKit lifetime price fixed to 49.99 in Products.storekit.
