# Brief: iOS bill-splitting app (working name TBD)

## Goal
Commercial-grade iOS app (not an MVP) for friend groups splitting restaurant/outing bills.
Core flow: scan receipt -> OCR line items -> assign items/shares to people -> per-person totals
-> sync with group -> track who owes whom -> settle up.

## Must-have capabilities
- Receipt capture + OCR (tax, tip, service charge, discounts, multi-currency; VN receipts must work).
- Groups of friends; shared, synced balances per member.
- Household units: a couple/family counts as one payer (weighted shares), but members stay individually visible.
- Split modes: equal, by item, by percent, by shares, by exact amount.
- Debt simplification (minimize number of transfers).
- Payment deep links / QR (VietQR, Apple Cash, etc. - decide in research).
- "WOW" differentiators + paid-worthy features: decided by research (step 1).

## Monetization
Full StoreKit 2 (native paywall; free tier + Pro subscription + lifetime). Paywall, restore, offers, ASC products all configured.

## Constraints
- Prefer native/Apple frameworks and libraries over hand-written code (VisionKit/Vision OCR, CloudKit sharing, StoreKit 2, etc.). Do not reinvent wheels.
- House standard: /ios-new-app scaffold (Dev/Staging/Prod, XcodeGen, Swift 6, vi/en).
- Credentials only in .env, never hardcoded.
- Minimize token cost: research via NLM CLI; delegate repetitive tasks to opencode/agy; ask Opus advisor for decisions.

## Pipeline
1. Research (NLM CLI): competitors, features, pricing, OCR/sync options -> docs/research.md
2. Scope + feature list (advisor review) -> gate G1
3. /ios-new-app scaffold
4. expert-designer + OpenDesign: art-directed, full screen set, app icon, artwork -> gate G2
5. ios-engineer: implement with libraries; build+test green
6. StoreKit + ASC products via asc CLI; appstore-release -> gate G3

## Rules for subagents
- Cannot ask user: end with `CHECKPOINT:` and record the question in GATES.md.
