# CHANGES (audit 2026-12-17): defect -> fix
Sources audited: 91 legacy frames in `screens/`, the UI_GALLERY export (`build/gallery-export`, 20 screens x light/dark, built app), AGENTS.md non-negotiables. "App" = defect seen in the built app gallery; "Design" = in the old frames.

## Defects and fixes
| # | Where | Defect | Fix (file) |
|---|---|---|---|
| 1 | App: group detail, balances, person, settle, help, expense detail, settings | Floating tab bar covers rows on pushed screens | Rule: tab bar only on roots, hidden on pushed screens, bottom inset (DESIGN.md v2 #1) |
| 2 | App: assign tray | Per-person amounts truncated ("107.12") | Tray scrolls horizontally, vertical at AX (DESIGN.md #2) |
| 3 | App: Lưu / Tạo / Xong / Đã trả | Disabled = amber at low opacity, unreadable | Disabled style fill-2 + fg-2 (DESIGN.md #3); shown in split-adjust.p3 |
| 4 | App: group-edit, settings, expense form | Placeholders almost invisible | `--meta` placeholders + hint (DESIGN.md #4) |
| 5 | App: review | Tiny receipt text, per-row minus buttons with no edit affordance, no qty edit | Row tap edit, swipe/menu delete, SL column; review-edit.p2/p6, review-lowconf.p3 |
| 6 | App: paywall | Empty plan area + system English "Subscription Unavailable" | Localized store-unavailable state with Try again (DESIGN.md #12; frame paywall.p4 stays the reference) |
| 7 | App: settings | No Restore purchases row visible (3.1.1), no data/privacy row | settings-legal.p2/p6, data-privacy.p2/p6 |
| 8 | Design: invite sheet | No dimmed parent, content under status bar, invented URL | Rebuilt invite.p2/p6, `inv.syncOff` replaces URL |
| 9 | Design: group-edit | "Tỉ lệ chia" wraps one word per line | group-edit.p2/p5/p6 redrawn; household.p2/p5/p6 |
| 10 | Design: person, group detail, balances | Overlapping avatar stacks | person.p2/p5/p6 redrawn, no avatar stacks in headers; members.p2 single avatars |
| 11 | Design: P5 frames | Not at AX sizes | *.p5 frames added for all new/redrawn screens (states.md v2.1) |
| 12 | Design: onboarding P6, many n/a reasons | Derived mechanically / weak n/a | Corrected in states.md header; redraw todo |
| 13 | Design: strings | Invented copy (invite URL, "(demo)", ellipsis loading) | Listed in handoff/DESIGN #14; invite fixed, rest todo |
| 14 | Design: assign.p2 | Per-person amounts do not add to the total (items missing) | assign.p2/p5/p6 redrawn: all items shared by 5 = 153.454 ₫ each, sums to 767.270; tray scrolls horizontally; breakdown uses verified allocation |
| 15 | Design: tab bar in frames | Flat web bar, not Liquid Glass | `.tabf` glass pill in settings-legal; others todo |
| 16 | Design: paywall | Disclosure collides with home indicator, footer cramped | paywall.p2/p5/p6 redrawn (disclosure above home indicator, restore/terms/privacy footer); paywall.p4 localized unavailable state |

## Missing screens drawn (all light+dark unless noted)
OCR: review-edit, review-lowconf.p3 (en 390), review-empty, scan-retry (blur/partial). Charges: split-adjust (+p3 error), split-breakdown (rounding remainder). Members: members (+p5 AX), member-menu, member-merge, household, member-remove.p4. Debts: balances-explain. Settle: settle-error.p4, settle-confirm. Privacy: data-privacy, settings-legal. Store: store/storyboard.md, captions vi/en, assets.md.

## Owner decision applied (2026-12-17)
Analytics + Crashlytics ON by default, disclosed in onboarding page 3 (`onb.3.privacy`), Settings and policy, opt-out toggles, no IDFA, no PII. `dp.*` rewritten; ASC answers in `store/app-privacy.md`.

## Not done / needs a decision
- Still legacy (not redrawn): onboarding P5/P6 frames, #12/#13 residue (other frames with demo copy), #15 flat tab bar in old frames; contrast not measured per pixel; HIG/aesthetic rubric not re-scored (acceptance.json stays fail).
- Engine gaps for engineering: OCR confidence, discount guard, Equal charge distribution not supported (design shows proportional only).
- New frames were built directly from tokens (generator in scratchpad, not committed), not by an OpenDesign run (MCP unavailable this session).

## Household weight (owner decision 2026-12-17)
Weight stays per member, step 0.5 (e.g. child 0.5). household.p2/p5/p6 redrawn with a stepper on each person row; the household-level weight stepper and `mem.hh.out` were removed; `mem.weight.hint` and `mem.hh.sub` rewritten.
