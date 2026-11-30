# Release state (resume file, 2026-11-30)

Target: App Store Prod 1.0.0 (build 1), iPhone only (`TARGETED_DEVICE_FAMILY: "1"`), no GitHub remote, nothing pushed.
Checkpoint for the owner: `/Users/lequangtrongtai/orca/.release-runs/splitbill-2026-11-30/checkpoint.md`

## Identifiers (verified)

| Env | Bundle id | ASC name (planned) | ASC record | Widgets / App Group (from repo) |
|---|---|---|---|---|
| Prod | com.iletai.splitbill | SplitBill | not created | group.com.iletai.splitbill, com.iletai.splitbill.widgets |
| Staging | com.iletai.splitbill.staging | SplitBill Staging | not created | group.com.iletai.splitbill.staging, com.iletai.splitbill.staging.widgets |
| Dev | com.iletai.splitbill.dev | SplitBill Dev | not created | group.com.iletai.splitbill.dev, com.iletai.splitbill.dev.widgets |

- App IDs: none of the three exist in the portal (`asc bundle-ids list`, 2026-11-30).
- ASC: no SplitBill app in the account (29 apps listed, read-only, 2026-11-30). Store-wide name availability cannot be checked read-only; the create step is the test.
- Team: AP58YLHQ2S. Apple Distribution identities are present in the keychain.

## Done

- `.env` created from `.env.example` (chmod 600, gitignored). The 8 ASC/APP_REVIEW keys were copied from Closeout/.env without printing values. `MATCH_*`, `SUPABASE_*`, `MICROCMS_*` are empty.
- `asc` CLI read-only access works (`ASC_PRIVATE_KEY_B64=$ASC_KEY_CONTENT_BASE64`, `ASC_BYPASS_KEYCHAIN=1`).
- `xcodegen generate` ok. Unsigned `Release-Prod` build of scheme `SplitBill`: exit 0 (10 Swift 6 concurrency warnings, no errors).
- Metadata drafted in `fastlane/metadata/` (en-US + vi, not pushed). Limits: name 9, subtitle en 27 / vi 28, keywords en 93 / vi 87, promotional <=94, description <=777. Review notes drafted.
- Privacy manifest, purpose string (camera), `ITSAppUsesNonExemptEncryption: false`, `Products.storekit` (3 products) checked.
- Paywall has Restore Purchases and privacy/terms links; Settings and Help have the same links.

## Blocked / open

- Privacy and support URLs return HTTP 404 (`www.iletai.dev/apps/splitbill/privacy` and `/support`). Landing page deploy is not approved. Paywall, Settings and Help links point to these URLs, so this blocks submission.
- `PrivacyInfo.xcprivacy` declares UserID and OtherUserContent as collected. The local-only build sends nothing off the device, so the declaration does not match the build. Proposed change: empty `NSPrivacyCollectedDataTypes` for this build, and re-add the two types when sync is on (GATES G4). Owner decides.
- Prod `SUBSCRIPTION_GROUP_ID` is empty. Dev has `21000001`, which looks like a placeholder. Fill both after the group exists.
- Repo's Products.storekit uses Dev ids (`com.iletai.splitbill.dev.pro.*`). `create_iaps.rb` maps them per env.
- StoreKit purchase, restore and lifetime are NOT verified (CLI limit, GATES G5). The paywall shows a spinner until products exist.
- Supabase sync is off (no keys). Sharing and Pro live scan are hidden in this build.
- Free scan quota is 5/month by default (GATES G9, owner to confirm).

## Gates pending (see checkpoint.md)

G1 register 3 App IDs + capabilities/App Groups/widget ids. G2 create 3 ASC records. G3 IAPs (3 per record). G4 build upload. G5 TestFlight internal group (email from .env). G6 metadata push. G7 screenshots push. G8 age rating + App Privacy (browser). G9 availability (remove China mainland) + pricing Free. G10 submit. G11 rotate exposed key (Closeout MATCH_SSH_KEY fragment printed 2026-11-30).

## Update 2026-11-30 (after owner relay)

Verified read-only in this run:
- URLs HTTP 200: https://www.iletai.dev/apps/splitbill, /privacy, /support.
- Privacy manifest: commit `42c85f6` on develop ("declare no collected data for local-only build"). NSPrivacyCollectedDataTypes is empty. App Privacy = Data Not Collected.
- App IDs and ASC apps for splitbill: still none.
- TESTFLIGHT_INTERNAL_EMAIL: NOT set in `.env` (not in Closeout/.env either). The internal group step is blocked until the owner supplies the address in chat.

Owner decisions recorded: widget ids per env (.dev.widgets, .staging.widgets, .widgets for prod); MATCH_SSH_KEY rotation postponed; free scans 5/month and prices $2.99 / $19.99 / $49.99 confirmed.

Gate status: Gate 1 (App IDs) waiting for the owner's own chat yes. A coordinator relay of the owner's answer is not treated as approval (memory: feedback-gate-approval-source). Gates 2 to 12 follow the same rule.
