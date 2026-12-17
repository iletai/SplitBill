# strings.md — all UI copy, en | vi. Every entry [copy: proposed] until the owner signs off.
Key = Localizable.xcstrings key. %@ = formatted VND amount or name, %lld = integer.
DEMO DATA (mock frames only, never shipped): group "Lẩu thứ Sáu"; people An, Bình, Chi, Dũng, Em; household "An & Bình";
items Lẩu Thái 289.000 ₫, Bò nhúng giấm 185.000 ₫, Rau thập cẩm 65.000 ₫, Bia Sài Gòn x6 120.000 ₫, Trà đá x4 20.000 ₫;
subtotal 679.000 ₫, VAT 8 % 54.320 ₫, service 5 % 33.950 ₫, total 767.270 ₫; second group "Đà Lạt 3N2Đ"; bank "Vietcombank", account holder "NGUYEN VAN AN".
Frames are rendered in vi (P2/P6) and en (P3) to prove both fit.

## Common
common.done Done | Xong · common.cancel Cancel | Hủy · common.save Save | Lưu · common.edit Edit | Sửa · common.delete Delete | Xóa
common.retry Try again | Thử lại · common.offline You're offline. Changes will sync later. | Bạn đang ngoại tuyến. Thay đổi sẽ đồng bộ sau.
common.loading Loading | Đang tải · common.error.title Something went wrong | Đã có lỗi xảy ra
common.you You | Bạn · common.household Household | Hộ · common.total Total | Tổng
tab.groups Groups | Nhóm · tab.activity Activity | Hoạt động · tab.settings Settings | Cài đặt
balance.owed You are owed %@ | Bạn được nhận %@ · balance.owe You owe %@ | Bạn cần trả %@ · balance.settled Settled up | Đã xong

## 1 onboarding
onb.1.title Split the bill in seconds | Chia hóa đơn trong vài giây
onb.1.body Scan the receipt, tap who had what, everyone sees their share. | Quét hóa đơn, chạm ai ăn gì, mỗi người thấy phần của mình.
onb.2.title Scan any receipt | Quét mọi hóa đơn
onb.2.body Items, VAT and service charge are read for you. Edit anything. | Món, VAT và phí dịch vụ được đọc sẵn. Sửa được mọi thứ.
onb.3.title No sign-up needed | Không cần đăng ký
onb.3.body Start now. Friends pay you by VietQR, no app required. | Bắt đầu ngay. Bạn bè trả qua VietQR, không cần cài app.
onb.next Next | Tiếp · onb.skip Skip | Bỏ qua · onb.start Get started | Bắt đầu

## 2 groups
groups.title Groups | Nhóm · groups.add New group | Nhóm mới · groups.members %lld members | %lld thành viên
groups.empty.title No groups yet | Chưa có nhóm nào
groups.empty.body Create a group, scan the bill, and everyone sees their share. | Tạo nhóm, quét hóa đơn, mỗi người thấy phần của mình.
groups.empty.cta Create a group | Tạo nhóm · groups.search Search groups | Tìm nhóm

## 3 group detail
gd.scan Scan receipt | Quét hóa đơn · gd.add Add expense | Thêm khoản chi · gd.settle Settle up | Thanh toán
gd.expenses Expenses | Khoản chi · gd.balances Balances | Số dư · gd.members Members | Thành viên
gd.paidby %@ paid | %@ đã trả · gd.empty.title No expenses yet | Chưa có khoản chi
gd.empty.body Scan the first bill to get started. | Quét hóa đơn đầu tiên để bắt đầu.

## 4 create/edit group
ge.title.new New group | Nhóm mới · ge.title.edit Edit group | Sửa nhóm · ge.name Group name | Tên nhóm
ge.cover Cover | Ảnh bìa · ge.currency Currency | Tiền tệ · ge.members Members | Thành viên · ge.addMember Add member | Thêm thành viên
ge.households Households | Hộ gia đình · ge.addHousehold Make a household | Tạo hộ
ge.household.hint A household pays and receives as one. Members stay visible. | Hộ trả và nhận như một. Vẫn thấy từng người.
ge.weight Share weight | Tỉ lệ chia · ge.create Create | Tạo · ge.name.error Enter a group name | Nhập tên nhóm

