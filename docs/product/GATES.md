# Gates / open questions (user answers here later)
Format: [ID] question | options | recommendation | ANSWER:

[G0] App name + bundle id prefix | TBD | check ASC name availability via asc CLI | ANSWER:
[G0] Backend/sync: CloudKit sharing (free, Apple-only) vs Firebase/Supabase (cross-platform) | | decide after research | ANSWER:
[G0] Target markets/currencies (VN-first or global) | | | ANSWER:
[G1] Research done -> docs/research.md. Key gaps: Splitwise 3-4 expenses/day cap + paywalled OCR outside US/UK; Tricount no OCR/stripped; guests forced to sign up; forced debt simplification; no multi-payer; no VN/VietQR. Pending advisor on scope + sync | ANSWER:
[G0] Sync decision: do guests (no app/Android) need to claim items live? yes -> Supabase (you create project, keys in .env, privacy label != "Data Not Collected"); no -> CloudKit | rec: Supabase | ANSWER:
[G2] Bundle ids / ASC records / IAP products are permanent+outward-facing: NOT created until G0 name answered | ANSWER:
[G3] StoreKit purchase test must be run in Xcode Cmd-U or real device (CLI fails) | ANSWER:
