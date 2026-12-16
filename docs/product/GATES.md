# Gates / open questions (user answers here later)
Format: [ID] question | options | recommendation | ANSWER:

[G0] App name + bundle id prefix | TBD | check ASC name availability via asc CLI | ANSWER:
[G0] Backend/sync: CloudKit sharing (free, Apple-only) vs Firebase/Supabase (cross-platform) | | decide after research | ANSWER:
[G0] Target markets/currencies (VN-first or global) | | | ANSWER:
[G1] Research done -> docs/research.md. Key gaps: Splitwise 3-4 expenses/day cap + paywalled OCR outside US/UK; Tricount no OCR/stripped; guests forced to sign up; forced debt simplification; no multi-payer; no VN/VietQR. Pending advisor on scope + sync | ANSWER:
[G0] Sync decision: do guests (no app/Android) need to claim items live? yes -> Supabase (you create project, keys in .env, privacy label != "Data Not Collected"); no -> CloudKit | rec: Supabase | ANSWER:
[G2] Bundle ids / ASC records / IAP products are permanent+outward-facing: NOT created until G0 name answered | ANSWER:
[G3] StoreKit purchase test must be run in Xcode Cmd-U or real device (CLI fails) | ANSWER:

## ANSWERS (2026-11-30)
[G0 sync] Supabase (advisor recommendation accepted). Implication: user creates Supabase project, keys in .env; privacy label != "Data Not Collected".
[G0 name] "SplitBill" confirmed as app name (bundle com.iletai.splitbill). ASC/portal registration still an outward action: confirm before doing.
[G2 design] Must include app icon (OpenDesign media pipeline). UI components must be CUSTOM-designed (not stock iOS look), while keeping HIG a11y floor: 44pt targets, Dynamic Type, VoiceOver, dark mode, Reduce Motion.

## Design gates (expert-designer, 2026-11-30) — details: ~/orca/.design-runs/splitbill-2026-11-30/checkpoint.md
[G2a] OpenDesign MCP failed to connect this session | reconnect /mcp or restart session | ANSWER:
[G2b] No OpenDesign image provider configured (incl. Cloud) | add BYOK key (OpenAI gpt-image-2 / Nano Banana / fal / Replicate) or top up OD Cloud; ~40 images, >= ~$2 [unverified] | rec: BYOK OpenAI or Nano Banana | ANSWER:
[G2c] Create OpenDesign project "SplitBill" (user:ios-native + ios-native) | yes/no | rec: yes | ANSWER:
[G2d] Truly custom controls: assignment chips, VND keypad (000 key, no decimal), 5-mode split picker | approve each | rec: approve all 3 | ANSWER:
[G2e] Tab bar: system TabView + Liquid Glass restyled vs fully custom bar | rec: system TabView restyled | ANSWER:
[G2f] Directions to render: A Night Market / B Thermal Receipt / C Clay Feast (all or subset) | rec: all 3 | ANSWER:
[G2g] render_app_icon.py reads SVG; OD master is PNG -> script must accept PNG (ios-engineer) | ANSWER:
[G2h] docs/brand/screenshots-manifest.json has SleepLoop copy (stale) | replace during store-assets step | ANSWER:

## Implementation gates (ios-engineer, 2026-11-30)
[G4 Supabase] Owner has NOT created the project/keys. The app is fully usable without them (local-first, `LocalOnlySyncService`); sharing/live sync stays hidden until keys exist. To enable:
  1. Create a Supabase project. Authentication > Providers: enable **Anonymous Sign-Ins**.
  2. Run `supabase/migrations/20261130000000_splitbill_sync.sql` in the SQL editor (tables sb_groups/sb_members/sb_expenses/sb_payments, RLS by membership, `join_group(code)` RPC, realtime publication).
  3. Put `SUPABASE_URL` and `SUPABASE_ANON_KEY` in `.env` (see `.env.example`), run `scripts/sync-env.sh` (writes gitignored `Config/Secrets.xcconfig`); CI must write the same file from repo secrets.
  4. App Store privacy label can no longer be "Data Not Collected" once sync is on (anonymous user id + user content, App Functionality, not tracking); `App/PrivacyInfo.xcprivacy` already declares it. Re-check before release.
  5. [unverified] `SupabaseSyncService` compiles but was never run against a live project; test join/realtime on two devices first. Known limits: deletes do not propagate (no tombstones), last-write-wins per expense, invite code is the only join secret.