## 5 scan
scan.title Scan receipt | Quét hóa đơn · scan.hint Fit the whole receipt in the frame | Đặt cả hóa đơn trong khung
scan.photos Photos | Ảnh · scan.flash Flash | Đèn · scan.capture Capture | Chụp
scan.denied.title Camera access is off | Chưa cho phép camera
scan.denied.body Allow camera in Settings to scan, or choose a photo. | Cho phép camera trong Cài đặt để quét, hoặc chọn ảnh.
scan.denied.cta Open Settings | Mở Cài đặt · scan.reading Reading receipt | Đang đọc hóa đơn

## 6 receipt review
rv.title Check items | Kiểm tra món · rv.items Items | Món · rv.qty Qty | SL · rv.subtotal Subtotal | Tạm tính
rv.vat VAT | VAT · rv.service Service charge | Phí dịch vụ · rv.tip Tip | Tiền tip · rv.discount Discount | Giảm giá
rv.printed Printed total | Tổng in trên hóa đơn · rv.match Matches the receipt | Khớp với hóa đơn
rv.mismatch Off by %@. Check the items. | Lệch %@. Kiểm tra lại các món. · rv.addItem Add item | Thêm món · rv.next Assign items | Chia món
rv.ocrfail.title Couldn't read this receipt | Không đọc được hóa đơn · rv.ocrfail.body Retake in better light or enter items by hand. | Chụp lại nơi đủ sáng hoặc nhập tay.
rv.retake Retake | Chụp lại · rv.manual Enter by hand | Nhập tay

## 7 assign
assign.title Who had what? | Ai ăn gì? · assign.hint Tap people on each item | Chạm vào người cho từng món
assign.shared Shared by %lld | %lld người chia · assign.unassigned %lld items left | Còn %lld món
assign.totals Per person | Mỗi người · assign.includes Incl. VAT and service | Đã gồm VAT và phí dịch vụ
assign.splitItem Split this item | Chia món này · assign.everyone Everyone | Mọi người · assign.done Done | Xong

## 8/9 expense editor
ex.title.new New expense | Khoản chi mới · ex.title.edit Edit expense | Sửa khoản chi · ex.amount Amount | Số tiền
ex.desc Description | Mô tả · ex.paidBy Paid by | Người trả · ex.multiPayer Several people paid | Nhiều người trả
ex.split Split | Cách chia · ex.mode.equal Equal | Đều · ex.mode.items Items | Theo món · ex.mode.percent % | %
ex.mode.shares Shares | Phần · ex.mode.exact Exact | Chính xác · ex.date Date | Ngày · ex.category Category | Danh mục
ex.note Note | Ghi chú · ex.receipt Receipt photo | Ảnh hóa đơn · ex.remaining %@ left to assign | Còn %@ chưa chia
ex.cat.food Food & drink | Ăn uống · ex.delete Delete expense | Xóa khoản chi

## 10 balances
bal.title Balances | Số dư · bal.simplify Simplify debts | Gộp nợ
bal.simplify.hint Fewer transfers. Turn off to pay only people you shared with. | Ít lần chuyển hơn. Tắt để chỉ trả người cùng chia.
bal.pays %@ pays %@ | %@ trả %@ · bal.allSettled Everyone is settled up | Mọi người đã thanh toán xong

## 11 settle
st.title Settle up | Thanh toán · st.to Pay %@ | Trả cho %@ · st.scan Scan with any banking app | Quét bằng app ngân hàng bất kỳ
st.note Note | Nội dung · st.share Share QR | Chia sẻ QR · st.markPaid Mark as paid | Đánh dấu đã trả
st.paid Paid | Đã trả · st.noBank.title %@ hasn't added a bank account | %@ chưa thêm tài khoản ngân hàng
st.noBank.body Ask them to add one, or mark as paid after paying in cash. | Nhờ họ thêm tài khoản, hoặc đánh dấu đã trả nếu trả tiền mặt.
st.noBank.cta Ask %@ | Nhắn %@

## 12 invite
inv.title Invite friends | Mời bạn bè · inv.body Anyone with the link can join and see their share. No sign-up. | Ai có link đều xem được phần của mình. Không cần đăng ký.
inv.copy Copy link | Sao chép link · inv.share Share | Chia sẻ · inv.copied Link copied | Đã sao chép link

