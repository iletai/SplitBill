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
