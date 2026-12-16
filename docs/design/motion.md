# motion.md — merged from runs a/b/c; signature timing in style/DESIGN.md

## Run a
# motion-a.md — motion + haptics (run a)

Full signature-element choreography (lantern receipt print-in, item-chip lighting, VietQR settle stamp) belongs to the scan/review/assign/settle screens, which are out of scope for this run (owned by onboarding→invite scope only); this file covers the screens run a actually built.

| Trigger | Property | From → To | SwiftUI animation | Delay | Interruptible | Haptic | Reduce Motion fallback |
|---|---|---|---|---|---|---|---|
| Onboarding page swipe | translateX, opacity | next page 100%→0 | `.snappy(duration: 0.35)` | 0 | yes | `.selection` on dot change | Cross-fade only (0.2s), no horizontal translation |
| Onboarding `Next`/`Get started` tap | scale | 1 → 0.97 → 1 | `.spring(response:0.3,dampingFraction:0.6)` | 0 | yes | `.selection` | Opacity pulse only |
| Groups list card appear (first load) | opacity, y | 0/12pt → 1/0 | `.smooth(duration:0.3)`, 40ms stagger per card | index×40ms | yes | none | Cards appear with no stagger, instant |
| Group card tap → push detail | — (system) | — | `NavigationStack` push (`navigationTransition(.zoom)` from the tapped card where available, else system default) | 0 | yes | none | System push, no zoom morph |
| `+` New group → sheet | translateY | 100%→0 | system `.sheet` (medium→large on keyboard) detent transition | 0 | yes | none | Same, instant presentation per system Reduce Motion |
| Hero balance numeral change (settle/add expense elsewhere updates it) | numeric text | old → new | `.contentTransition(.numericText())` | 0 | yes | `.success` only when crossing to "Đã xong" | Cross-fade digits, no roll |
| Scan receipt / Add expense / Settle up press | scale, shadow | 1 → 0.97, shadow -20% | `.spring(response:0.25,dampingFraction:0.7)` | 0 | yes | `.impact(.light)` on Scan (primary), none on secondary | Opacity dim only, no scale |
| Segmented control switch (Expenses/Balances) | pill x-position | left offset | `.spring(response:0.3,dampingFraction:0.75)` | 0 | yes | `.selection` | Instant pill snap, no slide |
| Expense row swipe/scroll in | opacity | 0→1 | `.smooth(duration:0.25)`, 30ms stagger | index×30ms | yes | none | No stagger, instant |
| Group-edit hue swatch select | scale, ring | 1→1.08 with amber ring fade-in | `.spring(response:0.25,dampingFraction:0.6)` | 0 | yes | `.selection` | Ring appears without scale |
| Group-edit name field validation error | shake x, border | 0 → ±4pt ×2, border 0→1.5pt chili | `.spring(response:0.2,dampingFraction:0.4)` | 0 | yes | `.error` | No shake; border and error text appear instantly |
| Weight stepper +/- tap | scale | 1→0.92 | `.snappy(duration:0.15)` | 0 | yes | `.selection` per tap | Opacity pulse |
| Invite `Copy link` tap → confirmation | opacity, y | 0/4pt → 1/0 | `.smooth(duration:0.25)` | 0 | yes | `.success` | Confirmation fades in with no vertical offset |
| Invite sheet QR appear | opacity, scale | 0.96/0 → 1/1 | `.spring(response:0.35,dampingFraction:0.8)` | 0 | yes | none | Cross-fade only |
| Person avatar hero appear (push transition) | opacity | 0→1 | system push + `.smooth(duration:0.2)` on avatar | 80ms | yes | none | Avatar appears with push, no separate fade |
| Tab bar selection change | icon fill, tint | outline→filled, muted→amber | `symbolEffect(.bounce)` on the selected icon | 0 | yes | `.selection` | Tint and fill swap only, no bounce |

All durations and curves above are disabled (reduced to a 0–0.2s cross-fade or instant snap, no translate/scale/bounce) under `prefers-reduced-motion: reduce`, matching the global rule already wired in tokens.css.

## Haptics map
| Event | SensoryFeedback |
|---|---|
| Primary CTA tap (Scan receipt, Get started, Create, Copy link) | `.impact(.light)` |
| Selection change (segmented control, hue swatch, tab bar) | `.selection` |
| Validation error on Create | `.error` |
| Copy link confirmed | `.success` |
| Scroll, passive list browsing | none |

## Run b
# motion-b.md — Run B (scan, assign, settle up)

One row per animation. SwiftUI mapping assumes `.snappy` = `Animation.snappy`, `.sensoryFeedback` = SwiftUI's `sensoryFeedback(_:trigger:)`. Reduce Motion fallback is mandatory for every row.

