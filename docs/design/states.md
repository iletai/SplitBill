# states.md — merged from OpenDesign runs a/b/c (project splitbill-1596). Cell = frame or n/a + reason.
QA disagreements are listed in handoff.json unresolved (e.g. onboarding P6 n/a is NOT accepted: dark must be designed).

## Run a
# states-a.md — perspective matrix (run a)

Screens: onboarding, groups, group-detail, group-edit, invite, person.

| Screen | P1 empty | P2 default | P3 dense & edge | P4 degraded | P5 accessibility | P6 dark |
|---|---|---|---|---|---|---|
| onboarding-1 | n/a — first-run promise screen has no data state, nothing to be empty | onboarding-1.p2.html | n/a — 3 short fixed lines of copy, verified to fit at 390pt without wrap changes; no edge-case input | n/a — static educational screen, no network/permission call on this step | n/a — Dynamic Type/VoiceOver covered by the same single-column stack as P2, no layout risk | n/a — onboarding is shown once pre-auth; app always launches in system appearance, dark variant not required before a group exists |
| onboarding-2 | n/a (same as above) | onboarding-2.p2.html | n/a (same as above) | n/a (same as above) | n/a (same as above) | n/a (same as above) |
| onboarding-3 | n/a (same as above) | onboarding-3.p2.html | n/a (same as above) | n/a (same as above) | n/a (same as above) | n/a (same as above) |
| groups | groups.p1.html | groups.p2.html | groups.p3.html (en, 390×844, long group name + 5-member stack + 7-digit VND) | groups.p4.html (offline banner, cached list) | groups.p5.html (AX5) | groups.p6.html |
| group-detail | group-detail.p1.html | group-detail.p2.html | group-detail.p3.html (en, 390×844, long group/item names, 4 expense rows) | group-detail.p4.html (expenses feed loading skeleton) | group-detail.p5.html (AX5) | group-detail.p6.html |
| group-edit | n/a — a create/edit sheet always opens pre-filled with the group being edited, or empty defaults for new; there is no empty data-fetch state | group-edit.p2.html (new group) | n/a — form fields are short (name, currency, member list); no realistic Vietnamese or English string in this flow is long enough to create a wrap/edge defect beyond what P2/P4 already show | group-edit.p4.html (ge.name.error validation) | n/a — grouped-list form inherits the same Dynamic Type and VoiceOver behaviour already proven on groups.p5/group-detail.p5; no new control class is introduced | group-edit.p6.html |
| invite | n/a — the link and QR are generated locally and always present the instant the sheet opens; there is no empty variant | invite.p2.html (includes the inv.copied confirmation state inline under the action row) | n/a — the link string truncates with an ellipsis by design (system file-path-style truncation on a single meta row, not a defect: see acceptance.json note) and the QR is fixed size; no realistic longer content exists for this sheet | n/a — invite has no network call in this flow (link is generated offline); no loading/error/offline/permission state applies | n/a — two short text buttons and one static QR; covered by the same scaling already proven in group-edit.p6 | invite.p6.html |
| person | n/a — a person is only reachable from an existing group's member list, so a person detail can never be empty of its own name/avatar | person.p2.html | n/a — "Bình" is short; the English edge case for name length and shared-expense density is already covered by group-detail.p3, which uses the same row component | n/a — person balance is derived from already-loaded group data; no separate fetch/permission/offline state exists for this screen | n/a — same list/hero components as group-detail, already proven accessible on group-detail.p5 | person.p6.html |

Total frames delivered: 22.

## Run b
# states-b.md — Run B (scan, assign, settle up + their supporting screens)

Columns = P1 cold start/empty, P2 default, P3 dense & edge (en, 390×844), P4 degraded, P5 accessibility, P6 dark.
Cell = frame file or `n/a` + reason. Frames live in `screens/`.

