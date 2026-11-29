# v1 scope (advisor-reviewed 2026-11-30)
In v1 (free unless noted): VisionKit scan (VNDocumentCameraViewController)+Vision OCR -> editable items; assign items to people;
split modes equal/item/percent/shares/exact; proportional tax/tip/service; multi-payer; households (weighted shares, FREE);
debt simplification with pairwise toggle; VietQR settle (local EMVCo TLV+CRC16, CIQRCodeGenerator); unlimited manual expenses;
widgets + App Intents.
Pro: unlimited scans (free = N/month), live shared scan, export CSV/PDF, charts, multi-currency, themes. Plans: $2.99/mo, $19.99/yr, $49.99 lifetime (to validate).
Deferred: Live Activities, web guest view, Apple Pay Cash (no public pre-fill API - unverified), Android.
Rules: Decimal money; VND no minor unit; largest-remainder rounding; real tests for split/simplify/household math (do NOT delegate).
SwiftData models CloudKit-compatible (optional/default props, no unique, optional rels, no .deny) so sync backend stays open.
Sync recommendation: Supabase (supabase-swift, anon auth, realtime, RLS) if guests must claim items live; CloudKit if guests only need share+QR. Wire sync LAST.
StoreKit: entitlement logic unit-testable w/o StoreKit; purchase test = gate (Xcode/device; CLI gives SKInternalErrorDomain 3).
Delegate to opencode/agy: localization strings, fastlane metadata, test scaffolding.
Compliance: if LLM-based OCR is used, remove China mainland from availability (Closeout AIGC precedent).