| # | Trigger | Property | From → to | SwiftUI animation | Delay | Interruptible | Haptic | Reduce Motion fallback |
|---|---|---|---|---|---|---|---|---|
| 1 | Capture button tapped (Scan) | scale, camera freeze-frame opacity | 1.0 → 0.9 → 1.0 | `.spring(response: 0.25, dampingFraction: 0.6)` | 0 | no (one-shot) | `.sensoryFeedback(.impact(weight: .medium), trigger: didCapture)` | Opacity-only flash, no scale |
| 2 | Receipt enters after capture (signature 1) | translateY, opacity | +120% → 0 (slides up out of camera frame) | `.snappy(duration: 0.4)` | 0 | no | none | Receipt appears fully printed at final position, 0.2 s cross-fade, no translate |
| 3 | Each item row "prints in" (signature 1) | opacity, translateY (row), numeric text | 0/+6pt → 1/0 per row; price digits tick in | `.snappy(duration: 0.18)` per row | 40 ms × row index (stagger) | yes (next row can start before prior settles) | none | All rows appear at once, pre-filled, no stagger, no numeric tick |
| 4 | Row price settles (signature 1) | text digits | OCR placeholder → final amount | `.contentTransition(.numericText())` | follows row stagger | yes | none | Final amount renders directly, no digit roll |
| 5 | Tap a person chip on an item (signature 2) | box-shadow (glow ring), background | off (24% hue) → on (solid hue + amber glow ring) | `.spring(response: 0.3, dampingFraction: 0.55)` | 0 | yes | `.sensoryFeedback(.selection, trigger: chip.isOn)` | Instant colour/ring swap, no spring overshoot |
| 6 | Chip press (signature 2) | scale | 1.0 → 0.94 → 1.0 | `.spring(response: 0.2, dampingFraction: 0.7)` | 0 | yes | none (selection haptic already fires on commit) | Opacity dip only, no scale |
| 7 | Per-person total ticks up in bottom tray (signature 2) | numeric text | old total → new total | `.contentTransition(.numericText())` | 0 | yes | none | Total updates directly, no roll animation |
| 8 | Split-mode pill slides (Expense editor) | translateX, width | previous segment → selected segment | `.spring(response: 0.3, dampingFraction: 0.75)` | 0 | yes | `.sensoryFeedback(.selection, trigger: mode)` | Pill snaps instantly to the new segment |
| 9 | Keypad key press (Expense editor) | background tint | `--fill-1` flash | `.linear(duration: 0.08)` | 0 | yes | `.sensoryFeedback(.selection, trigger: keypadTap)` | Same tint flash (not a motion effect, kept) |
| 10 | Mark as paid tapped (signature 3) | scale, stamp opacity/rotation | stamp 0.7/0° → 1.0/-11° pressing in | `.spring(response: 0.35, dampingFraction: 0.6)` | 0 | no (one-shot) | `.sensoryFeedback(.success, trigger: didMarkPaid)` | Stamp appears at final size/rotation, no press-in scale |
| 11 | QR ticket enters Settle screen | translateY, opacity | +16pt/0 → 0/1 | `.snappy(duration: 0.3)` | 0 | yes | none | Cross-fade only, no translate |
| 12 | Toggle "Simplify debts" (Balances) | knob translateX, track colour | off → on | `.spring(response: 0.25, dampingFraction: 0.7)` | 0 | yes | `.sensoryFeedback(.selection, trigger: simplify)` | Knob snaps to new position instantly |
| 13 | Offline banner appears (Expense/Balances P4) | translateY, opacity | -100%/0 → 0/1 | `.snappy(duration: 0.25)` | 0 | yes | none | Cross-fade only |

## Haptics map
| Event | `SensoryFeedback` |
|---|---|
| Capture receipt | `.impact(weight: .medium)` |
| Chip selected/deselected | `.selection` |
| Split mode changed | `.selection` |
| Keypad digit entered | `.selection` |
| Mark as paid confirmed | `.success` |
| Simplify debts toggled | `.selection` |

No haptic on passive scroll, on the receipt-printing stagger itself (haptic would fire 5× per capture and feel noisy), or on every keypad digit beyond the single `.selection` already listed.

## Run c
# motion-c.md — run c

One row per animation. Durations/easing are the ios-native tokens (`--motion-fast` 120ms,
`--motion-base` 250ms, `--motion-slow` 400ms, `--ease-standard`, `--ease-spring`). Every row
collapses under Reduce Motion via the tokens.css `@media (prefers-reduced-motion: reduce)` rule
(already zeroes all transition/animation durations); rows below only call out what the
*static* fallback looks like, since "duration 0" alone can still read as a jump-cut on a
property that was never meant to be seen as a state (e.g. a sliding-in banner).