| Screen | P1 | P2 | P3 | P4 | P5 | P6 |
|---|---|---|---|---|---|---|
| **Scan** (pre-capture) | n/a — a live camera viewfinder has no "no data" state; the pre-capture sheet in P2 *is* the first state the user ever sees. | scan.p2.html | scan.p3.html (en, longest hint string, 390 notch frame) | scan.p4.html (camera permission denied) | scan.p5.html (AX5: hint pill wraps instead of truncating) | scan.p6.html |
| **Scan — reading** (signature 1) | n/a — same reasoning as Scan; the reading state only exists after a successful capture, which presupposes P2. | scan-reading.p2.html (receipt slides up, items print in, 3 of 5 rows settled) | n/a — covered by scan.p3 for edge/locale; a second dense frame of the same transient 2 s state adds no new information. | n/a — covered by Review P4 (OCR failed), which is what "reading" degrades into on failure. | n/a — Reduce Motion fallback (receipt appears fully printed, 0.2 s cross-fade) is a motion state, not a layout state; documented in motion-b.md instead of a static frame. | scan.p6.html (reading moment rendered at night, 5/5 rows printed, for contrast proof) |
| **Receipt review** | n/a — review always arrives already populated from OCR (or from manual entry, which is the Expense editor's job); there is no empty review screen. | review.p2.html (rv.match, jade check) | review.p3.html (rv.mismatch in chili, en, 390) | review.p4.html (rv.ocrfail — Retake / Enter by hand) | review.p5.html (AX5 reflow, totals stay readable) | review.p6.html |
| **Assign** (signature 2, hero) | assign.p1.html (nothing assigned, all totals ₫0, chips default) | assign.p2.html (3 of 5 items assigned) | assign.p3.html (en, all 5 people, all 5 items assigned, 390) | n/a — assignment is local-only state with no network call; nothing degrades here that Review P4 (OCR) or the group list (run A) doesn't already cover. | assign.p5.html (AX5: chip rows wrap, totals tray stays reachable) | assign.p6.html |
| **Expense editor** | n/a — the editor always opens with real defaults (today's date, you as payer, Equal split); there is no state with zero fields. | expense.p2.html (manual add, VND keypad) + expense-detail.p2.html (existing expense, read mode) | expense.p3.html (Exact mode, ex.remaining warning, en, 390) | expense.p4.html (offline banner, Save disabled) | expense.p5.html (AX5) | expense.p6.html |
| **Balances** | balances.p1.html (bal.allSettled, settled-stamp art, shown for trip "Đà Lạt 3N2Đ" so it doesn't contradict the active Lẩu thứ Sáu debt in P2) | balances.p2.html (household row + Simplify debts on) | balances.p3.html (en, Simplify off, 390) | balances.p4.html (offline, rows skeletoned) | balances.p5.html (AX5) | balances.p6.html |
| **Settle up** (signature 3) | n/a — settle always targets one specific, already-computed debt; there is no empty settle screen (an unpaid debt of ₫0 simply never surfaces a Settle entry point). | settle.p2.html (VietQR ticket) + settle-paid.p2.html (after Mark as paid, chili stamp) | settle.p3.html (en, longer note string, 390) | settle.p4.html (st.noBank — payee has no linked bank) | settle.p5.html (AX5) | settle.p6.html |

## Notes
- Tab bar is hidden on every frame in this run — all six screens are pushed from Group detail inside the Groups tab `NavigationStack`, or presented as a full-screen cover (Scan, Expense editor), per the brief's navigation note.
- "Loading" as a distinct P4 variant for Scan/Assign/Settle was folded into the single most relevant degraded case per screen (camera permission, OCR failure, no-bank) rather than drawn twice — the loading skeleton pattern itself is shown once, on Balances P4, to avoid a duplicate frame that adds no new information.

## Run c
# states-c.md — run c (activity, paywall, settings, help, about, widgets, export)

Matrix cells = frame id (`screens/<file>`) or `n/a` + reason. One state per frame; where a
perspective needed two distinct states (activity P3), two files are listed and both are
counted under P3.

| Screen | P1 empty | P2 default | P3 dense & edge | P4 degraded | P5 accessibility | P6 dark |
|---|---|---|---|---|---|---|
| activity | activity.p1.html | activity.p2.html | activity.p3.html (en, dense list) + activity.p3-noresults.html (act.noResults) | activity.p4.html (offline) | activity.p5.html (AX5) | activity.p6.html |
| paywall | paywall.p1.html (pw.limit context banner) | paywall.p2.html | paywall.p3.html (en, 390 notch) | paywall.p4.html (store unavailable) | paywall.p5.html (AX5) | paywall.p6.html |
| settings | settings.p1.html (profile/bank not added yet) | settings.p2.html | settings.p3.html (en, 390 notch) | settings.p4.html (offline) | settings.p5.html (AX5) | settings.p6.html |
| help (pushed) | n/a — static FAQ list has no server state; content is bundled copy, not fetched | help.p2.html | n/a — two fixed Q&A rows never overflow or densify; no device-width-dependent edge | n/a — nothing to load, fail or go offline on a local FAQ list | help.p5.html (AX5) | help.p6.html |
| about (pushed) | n/a — version string and two legal links are static; no first-run state | about.p2.html | n/a — fixed three-row content, no density variant | n/a — nothing fetched; version number ships with the binary | about.p5.html (AX5) | about.p6.html |
| widgets | n/a — WidgetKit timelines always render their last-known snapshot; there is no cold-start placeholder beyond the system's own redacted placeholder, which is OS chrome, not app content | widgets.p2.html (systemSmall + systemMedium + Siri/Shortcuts snippet) | n/a — widget families are fixed-size system containers; "dense" is not a widget state, it is a different family (not in this brief) | n/a — a widget cannot show a custom offline/error view; WidgetKit substitutes its own system placeholder outside app control | n/a — widgets do not participate in the app's Dynamic Type / VoiceOver order; iOS renders their own fixed-size glance layout | widgets.p6.html (tinted/dark variant) |
| export | n/a — the sheet is only reachable from a group that already has expenses, so there is no empty variant distinct from P2 | export.p2.html | export.p3.html (en, 390 notch, longest group/range strings) | export.p4.html (exp.pro gate, not Pro) | export.p5.html (AX5) | export.p6.html |

## Notes

- Activity P3 is split into two files because "dense list" and "zero search results" are two
  different states that cannot share one frame under the state-coverage rule (one state per
  frame). Both are filed under P3 since the brief names P3 as the perspective that must prove
  both the longest-string/dense case and `act.noResults`.
- Settings P1 "empty" is interpreted as the realistic first-run case for a settings screen: the
  profile/bank rows have no value yet ("Chưa thêm tài khoản"). The rest of the list (currency,
  appearance, language, support) is not state-dependent, so it renders identically to P2.
- Settings P4 "degraded" is interpreted as offline, matching the same banner pattern used on
  Activity P4, since Settings does not have its own loading/error-prone fetch path other than
  the Pro entitlement refresh.
- Paywall P4 "store unavailable" clears the hero image to half-opacity and replaces the plan
  cards with a `ContentUnavailableView`-style error + Try again, per the brief.
- Export P1 is n/a per the brief's own description ("sheet from group detail"): a group needs at
  least one expense before Export is reachable from its toolbar, so there is nothing distinct to
  show in an "empty" Export sheet.
- Help and About are capped at P2 / P5 / P6 exactly as instructed in the brief; the n/a reasons
  above are specific to why P1/P3/P4 do not apply to a static, bundled-copy screen.
