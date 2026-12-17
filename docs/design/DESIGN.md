# SplitBill design handoff — Night Market / Paper Lantern

Style spec: `style/DESIGN.md` (palette with measured contrast, gradients, signature, custom components, illustration language). Tokens: `style/tokens.css`. Copy: `strings.md`. States: `states.md`. Motion: `motion.md`. Frames: `screens/*.png`.
Target iOS 18.0, iPhone portrait; designed for the iOS 27 Liquid Glass look. Owner decisions 2026-11-30: direction A only, hand-drawn SVG artwork, 3 custom controls approved, system TabView restyled.

## Measured chrome (iPhone 18 Pro 402x874, iOS 27.2, measured 2026-11-26)
status bar 62 · time text x 57 · island 126x37.33 at y 11 · home indicator 134x5 at bottom 8 · bottom safe area 34. Notch 390x844: bar 47. Never hard-code; use safe areas.

## Token -> SwiftUI
| Token | SwiftUI |
|---|---|
| --bg / --bg-elevated / --surface / --surface-warm | `Color("Canvas")`, `Color("CanvasElevated")`, `Color("Surface")`, `Color("SurfaceWarm")` asset colour sets, light + dark values from tokens.css |
| --fg / --fg-2 / --muted | `.foregroundStyle(.primary)` on canvas is NOT enough (warm ink): use `Color("Ink")`, `Color("InkSecondary")`, `Color("InkMeta")` |
| --amber / --amber-ink | `Color("Lantern")` (fills, tint), `Color("LanternInk")` (amber text on light) ; app `.tint(Color("Lantern"))` |
| --chili / --jade | `Color("Owe")`, `Color("Owed")` ; destructive buttons use `role: .destructive` + `Color("Owe")` |
| --person-1..6 | `Color("Person1")`…`Color("Person6")`, initials `Color("PersonInk")` |
| --grad-lantern | `LinearGradient(colors: [Lantern0, Lantern1, Lantern2], startPoint: .topLeading, endPoint: .bottomTrailing)` |
| --grad-canvas | `RadialGradient` top glow behind content; iOS 18 `MeshGradient` optional for the paywall hero |
| grain | 5 % / 7 % noise image overlay on canvas only; removed under Reduce Transparency |
| --font-display | `.font(.largeTitle.weight(.bold)).fontDesign(.rounded)` ; amounts add `.monospacedDigit()` |
| body text styles | `.body`, `.subheadline`, `.footnote`, `.caption` (Dynamic Type) |
| spacing | `enum Spacing { 4, 8, 12, 16, 20, 24, 32 }` matching --space-1..8 |
| card radius 20 | `RoundedRectangle(cornerRadius: 20, style: .continuous)` (or `ConcentricRectangle` on iOS 26+, fallback continuous rect) |
| primary button | custom `ButtonStyle` "LanternButtonStyle": capsule, Lantern fill, Ink label, min height 50, pressed scale 0.97 ; iOS 26+ may wrap with `.glassProminent` tint, fallback `.borderedProminent` |

## Custom controls (approved)
1. `AssignChip` (item-assign chip): `Button` per person, 44x44 min, `.accessibilityLabel(name)`, `.accessibilityValue(assigned ? "assigned" : "not assigned")`, `.accessibilityAddTraits(assigned ? .isSelected : [])`; states default / pressed / selected / disabled; `.sensoryFeedback(.selection, trigger:)`.
2. `VNDKeypad`: `Grid` of `Button`s (1-9, 000, 0, delete), no decimal; long-press delete clears; amount label `.contentTransition(.numericText())`; VoiceOver: amount announced via `.accessibilityValue(formatted)`; the amount field also accepts the system keyboard (`.keyboardType(.numberPad)`) for hardware keyboards.
3. `SplitModePicker`: custom strip, `.accessibilityRepresentation { Picker(selection:) { … }.pickerStyle(.segmented) }`; sliding pill via `matchedGeometryEffect`.

## Navigation
`TabView` (Groups `person.3.fill`, Activity `clock.arrow.circlepath`, Settings `gearshape.fill`), system Liquid Glass, tinted Lantern. Groups `NavigationStack`: groups -> group detail -> person / balances / settle / expense detail. Sheets: group edit, invite, expense editor, export. Full-screen covers: scan flow (scan -> review -> assign), paywall, onboarding.

## SF Symbol map
scan `doc.viewfinder` · add expense `plus` · settle `qrcode` · owe `arrow.up.right` · owed `arrow.down.left` · household `house.fill` · paid `checkmark.seal.fill` · flash `bolt.fill` · photos `photo.on.rectangle` · share `square.and.arrow.up` · copy `doc.on.doc` · export `tablecells` / `doc.richtext` · Pro `sparkles` is NOT used (no sparkles): use `crown.fill`.

## Accessibility map
- Every amount has a spoken form ("767.270 đồng"); owe/owed = word + arrow, never colour only.
- Dynamic Type up to AX5: chips wrap to multiple rows, per-person tray becomes a vertical list, keypad keys keep 64 pt and the amount line wraps.
- Reduce Motion: receipt print-in -> cross-fade; chip glow -> instant state; stamp -> no scale. Reduce Transparency: canvas glow + grain off, glass bars use system fallback. Increase Contrast: borders 1 -> 2 px, meta -> fg-2.
- Contrast measured in style/DESIGN.md; light meta #7A6457 must stay >= 4.5:1 on rice paper.