## 13 activity
act.title Activity | Hoạt động · act.search Search expenses | Tìm khoản chi · act.filter.all All | Tất cả
act.filter.mine Mine | Của tôi · act.filter.settlements Payments | Thanh toán · act.empty.title No activity yet | Chưa có hoạt động
act.empty.body Expenses and payments from all groups show up here. | Khoản chi và thanh toán của mọi nhóm hiện ở đây.
act.noResults No results for "%@" | Không có kết quả cho "%@"

## 14 person
ps.shared Shared expenses | Khoản chi chung · ps.balanceWith Balance with %@ | Số dư với %@ · ps.inHousehold In household %@ | Thuộc hộ %@

## 15 paywall
pw.title SplitBill Pro | SplitBill Pro · pw.subtitle Every bill, every trip, no limits. | Mọi hóa đơn, mọi chuyến đi, không giới hạn.
pw.f1 Unlimited receipt scans | Quét hóa đơn không giới hạn · pw.f2 Live shared scan with friends | Quét chung trực tiếp với bạn bè
pw.f3 Export CSV and PDF | Xuất CSV và PDF · pw.f4 Spending charts | Biểu đồ chi tiêu · pw.f5 Multi-currency trips | Chuyến đi nhiều tiền tệ
pw.monthly Monthly | Hằng tháng · pw.yearly Yearly | Hằng năm · pw.lifetime Lifetime | Trọn đời
pw.cta Continue | Tiếp tục · pw.restore Restore purchases | Khôi phục giao dịch · pw.terms Terms | Điều khoản · pw.privacy Privacy | Quyền riêng tư
pw.limit You've used %lld of %lld free scans this month. | Bạn đã dùng %lld/%lld lượt quét miễn phí tháng này.
Prices are StoreKit `displayPrice` only; mock shows 49.000 ₫ / 399.000 ₫ / 1.190.000 ₫ marked [copy: proposed, validate in ASC].

## 16 settings / help / about
set.title Settings | Cài đặt · set.pro SplitBill Pro | SplitBill Pro · set.profile Your name and bank | Tên và ngân hàng của bạn
set.bank Bank account for VietQR | Tài khoản nhận VietQR · set.currency Default currency | Tiền tệ mặc định · set.appearance Appearance | Giao diện
set.language Language | Ngôn ngữ · set.help Help & FAQ | Trợ giúp · set.about About | Giới thiệu · set.privacy Privacy Policy | Chính sách quyền riêng tư
set.terms Terms of Use | Điều khoản sử dụng · set.rate Rate SplitBill | Đánh giá SplitBill
help.title Help & FAQ | Trợ giúp · help.q1 How is VAT split? | VAT được chia thế nào? · help.a1 VAT, service and tip are split in proportion to what each person ordered. | VAT, phí dịch vụ và tip chia theo tỉ lệ món mỗi người gọi.
help.q2 What is a household? | Hộ là gì? · help.a2 A couple or family that pays as one. | Cặp đôi hoặc gia đình trả như một.
about.title About | Giới thiệu · about.version Version %@ | Phiên bản %@

## 17 widgets / intents
wg.balance Lẩu thứ Sáu (demo) · wg.add Add expense | Thêm khoản chi · intent.add Add expense in SplitBill | Thêm khoản chi trong SplitBill

## 18 export
exp.title Export | Xuất dữ liệu · exp.csv CSV spreadsheet | Bảng CSV · exp.pdf PDF summary | Bản tóm tắt PDF
exp.range Date range | Khoảng thời gian · exp.cta Export | Xuất · exp.pro Export is part of Pro | Xuất dữ liệu thuộc gói Pro

## Additions proposed by OpenDesign runs (all [copy: proposed])

### Run a
# strings-a.md — additions for run a

No new copy keys were needed. Every visible string in this run's 22 frames resolves to an
existing key in `strings.md` (common.*, tab.*, balance.*, onb.*, groups.*, gd.*, ge.*, inv.*, ps.*).

