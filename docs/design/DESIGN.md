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