## Assets
`assets/*.svg` hand-drawn illustrations (owner-approved, no image provider): onboarding-1-table, onboarding-2-scan, onboarding-3-qr, empty-groups, empty-expenses, empty-activity, settled-stamp, paywall-hero; `assets/app-icon-dark.svg` dark appearance. App icon master `docs/brand/app-icon.svg` -> `scripts/render_app_icon.py` (1024 RGB no alpha).
Icon appearances (Icon Composer brief): default = lantern gradient field + cream torn receipt halves; dark = indigo #120E24 field, same receipt; clear light/dark = receipt halves as a single-colour glyph; tinted = monochrome halves, glow removed.

## API notes (newer than iOS 18 -> fallback)
`.glassEffect` / `.buttonStyle(.glassProminent)` (iOS 26) -> `.borderedProminent` / material; `ConcentricRectangle` (iOS 26) -> continuous RoundedRectangle. `MeshGradient`, `.contentTransition(.numericText())`, `sensoryFeedback`, `SubscriptionStoreView` are iOS 17/18 and need no fallback.
Forbidden: NavigationView, .foregroundColor, .cornerRadius, .tabItem, navigationBarTitle/Items/Hidden, actionSheet, Alert struct, accentColor(), edgesIgnoringSafeArea, presentationMode, onChange(of:perform:), NavigationLink(isActive:).

## v2 rules from the 2026-12-17 audit (override anything above that conflicts)
1. **Tab bar**: only on the three tab roots, floating Liquid Glass pill; content gets a bottom scroll inset so the last row clears it. Every pushed screen hides it (`.toolbarVisibility(.hidden, for: .tabBar)`). The gallery shows the bar covering rows on group detail, balances, person, settle, help, expense detail, settings list.
2. **Money**: always `767.270 ₫` (vi grouping, NBSP before U+20AB, tabular digits, rounded display font) in vi and en UI. Format via one `VND.format` helper (Decimal, no decimals). Spoken form "767.270 đồng". Amount rows never wrap the symbol to a new line and never truncate: the per-person tray in Assign scrolls horizontally (min cell 96 pt) and goes vertical at AX sizes.
3. **Disabled**: never `opacity .3` on amber (Lưu, Tạo, Xong, Đã trả fail 4.5:1 / 3:1). Disabled = `--fill-2` fill + `--fg-2` label, still 44 pt, VoiceOver "dimmed". Pressed = `--accent-active`.
4. **Placeholders and empty field text** use `--meta` (>= 4.5:1 on `--surface`), never a lighter tint: gallery "Tên nhóm", "Tên của bạn", "Mô tả" are near invisible. Required empty fields get a footnote hint, not only a placeholder.
5. **Receipt text** (review, ticket) min 14 pt mono at default size, Dynamic Type scaled; qty column always visible (`SL`); every row tappable to edit, swipe Delete + context menu; remove the per-row minus-circle.
6. **Low-confidence OCR**: rows below the parser confidence threshold get an amber-ink leading bar, `Kiểm tra` badge and a banner count; mismatch vs printed total shows `rv.mismatch` in chili with the difference. Engine exposes `confidence` per line [engineering gap].
7. **Charges**: VAT/service are percent of the item subtotal, discount fixed or percent, all distributed proportionally to each person's items (matches `SplitEngine.chargesTotal` + `Allocator`). Percent charges are NOT applied after discount. Discount > subtotal blocks Apply (`adj.error.discount`) [engine has no guard: add in UI]. Rounding: largest remainder, ties lowest index; the remainder is shown in the breakdown sheet, never hidden.
8. **Households**: weight is kept PER MEMBER (owner decision 2026-12-17, not per household): each person in a household has a stepper in steps of 0.5, range 0.5-9 (a child can be 0.5, default 1). The household row shows the sum (`mem.hh.sub`, e.g. 2 shares); weights affect Equal mode only; the preview bar shows each person's/unit's fraction of the total. Removing someone from a household is done on the person row (members screen), not in the household editor.
9. **Merge / remove**: merge is irreversible (alert text + chili CTA); removing someone with a balance is an alert with Settle first / Remove, keep history / Cancel; with no balance and no expenses removal needs no confirmation.
10. **Settle**: QR failure keeps the amount, offers Check bank details and Mark as paid; Mark as paid asks to confirm and then shows an Undo toast (5 s). VietQR is generated locally, so there is no offline QR state.
11. **Privacy row**: Settings > Privacy and legal > Data and privacy: two toggles (Firebase Analytics, Firebase Crashlytics), static statements "no advertising ID, no cross-app tracking" and "stays on device unless sync". Owner decision 2026-12-17: defaults ON, disclosed in onboarding page 3 footnote (`onb.3.privacy`), Settings and the policy, opt-out toggles; answers in `store/app-privacy.md`. If EU is targeted later, revisit (consent may be required). Wire: `Analytics.setAnalyticsCollectionEnabled`, `Crashlytics.setCrashlyticsCollectionEnabled` (crash change applies after relaunch: `dp.crash.restart`). No ATT prompt, no IDFA. The copy claims must match the App Privacy answers.
12. **Settings completeness**: Restore purchases row (3.1.1), Help, About, Privacy Policy, Terms and Data and privacy all live in Settings (settings-legal frame). Paywall footer keeps Restore + Terms + Privacy above the home indicator, disclosure not truncated, store-unavailable state localized with Try again (gallery shows system English "Subscription Unavailable" and an empty plan area).
13. **Sheets** always show the dimmed parent under the status bar; header uses glass capsules, cancel leading, confirm trailing (accent), Info-only sheets have Done trailing.
14. **Invented copy removed**: invite URL slug, "(demo)" widget text, ellipsis loading text; invite shows the sync-off note actually in the app (`inv.syncOff`).