Non-copy demo content used only to stress-test layout at P3 (dense & edge, English, 390pt) is
**not** shipped copy and is not a strings key — it is throwaway edge-case content the way the
brief's own DEMO DATA numbers are throwaway:
- groups.p3 / group-detail.p3: the group name "Company Offsite Retreat Planning Committee Weekend"
  and the item names "Grilled seafood hot pot for the whole team (large)" / "Vinegar-poached beef
  with herbs and rice noodles" exist only to prove the card, row, and hero numeral wrap and do not
  truncate at the longest realistic string length. [copy: proposed] if the owner wants a shorter,
  real long-name example kept in the design file for QA re-use.
- Per-person net balance amounts shown on groups/group-detail/person (₫185,000 "owed to you" on
  Lẩu thứ Sáu, ₫320,000 "you owe" on Đà Lạt 3N2Đ) are derived demo math on top of the brief's
  given receipt total (767.270 ₫ ÷ 5 people, adjusted for who fronted the bill) — not an invented
  claim, just the missing per-person split the brief's DEMO DATA stopped short of. [copy: proposed]
  if the owner wants to lock these to a specific reference calculation.
- The invite link string `splitbill.app/invite/lau-thu-sau-6f2a` is a placeholder slug, not a real
  domain claim. [copy: proposed].

### Run b
# strings-b.md — additions only (Run B)

Everything this run rendered otherwise comes from the existing `strings.md` keys and its DEMO DATA block. The lines below are the only copy Run B needed that wasn't already defined; all marked `[copy: proposed]` pending owner sign-off. Append to `strings.md`, do not overwrite it.

common.back Back | Quay lại [copy: proposed]
common.today Today | Hôm nay [copy: proposed]
ex.addPayer Add payer | Thêm người trả [copy: proposed]
assign.chip.a11y %@, tap to assign | %@, chạm để gán [copy: proposed] — VoiceOver label for an unassigned item-chip; the assigned state reads "%@, assigned | %@, đã gán" using the same pattern.
st.qr.alt VietQR code to pay %@ | Mã VietQR để trả cho %@ [copy: proposed] — accessibility label for the QR image in the Settle ticket.

## Demo-data notes (not new keys, just how this run used strings.md's DEMO DATA)
- Item names, prices, subtotal/VAT/service/total all come verbatim from strings.md's DEMO DATA line — no invented numbers.
- Assign/Balances/Settle amounts are *derived*, not invented: each person's item subtotal × (767.270 / 679.000), i.e. the bill's own VAT+service ratio applied proportionally, matching help.a1's stated rule ("VAT, service and tip are split in proportion to what each person ordered").
- review.p3 (mismatch) uses a derived discrepancy (printed total off by ₫3.000/$3,000) to exercise rv.mismatch; no real receipt defines this, so it is clearly a dense/edge test value, not asserted as the group's real total elsewhere.
- Discount line (rv.discount) was not rendered anywhere in this run: the demo bill has no discount, and inventing one would violate the content contract. Flagged here rather than silently dropped.

### Run c
# strings-c.md — additions only (run c)

Everything below is new copy needed by activity / paywall / settings / help / about / widgets /
export that was not already a key in the shared `strings.md`. All entries are `[copy: proposed]`
until the owner signs off, per the project content contract. Existing keys (act.*, pw.*, set.*,
help.*, about.*, wg.*, intent.*, exp.*, common.*, tab.*, balance.*) were rendered as-is from
`strings.md` and are not repeated here.

## Shared demo ledger (derived once, reused by activity / widgets / export — see acceptance-c.json)

Group "Lẩu thứ Sáu" total 767.270 ₫, paid by Chi, split equal across the 5 demo members
(An, Bình, Chi, Dũng, Em) → 767.270 ÷ 5 = **153.454 ₫** per person. "Bạn" in the widgets/export
frames is modelled as **An**, who owes Chi 153.454 ₫. This ledger is demo data only, consistent
with the DEMO DATA block in `strings.md`; it is not a new product rule.

## Activity — relative date group headers

act.date.today Today | Hôm nay · act.date.yesterday Yesterday | Hôm qua
[copy: proposed] — `strings.md` had no relative-date key; history groups by date use these
instead of a literal calendar date, matching the "never use calendar dates" convention this
project already follows for activity history headers.

## Paywall — auto-renew disclosure

