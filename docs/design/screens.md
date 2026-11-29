# screens.md — SPEC screen -> feature folder, route, frames
Frames: `screens/<frame>.png` (3x, device only) rendered from `frames/screens/<frame>.html` (OpenDesign project splitbill-1596, runs a/b/c/d). Perspective coverage and n/a reasons: `states.md`.

| # | SPEC screen | Feature folder | Route | Tab | Frames |
|---|---|---|---|---|---|
| 1 | Onboarding (3 pages) | App/Features/Onboarding | AppCover.onboarding | none | onboarding-1/2/3.p2, onboarding-*.p6, onboarding-1.p5 |
| 2 | Groups list | App/Features/Groups | root | MainTab.groups | groups.p1-p6 |
| 3 | Group detail | App/Features/Groups | AppRoute.group(id) | groups | group-detail.p1-p6 |
| 4 | Create/Edit group | App/Features/Groups | AppSheet.groupEdit | groups | group-edit.p2/p4/p6 (+p3/p5 if run d added) |
| 5 | Scan receipt | App/Features/Scan | AppCover.scan | none | scan.p2-p6, scan-reading.p2(+p6) |
| 6 | Receipt review | App/Features/Scan | in scan cover stack | none | review.p2-p6 |
| 7 | Assign items | App/Features/Scan | in scan cover stack | none | assign.p1-p6 |
| 8 | Expense detail/edit | App/Features/Expense | AppRoute.expense(id) / AppSheet.expenseEdit | groups | expense-detail.p2(+p6), expense.p3-p6 |
| 9 | Add manual expense | App/Features/Expense | AppSheet.expenseNew | groups | expense.p2 (keypad) |
| 10 | Balances | App/Features/Balances | AppRoute.balances(group) | groups | balances.p1-p6 |
| 11 | Settle up (VietQR) | App/Features/Settle | AppRoute.settle(debt) | groups | settle.p2-p6, settle-paid.p2(+p6) |
| 12 | Share/Invite | App/Features/Groups | AppSheet.invite | groups | invite.p2/p6 |
| 13 | Activity/History | App/Features/Activity | root | MainTab.activity | activity.p1-p6, activity.p3-noresults |
| 14 | Member/Person detail | App/Features/Groups | AppRoute.person(id) | groups | person.p2/p6 |
| 15 | Paywall | App/StoreKit (PaywallHostView) | AppCover.paywall | none | paywall.p1-p6 |
| 16 | Settings, Help, About | App/Features/Settings, Help | root / AppRoute.help / .about | MainTab.settings | settings.p1-p6, help.p2/p5/p6, about.p2/p5/p6 |
| 17 | Widgets + App Intent | Widgets target | n/a | n/a | widgets.p2/p6 |
| 18 | Export (Pro) | App/Features/Export | AppSheet.export | groups | export.p2-p6 |

Gap table: see handoff.json `unresolved`.
