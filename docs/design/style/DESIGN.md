# SplitBill style layer: Night Market (dark) / Paper Lantern (light)

Thesis: the bill arrives at 10 pm under string lights at a quán nhậu; settling up should feel like part of the night out, warm and fair, never like accounting. Daytime (light) is the same street in the afternoon: rice paper, lantern amber, chili red.

Owner decisions 2026-11-30: direction A only, light + dark both designed; hand-drawn SVG artwork allowed (no image provider); 3 custom controls approved; system TabView restyled.

## Palette (tokens in tokens.css; contrast measured, WCAG 2.x)
| Role | Light | Dark | Use |
|---|---|---|---|
| canvas | #FFF6E9 rice paper | #120E24 indigo night | background + `--grad-canvas` glow at top |
| ink | #2A1A12 (15.63:1) | #FFF4E2 (17.32:1) | body |
| secondary | #6B5446 (6.58:1) | #C9BBD9 (10.41:1) | secondary text |
| meta | #7A6457 (>=4.5) | #8E80A8 (5.21:1) | captions |
| amber (focal) | fill #FFB547 + ink #2A1A12 (9.52:1); as text #A34B06 (5.5:1) | #FFB547 (10.73:1) | primary CTA, selection, hero numeral (dark) |
| chili (owe) | #B8301E (5.64:1) | #FF6B5E (6.75:1) | you owe, destructive, VietQR frame |
| jade (owed/paid) | #0B7356 (5.45:1) | #3FD9A6 (10.49:1) | owed to you, paid |
| person hues | #FFB547 #FF6B5E #3FD9A6 #6FB8FF #B98CFF #FF8FB8, initials always #2A1A12 | same | avatar + chip identity |

One focal point per screen (replaces ios-native "one accent <= 10 %"). Owe/owed is never colour-only: sign word + symbol (arrow.up.right / arrow.down.left).

## Gradients and texture
- `--grad-lantern` amber -> orange -> chili: signature lantern, Scan CTA, paywall hero, icon. Never on list rows, text, system controls.
- `--grad-canvas`: soft lantern glow at the top of every core screen; content scrolls under Liquid Glass bars.
- Grain: 5 % (light) / 7 % (dark) noise on canvas only. Reduce Transparency: flat canvas colour, no glow.

## Type voice
SF Pro Rounded for display (large titles, hero amounts, totals) with tabular numerals; SF Pro text styles for body. All on Dynamic Type styles. VND formatting `1.250.000 ₫` (vi) / `₫1,250,000` (en), no decimals. Hierarchy: hero amount (largeTitle rounded bold) > title3 rounded > body > footnote.

## Signature element: the Lantern Receipt
The receipt is a paper object (`--receipt-paper`, zig-zag torn edge, faint thermal print lines) that stays paper even at night, lit by a lantern glow from above. It appears in Scan -> Review -> Assign and in Settle (VietQR ticket).
Signature motion: after capture, the receipt slides up out of the camera frame and items print in line by line (40 ms stagger, `.snappy`), each row's price ticking in with `.contentTransition(.numericText())`. Reduce Motion: receipt appears fully printed, cross-fade 0.2 s.
Tap-to-assign: tapping a person chip on an item "lights" the chip (amber glow ring + `.sensoryFeedback(.selection)`), the person's running total in the bottom tray ticks up.
Settle: VietQR ticket hangs from a string; on Mark as paid a chili "Đã trả / Paid" stamp presses in with `.sensoryFeedback(.success)`. Reduce Motion: stamp appears without scale.

## Custom components (approved 2026-11-30)
- Person avatar: circle in person hue, initials #2A1A12, 2 pt canvas ring; household badge = two avatars overlapped 30 % on a shared pill base with a small house.fill glyph.
- Buttons (ButtonStyle on native Button): primary = amber capsule, ink label, 50 pt tall, pressed scale 0.97 + darker amber; secondary = fill-2 capsule; destructive = chili text.
- Cards: `--surface` with 20 pt continuous corners, 1 px `--border-soft`, no drop shadow in light; dark uses `--bg-elevated`.
- Item-assign chips (custom control 1): row of 44 pt person tokens under each item; states default (hue at 24 % + initials), selected (solid hue + amber glow ring + check), pressed (scale 0.94), disabled (fill-1, 40 %). VoiceOver: "An, assigned/not assigned, button", `.isSelected` trait.
- VND keypad (custom control 2): 3x4 grid of 64 pt keys, keys 1-9, `000`, 0, delete; no decimal key; long-press delete clears; amount above in hero numerals; VoiceOver reads the formatted amount after each key.
- Split-mode picker (custom control 3): 5-segment rounded strip (Equal, Items, %, Shares, Exact) with a sliding amber pill; `.accessibilityRepresentation { Picker }`.
- Tab bar: system TabView (Liquid Glass) with amber tint and SF Symbols; tabs Groups, Activity, Settings. Nav bars: system glass, large titles in SF Pro Rounded.

## Illustration language
Hand-drawn SVG (owner-approved), flat-layered night-market scenes: lanterns (rounded rectangles with ribs), string lights, low plastic stools, hotpot steam, receipts with torn edges; palette amber/chili/jade on indigo (dark) or rice paper (light); soft radial glows, no text, no faces with features (simple rounded figures). Files in docs/design/assets/ and docs/brand/app-icon.svg.

## Icon
Amber-to-chili lantern gradient field; centred: a paper receipt with torn bottom edge, split by a vertical tear into two halves slightly apart, a small lantern glow on top. One bold silhouette, readable at 29 pt. Appearance brief: dark = indigo field, receipt cream; clear = receipt silhouette only; tinted = monochrome receipt halves.