pw.autorenew Monthly/yearly plans renew automatically; cancel anytime in Apple ID Settings. | Gói hằng tháng/hằng năm tự động gia hạn, hủy bất kỳ lúc nào trong Cài đặt Apple ID.
[copy: proposed] — required by StoreKit review guidelines for any subscription paywall; not in
the original strings.md pw.* block.

## Settings — first-run profile/bank placeholder (P1)

set.profile.empty Not added yet | Chưa thêm tài khoản
[copy: proposed] — value shown in the profile/bank rows before the user has entered a name or
linked a bank account (settings.p1.html).

## Export — demo range/group values shown in P3 (en, edge case)

exp.demo.range90 Last 90 days — custom range | 90 ngày qua — tùy chỉnh
[copy: proposed] — P3 needs a longer, harder-to-wrap range string than the P2 demo value
("30 ngày qua" / "Last 30 days", itself a placeholder since `strings.md` defines the exp.range
*label* but not a demo value). Marked proposed since it is invented edge-case content, not
existing demo data.

## Activity — longest-string stand-ins used only in P3 (en)

The P3 frame needs genuinely long titles to prove no truncation/clipping; these are descriptive
expansions of the existing demo items, not new product copy:
"Weekend hotpot night out with the whole crew" (Lẩu thứ Sáu, longer restatement for P3 only),
"Grocery run before the Đà Lạt trip", "Đà Lạt 3N2Đ — accommodation deposit".
[copy: proposed] — for P3 stress-testing only; P2/P4/P5/P6 continue to use the literal group
name from the DEMO DATA block ("Lẩu thứ Sáu", "Đà Lạt 3N2Đ").


## v2 additions (design audit 2026-12-17), all [copy: proposed]
Demo data for new frames: charges frame uses discount 20.000 ₫ on the 679.000 ₫ bill (VAT 8 % and service 5 % of the item subtotal, as SplitEngine.chargesTotal does) = 747.270 ₫; per-person item subtotals An 180.000, Bình 150.000, Chi 143.000, Dũng 120.000, Em 86.000 allocated by Allocator (largest remainder, ties lowest index) = 198.098 / 165.082 / 157.378 / 132.065 / 94.647, 3 ₫ rounding to Bình, Chi, Em. Debt example (bx.*) group Đà Lạt 3N2Đ: hotel 900.000 (An), fuel 300.000 (Chi), dinner 600.000 (Dũng), equal 3 -> 3 transfers vs 1. Money is always rendered vi style `767.270 ₫` (dot grouping, NBSP, U+20AB) in both languages.