[G5 StoreKit purchase test] `xcodebuild test` cannot run StoreKit purchases (SKInternalErrorDomain 3). Verify purchase/restore/lifetime in Xcode (Cmd-U or Run with Products.storekit) or on a device. Entitlement rules are covered by SplitBillCore unit tests without StoreKit. Prod/Staging product ids and prices ($2.99 / $19.99 / $49.99, to validate) still have to be created in App Store Connect (ids follow `<bundle id>.pro.{monthly,yearly,lifetime}`).
[G6 App Group + widget ids] Widgets need the App Group `group.<bundle id>` (Dev/Staging/Prod each) and the extension bundle id `<bundle id>.widgets`, both registered in the Apple Developer portal (automatic signing registers them on the first device build; confirm before a release build). Unsigned simulator builds have no group container: the snapshot falls back to Application Support, so widgets show data only on signed builds.
[G7 Invite links] There is no owned domain for universal links. Invites use the custom scheme `splitbill://join?code=...`. A web guest view/universal link needs a domain and an apple-app-site-association file (decide before release).
[G8 Design acceptance] `docs/design/acceptance.json` verdict is **fail** (HIG 18/24, aesthetic 9/12). Implemented anyway on the owner's explicit request; leftovers handled in code: review on the paper receipt, sheets with dimmed parent (system sheets), dark variants, no raw hex outside the token catalogs, fake copy removed. Not done: AX5 frames were never designed (layout handled with Dynamic Type rules), offline banners (app is local-first, nothing to degrade), Icon Composer layered icon (single flattened PNG only).
[G9 Free scan quota] Free scans per month = 5 (`EntitlementPolicy` default, scope says "N"). Confirm the number.
[G11 Firebase] Firebase: vẫn bị chặn sau khi xoá bớt project (console còn 7 project, nhưng form tạo "SplitBill" báo "reached the project limit"). Có thể project đã xoá còn chiếm quota tới khi GCP purge, hoặc giới hạn thấp hơn số project hiện có. Chưa tạo project, app iOS, plist hay bật Crashlytics. Cần chủ repo: kiểm tra quota tại https://console.cloud.google.com/iam-admin/quotas hoặc tăng giới hạn, rồi báo lại. | ANSWER:
[G10 Live shared scan] Listed as Pro in scope. Implemented as the Pro-gated "share live" toggle in the invite sheet (realtime sync of the group incl. scanned expenses); a simultaneous co-scanning UX (guests claiming items while the host scans) is NOT built.
[G11 Firebase Analytics + Crashlytics] Code is in (SwiftPM `Firebase` 13.x, `AnalyticsService`, Settings > Data and privacy: two toggles) but the owner has NOT provided the Firebase config, so every build is a safe no-op (`FirebaseApp.configure()` is never called without the plist; verified by unit tests). To enable:
  1. Firebase console: create a project, add three iOS apps with the bundle ids of Dev (`com.iletai.splitbill.dev`), `com.iletai.splitbill.staging` and Prod (`com.iletai.splitbill`). Enable Analytics and Crashlytics.
  2. Download each `GoogleService-Info.plist` and save as `Config/Firebase/GoogleService-Info-{dev,staging,prod}.plist` (gitignored). The build phase `scripts/firebase-config.sh` copies the one matching `APP_ENV` into the app. CI must write the same files from repo secrets (base64) before building.
  3. Release-* builds run `scripts/crashlytics-dsym.sh` (dSYM upload per Firebase docs). It needs `ENABLE_USER_SCRIPT_SANDBOXING = NO` on the app target (set in project.yml). fastlane gym must keep the default DerivedData layout (`<derivedData>/SourcePackages/checkouts/firebase-ios-sdk`); if CI uses another path, upload with `Crashlytics/upload-symbols` instead.
  4. Info.plist ships with collection OFF (`FIREBASE_ANALYTICS_COLLECTION_ENABLED`, `FirebaseCrashlyticsCollectionEnabled` = false, ad personalization/storage/user-data defaults = false). `AnalyticsService.start()` turns it on only when the plist exists and the user has not opted out (Settings > Privacy, default on).
  5. Events (no PII, no amounts/names/ids): scan_started, scan_succeeded{items bucket}, scan_failed, expense_added{split_mode}, group_created, settle_qr_shown, paywall_viewed, purchase{plan}. first_open / app installs are automatic.
  6. App Store privacy label once Firebase is live: "Data Not Collected" no longer applies. Declare, all "not linked to the user" and "not used for tracking": Crash Data, Performance Data, Other Diagnostic Data, Product Interaction (Analytics). Device ID is declared off (`GOOGLE_ANALYTICS_IDFV_COLLECTION_ENABLED` = false) [unverified against Firebase behaviour: if ASC review disagrees, add Device ID back in `PrivacyInfo.xcprivacy`]. See docs/design/store/app-privacy.md. Do NOT add the IDFA / App Tracking Transparency prompt: the app does not link AdSupport. Update the privacy policy page (apps-site) to mention Firebase Analytics/Crashlytics and the in-app opt-out before the first Firebase build ships.
  7. [unverified] no live Firebase project yet: first_open delivery with the plist-disabled default, DebugView events and the dSYM upload were never run end to end. Check in Firebase DebugView (`-FIRAnalyticsDebugEnabled`) and force a test crash on a Dev TestFlight build.
  8. Found while here: G4 step 4 says the manifest already declares Supabase data, but `NSPrivacyCollectedDataTypes` was empty before this change. Add OtherUserContent / UserID (App Functionality) to `PrivacyInfo.xcprivacy` when sync goes live.