| Trigger | Property | From → to | SwiftUI animation | Delay | Interruptible | Haptic | Reduce Motion fallback |
|---|---|---|---|---|---|---|---|
| Amber CTA (`cta-lantern`) appears on screen load (paywall Continue, export Export, widgets "Thêm khoản chi") | opacity, translateY | `0, 10px` → `1, 0` | `.spring(response: 0.4, dampingFraction: 0.78)` via `.transition(.move(edge:.bottom).combined(with:.opacity))` | 0ms | yes | none (entrance, not an action) | renders in final state immediately, no slide |
| Amber CTA press | scale, shadow depth | `1` → `0.97`, raised shadow → flat shadow | `.buttonStyle` with `withAnimation(.easeOut(duration: 0.12))` on `isPressed` | 0ms | yes | `.sensoryFeedback(.impact(weight: .light), trigger: isPressed)` | scale/shadow change still applies (120ms is already imperceptible as motion; this is a state cue, not decorative) |
| Filter chip / plan card / export card selection change | background-color, border-color | `--fill-2` → `--surface` + `--elev-ring`; plan/export card transparent border → `--amber` | `.animation(.snappy(duration: 0.2), value: selection)` | 0ms | yes | `.sensoryFeedback(.selection, trigger: selection)` | colour swap still applies instantly |
| Tab bar selection (Groups / Activity / Settings) | scale, color | `1` → `0.94` on tap, `--meta` → `--accent` | `.symbolEffect(.bounce, value: selection)` + `.animation(.snappy)` on tint | 0ms | yes | `.sensoryFeedback(.selection, trigger: selection)` | tint swap only, no bounce |
| FAQ row disclosure (`help.p2`) | rotation (chevron), height (answer reveal) | chevron `0deg → 180deg`; answer `height:0 → auto`, `opacity:0 → 1` | `.contentTransition(.symbolEffect)` on chevron + `withAnimation(.easeInOut(duration: 0.25))` on `DisclosureGroup` expansion | 0ms | yes | none | answer appears/disappears without the slide, chevron flips instantly |
| Offline banner appears (activity.p4, settings.p4) | translateY, opacity | `-12px, 0 opacity` → `0, 1 opacity` | `.transition(.move(edge: .top).combined(with: .opacity))`, `.animation(.snappy(duration: 0.25))` | 0ms | yes | none | banner present immediately, no slide-down |
| List row press (any `.row`) | background-color | `transparent` → `--fill-1` | native `Button` + `List` row highlight, no custom code needed | 0ms | yes | none (system default) | unchanged — this is already an instant colour swap |
| Search field focus (activity.p2 search) | background-color, box-shadow | `--fill-3` → `--fill-2` fill, focus ring `0 → 3px var(--focus-ring)` | `.animation(.easeOut(duration: 0.12), value: isFocused)` | 0ms | yes | none | unchanged |
| Paywall presentation (`.fullScreenCover`) | whole screen | slide up from bottom | system `.fullScreenCover` transition | 0ms | no (system-owned) | none | system already respects Reduce Motion for its own transition |
| Export sheet presentation (`.sheet`) | whole sheet | slide up from bottom, scrim fade `0 → 1` | system `.sheet` transition | 0ms | no (system-owned) | none | system already respects Reduce Motion |
| Settled/paid state in Activity (settlement rows, e.g. "An trả Chi") | none decorative — colour + arrow icon only, no motion | — | — | — | — | `.sensoryFeedback(.success)` fires once when a payment is marked paid from the originating Settle screen (out of this run's scope; the Activity row itself is read-only history) | n/a |
| Widget content refresh (`widgets.p2`/`p6`) | none — WidgetKit timelines re-render fully on each reload, no in-widget transition is drawn by the app | — | — | — | — | none | n/a — widgets never animate their own content changes |

## Haptics map (additions to the table above, by event)

- Primary CTA tap (Continue / Export / Add expense) → `.sensoryFeedback(.impact(weight: .light), trigger:)`.
- Filter / plan / export-card selection change → `.sensoryFeedback(.selection, trigger:)`.
- Tab bar switch → `.sensoryFeedback(.selection, trigger:)`.
- Toggle flipped (Settings, not shown in these frames but same control family as `components.html`) → `.sensoryFeedback(.selection, trigger:)`.
- Never on passive scroll, FAQ disclosure, or banner appearance — matches the "no haptic on
  passive scroll or every tap" rule.

## v2 additions
- Item edit / charges / breakdown sheets: `.sheet` default spring, detent large; line total uses `.contentTransition(.numericText())` as qty or unit price changes; Apply/Lưu enables with `.snappy`.
- Low-confidence row: amber bar fades in 120 ms with the receipt print-in; fixing a row cross-fades the badge out; `sensoryFeedback(.success)` when the mismatch reaches 0. Reduce Motion: no fade, instant.
- Rounding note: no animation; breakdown totals use numericText when charges change.
- Merge: rows cross-fade, merged person's avatar slides into the target (0.25 s `.snappy`); Reduce Motion: cross-fade only. Haptic `.warning` on the destructive confirm.
- Mark as paid: stamp (existing) after confirm; Undo toast slides up 250 ms, auto-dismiss 5 s (pauses when VoiceOver focuses it).
- Settings toggles: system toggle, `sensoryFeedback(.selection)`.