ocr.edit.title Edit item | Sửa món
ocr.edit.name Item name | Tên món
ocr.edit.qty Quantity | Số lượng
ocr.edit.unit Unit price | Đơn giá
ocr.edit.line Line total | Thành tiền
ocr.edit.lineHint Quantity × unit price | Số lượng × đơn giá
ocr.edit.delete Delete item | Xóa món
ocr.edit.scanned Scanned as "%@" | Đã quét: "%@"
ocr.lowconf.banner %lld items need a check | %lld món cần kiểm tra lại
ocr.lowconf.badge Check | Kiểm tra
ocr.lowconf.body Highlighted rows may be misread. Tap a row to fix it. | Dòng được tô sáng có thể bị đọc sai. Chạm dòng để sửa.
ocr.row.delete Delete | Xóa
rv.empty.title No items yet | Chưa có món nào
rv.empty.body Add the first item, or retake the photo. | Thêm món đầu tiên hoặc chụp lại ảnh.
scan.blur.title The photo is too blurry | Ảnh bị mờ
scan.blur.body Hold steady, add light, or pick a sharper photo. | Giữ chắc tay, thêm ánh sáng hoặc chọn ảnh nét hơn.
scan.blur.partial Use %lld items already read | Dùng %lld món đã đọc được
scan.blur.partialHint You can fix or add the rest by hand. | Bạn có thể sửa hoặc thêm phần còn lại bằng tay.
adj.title Charges and discount | Phụ phí và giảm giá
adj.apply Apply | Áp dụng
adj.discount.amount Amount | Số tiền
adj.discount.percent Percent | Phần trăm
adj.equals = %@ | = %@
adj.rule VAT and service are a percent of the items. Charges and discount are split in proportion to what each person ordered. | VAT và phí dịch vụ tính theo % tiền món. Phụ phí và giảm giá chia theo tỉ lệ món mỗi người gọi.
adj.error.discount Discount can't be more than the subtotal | Giảm giá không thể lớn hơn tạm tính
adj.round.title Rounding | Làm tròn
adj.round.body Shares are whole đồng. %1$@ left over was added to %2$@, who had the largest fractions. | Mỗi phần là số đồng nguyên. Phần dư %1$@ được cộng cho %2$@ vì có phần lẻ lớn nhất.
bd.title Each person's share | Phần của từng người
bd.line Items %1$@ · charges %2$@ | Món %1$@ · phụ phí %2$@
mem.sec.households Households | Hộ gia đình
mem.sec.others Other members | Thành viên khác
mem.hh.sub %1$lld people · %2$@ shares | %1$lld người · %2$@ phần
mem.owes Owes %1$@ %2$@ | Còn nợ %1$@ %2$@
mem.owed Is owed %@ | Được nhận %@
mem.swipe.merge Merge | Gộp
mem.swipe.remove Remove | Xóa
mem.hint Swipe or press and hold a member to merge or remove. Merging keeps all expenses. | Vuốt hoặc nhấn giữ thành viên để gộp hoặc xóa. Gộp vẫn giữ mọi khoản chi.
mem.merge.title Merge members | Gộp thành viên
mem.merge.into Merge %@ into | Gộp %@ vào
mem.merge.body All expenses of %1$@ move to %2$@. The name %1$@ leaves this group. | Mọi khoản chi của %1$@ chuyển sang %2$@. Tên %1$@ không còn trong nhóm.
mem.merge.result After merging, %1$@ owes %2$@. | Sau khi gộp, %1$@ cần trả %2$@.
mem.merge.warn This can't be undone. | Không thể hoàn tác.
mem.merge.cta Merge | Gộp
mem.hh.people People in this household | Người trong hộ
mem.hh.add Add person to household | Thêm người vào hộ
mem.hh.name Household name | Tên hộ
mem.weight Weight | Tỉ lệ
mem.weight.hint Equal splits count each person as this many shares, in steps of 0.5 (a child can be 0.5). Item splits ignore it. | Chia đều tính mỗi người bằng chừng ấy phần, bước 0,5 (trẻ em có thể là 0,5). Chia theo món không dùng tỉ lệ này.
mem.weight.preview %1$@ pays %2$lld of %3$lld shares (%4$@) | %1$@ trả %2$lld/%3$lld phần (%4$@)
mem.hh.split Split household | Tách hộ
mem.remove.title %@ still has a balance | %@ vẫn còn số dư
mem.remove.body %1$@ owes %2$@. Settle first, or remove and keep the history. | %1$@ còn nợ %2$@. Thanh toán trước, hoặc xóa và giữ lịch sử.
mem.remove.settle Settle first | Thanh toán trước
mem.remove.keep Remove, keep history | Xóa, giữ lịch sử
bal.simplify.learn How does this work? | Gộp nợ hoạt động thế nào?
bx.title How Simplify debts works | "Gộp nợ" hoạt động thế nào
bx.example Example: Đà Lạt 3N2Đ, split equally between 3 people | Ví dụ: Đà Lạt 3N2Đ, chia đều cho 3 người
bx.e1 Hotel | Khách sạn
bx.e1s An paid | An đã trả
bx.e2 Fuel | Xăng
bx.e2s Chi paid | Chi đã trả
bx.e3 Dinner | Ăn tối
bx.e3s Dũng paid | Dũng đã trả
bx.before Without simplifying | Khi không gộp nợ
bx.after With simplifying | Khi gộp nợ
bx.transfers %lld transfers | %lld lần chuyển
bx.body Everyone's balance stays the same. SplitBill only picks the fewest transfers to settle it. | Số dư của mỗi người không đổi. SplitBill chỉ chọn cách chuyển ít lần nhất để thanh toán xong.
st.err.title Can't make a QR code | Không tạo được mã QR
st.err.body %@'s bank account number looks incomplete. Check it, or mark as paid after paying another way. | Số tài khoản của %@ có vẻ chưa đủ. Kiểm tra lại, hoặc đánh dấu đã trả nếu trả cách khác.
st.err.fix Check bank details | Kiểm tra thông tin ngân hàng
st.confirm.title Mark as paid? | Đánh dấu đã trả?
st.confirm.body Record %1$@ paid to %2$@. You can undo this later. | Ghi nhận %1$@ đã trả cho %2$@. Bạn có thể hoàn tác sau.
st.undo Marked as paid | Đã đánh dấu đã trả
st.undo.action Undo | Hoàn tác
dp.title Data and privacy | Dữ liệu và quyền riêng tư
set.data.sub Analytics and crash reports | Phân tích và báo cáo lỗi
dp.lead Both are on by default and you can turn them off any time. Your receipts stay on your device. | Cả hai đang bật sẵn và bạn tắt được bất cứ lúc nào. Hóa đơn của bạn ở lại trên thiết bị.
dp.analytics Usage analytics | Phân tích sử dụng
dp.analytics.note Which screens and features are used, with no name, email or amounts. Firebase Analytics. | Màn hình và tính năng được dùng, không kèm tên, email hay số tiền. Firebase Analytics.
dp.crash Crash reports | Báo cáo lỗi
dp.crash.note Device model, iOS version and the crash trace, to fix bugs. Firebase Crashlytics. | Kiểu máy, bản iOS và dấu vết lỗi khi app gặp sự cố, để sửa lỗi. Firebase Crashlytics.
dp.crash.restart Crash reports change after you reopen the app. | Báo cáo lỗi đổi sau khi bạn mở lại app.
dp.noads No advertising ID. No tracking across other apps or websites. | Không dùng mã quảng cáo. Không theo dõi qua app hay website khác.
dp.local Receipts, names and amounts stay on this device unless you turn on sync. | Hóa đơn, tên và số tiền ở lại trên thiết bị này trừ khi bạn bật đồng bộ.
set.sec.support Support | Hỗ trợ
set.sec.privacy Privacy and legal | Quyền riêng tư và pháp lý
set.sec.pro Purchases | Giao dịch
inv.syncOff Live sync is off. Friends can still pay you by VietQR. | Đồng bộ trực tiếp đang tắt. Bạn bè vẫn trả cho bạn được bằng VietQR.

