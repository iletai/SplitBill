# App Privacy answers and disclosure (owner decision 2026-12-17)
Decision: Firebase Analytics and Crashlytics are ON by default, disclosed in onboarding page 3 (`onb.3.privacy`), Settings > Data and privacy (toggles = opt-out) and the privacy policy. No IDFA, no ATT prompt, no PII, no advertising or cross-app tracking.

| ASC data type | Collected | Linked to user | Used for tracking | Purpose |
|---|---|---|---|---|
| Usage Data: Product Interaction | yes (Firebase Analytics) | no | no | Analytics |
| Diagnostics: Crash Data, Performance Data | yes (Crashlytics) | no | no | App functionality / Analytics |
| Device ID / Advertising Data | no (`FirebaseAnalytics` without IDFA; AdSupport not linked) | n/a | no | n/a |
| Contact info, financial info, user content, location | no (receipts, names, amounts stay on device; sync is opt-in and off until keys exist) | n/a | n/a | n/a |

Engineering must make this true: set `GOOGLE_ANALYTICS_IDFV_COLLECTION_ENABLED`/ad-id collection off (`GOOGLE_ANALYTICS_DEFAULT_ALLOW_AD_PERSONALIZATION_SIGNALS=NO`), never log item names, member names, amounts or QR payloads as event parameters or Crashlytics custom keys, no user id set. Firebase Analytics sets an app-instance id: answer "Usage Data not linked" only if no user id/PII is attached [unverify against current ASC wording before submit]. The sync-on case (Supabase) adds user content: update the answers when sync ships.
Toggle behaviour: `Analytics.setAnalyticsCollectionEnabled`, `Crashlytics.setCrashlyticsCollectionEnabled`; persist in UserDefaults; crash change applies after relaunch (`dp.crash.restart`). Copy in `dp.*` and the policy text must stay identical to this table.