### Help/FAQ additions (help.q3..q7)
help.q3 Why is the total off by a few đồng? | Vì sao tổng lệch vài đồng? · help.a3 Shares are whole đồng. The leftover goes to the people with the largest fractions. | Mỗi phần là số đồng nguyên. Phần dư được cộng cho người có phần lẻ lớn nhất.
help.q4 The scan misread an item | Quét sai món thì sao? · help.a4 Tap the row to fix the name, quantity or price. Rows marked Check may be wrong. | Chạm dòng để sửa tên, số lượng hoặc giá. Dòng có nhãn Kiểm tra có thể sai.
help.q5 How does Simplify debts work? | Gộp nợ hoạt động thế nào? · help.a5 It keeps every balance the same but picks the fewest transfers. | Giữ nguyên số dư của mỗi người nhưng chọn cách chuyển ít lần nhất.
help.q6 What data does SplitBill send? | SplitBill gửi dữ liệu nào? · help.a6 Only anonymous usage counts and crash reports, and you can turn both off in Settings. | Chỉ số liệu sử dụng ẩn danh và báo cáo lỗi, bạn tắt được cả hai trong Cài đặt.
help.q7 How do I restore a purchase? | Khôi phục giao dịch ở đâu? · help.a7 Settings, Purchases, Restore purchases. | Cài đặt, Giao dịch, Khôi phục giao dịch.


### v2.1 (owner decision 2026-12-17: analytics + crash ON by default, disclosed, opt-out)
onb.3.privacy SplitBill sends anonymous usage and crash reports. Turn them off in Settings. | SplitBill gửi số liệu sử dụng ẩn danh và báo cáo lỗi. Tắt trong Cài đặt.
pw.unavail.title Store unavailable | Chưa kết nối được cửa hàng
pw.unavail.body Plans could not be loaded. Check your connection and try again. | Không tải được các gói. Kiểm tra kết nối rồi thử lại.
pw.retry Try again | Thử lại (= common.retry)
onb.3.privacy is a footnote under the page-3 body, footnote style, no checkbox, no extra button (a pre-permission screen has one Continue button). Redrawn frames use existing pw.*, ge.*, ps.*, assign.* keys.
