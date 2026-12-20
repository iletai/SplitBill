#!/usr/bin/env python3
"""Builds the scan-lab bill corpus: Vietnamese bills of every layout SplitBill reads, with ground truth.

Each bill is written to Packages/SplitBillCore/Tests/SplitBillCoreTests/Fixtures/bills/<id>.json:
  id, kind (expected BillKind), style (how render.py draws it), lines (the bill as printed),
  expected: items [[name, qty, price]], total, charges (signed sum of fees/tax/discounts).
The same files feed the Swift text tests (perfect and noisy OCR) and the image OCR lab on macOS.

Deterministic: python3 scripts/scan-lab/corpus.py
"""
import json, os, random, unicodedata

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "Packages/SplitBillCore/Tests/SplitBillCoreTests/Fixtures/bills")
rng = random.Random(20261220)


def vnd(n, sep="."):
    s = f"{int(round(n)):,}"
    return s.replace(",", sep)


def strip_marks(text):
    text = text.replace("đ", "d").replace("Đ", "D")
    return "".join(c for c in unicodedata.normalize("NFD", text) if unicodedata.category(c) != "Mn")


def row(left, right, width=40):
    gap = max(1, width - len(left) - len(right))
    return left + " " * gap + right


DISHES = [("Lẩu thái hải sản", 329000), ("Lẩu bò nhúng giấm", 459000), ("Bò Mỹ thêm", 129000), ("Rau nấm thập cẩm", 69000),
          ("Gà nướng mật ong", 189000), ("Sườn nướng BBQ", 159000), ("Mực chiên giòn", 145000), ("Cơm chiên dương châu", 85000),
          ("Nghêu hấp sả", 95000), ("Tôm sú nướng muối ớt", 245000), ("Cá lóc nướng trui", 220000), ("Đậu hũ chiên", 45000),
          ("Rau muống xào tỏi", 49000), ("Bánh xèo", 65000), ("Gỏi cuốn tôm thịt", 55000), ("Chả giò", 60000),
          ("Ba chỉ bò Mỹ", 139000), ("Lòng bò nướng", 99000), ("Mì xào hải sản", 89000), ("Canh chua cá", 79000)]
DRINKS = [("Bia Tiger bạc", 32000), ("Bia Sài Gòn xanh", 22000), ("Bia Heineken", 35000), ("Coca Cola", 25000),
          ("Pepsi", 25000), ("Trà đá", 5000), ("Nước suối", 15000), ("Khăn lạnh", 3000), ("Sting dâu", 20000), ("Nước cam ép", 45000)]
CAFE = [("Phin sữa đá (M)", 55000), ("Bạc xỉu đá (L)", 59000), ("Trà sen vàng (M)", 55000), ("Trà sữa trân châu (L)", 49000),
        ("Freeze trà xanh", 65000), ("Cà phê muối", 45000), ("Trà đào cam sả", 59000), ("Americano nóng", 45000),
        ("Bánh croissant", 39000), ("Bánh tiramisu", 45000)]
CAFE_OPTIONS = ["- Ít đá", "- 50% đường", "- Không đường", "- Nhiều đá", "Size L", "- Ít ngọt"]
TOPPINGS = [("Trân châu đen", 10000), ("Thạch cà phê", 10000), ("Kem cheese", 15000), ("Shot espresso", 15000)]
FOOD_APP = [("Cơm tấm sườn bì chả", 55000), ("Bún bò Huế đặc biệt", 65000), ("Phở bò tái nạm", 60000), ("Trà sữa trân châu đường đen", 45000),
            ("Gà rán 2 miếng", 79000), ("Bánh mì thịt nướng", 30000), ("Bún chả Hà Nội", 55000), ("Cơm gà xối mỡ", 50000),
            ("Mì cay hải sản cấp 2", 69000), ("Trà đào cam sả", 39000)]
MART = [("8934588012112", "Sữa tươi TH true milk 1L", 35900), ("8934563138165", "Mì Hảo Hảo tôm chua cay", 4500),
        ("8935049500421", "Nước ngọt Coca Cola 1.5L", 21000), ("8936036021230", "Dầu ăn Neptune 1L", 59000),
        ("8934673573112", "Nước mắm Nam Ngư 500ml", 32500), ("8936017364110", "Bánh Oreo socola 133g", 25900),
        ("8934868151231", "Bột giặt OMO 800g", 49000), ("8935012413017", "Kem đánh răng P/S 230g", 36500),
        ("8938505974101", "Trứng gà Ba Huân hộp 10", 33000), ("8934822101012", "Giấy vệ sinh Pulppy 10 cuộn", 68000)]
WEIGHED = [("Thịt heo xay", 129000), ("Táo Envy", 189000), ("Chuối già Nam Mỹ", 32000), ("Cá basa phi lê", 89000)]
RESTAURANTS = ["NHÀ HÀNG LẨU PHAN", "QUÁN NƯỚNG GÓC PHỐ", "HẢI SẢN BÀ CƯỜNG", "BIA HƠI HÀ NỘI 68", "NHÀ HÀNG SEN VÀNG",
               "QUÁN ỐC CÔ BA", "KARAOKE NICE", "BBQ GOGI HOUSE", "NHÀ HÀNG NGON VILLA", "QUÁN BÒ TƠ TÂY NINH"]

bills = []


def add(bill_id, kind, style, lines, items, total, charges, notes=""):
    bills.append({"id": bill_id, "kind": kind, "style": style, "lines": lines,
                  "expected": {"items": [{"name": n, "qty": q, "price": p} for n, q, p in items], "total": total, "charges": charges},
                  "notes": notes})


def header(name, extra=None):
    lines = [name, "123 Nguyễn Trãi, P.2, Q.5, TP.HCM", "ĐT: 028 3838 1234", "MST: 0312345678"]
    lines += extra or ["PHIẾU THANH TOÁN", f"Số HĐ: HD{rng.randint(1000, 99999):05d}", f"Bàn: {rng.randint(1, 30)}   Giờ vào: 19:{rng.randint(10, 59)}"]
    return lines


# ---------------------------------------------------------------- restaurant thermal receipts
def restaurant(i, *, sep=".", marks=True, service=None, vat=None, vat_on_service=True, discount=None, wrapped=False,
               columns="full", kprice=False, inclusive=False, phu_thu=None, payment=True):
    picks = rng.sample(DISHES, rng.randint(3, 6)) + rng.sample(DRINKS, rng.randint(1, 3))
    items = []
    for name, price in picks:
        qty = rng.randint(6, 24) if name.startswith("Bia") else (rng.randint(1, 6) if price < 30000 else rng.randint(1, 2))
        items.append((name, qty, price * qty, price))
    lines = header(rng.choice(RESTAURANTS))
    lines.append("-" * 40)
    if columns == "full":
        lines.append("Tên món         SL   Đ.Giá    T.Tiền")
    for name, qty, total, unit in items:
        if kprice:
            lines.append(f"{name} x{qty} {total // 1000}k" if qty > 1 else f"{name} {total // 1000}k")
        elif wrapped and len(name) > 14:
            lines.append(name)
            lines.append(row("", f"{qty}  {vnd(unit, sep)}  {vnd(total, sep)}"))
        elif columns == "full":
            lines.append(row(f"{name}", f"{qty}  {vnd(unit, sep)}  {vnd(total, sep)}", 44))
        else:
            lines.append(row(f"{qty} {name}", vnd(total, sep)))
    subtotal = sum(t for _, _, t, _ in items)
    lines.append("-" * 40)
    lines.append(row("Tạm tính:", vnd(subtotal, sep)))
    charges = 0
    svc = 0
    if service:
        svc = round(subtotal * service / 100)
        lines.append(row(f"Phí phục vụ {service}%:", vnd(svc, sep)))
        charges += svc
    if phu_thu:
        lines.append(row("Phụ thu lễ:", vnd(phu_thu, sep)))
        charges += phu_thu
    disc = 0
    if discount:
        disc = discount if discount > 100 else round(subtotal * discount / 100)
        label = f"Giảm giá {discount}%:" if discount <= 100 else "Voucher thành viên:"
        lines.append(row(label, "-" + vnd(disc, sep)))
        charges -= disc
    if vat and not inclusive:
        base = subtotal + (svc if vat_on_service else 0) - disc
        tax = round(base * vat / 100)
        lines.append(row(f"VAT {vat}%:", vnd(tax, sep)))
        charges += tax
    total = subtotal + charges
    lines.append(row("TỔNG CỘNG:", vnd(total, sep) + "đ"))
    if inclusive:
        lines.append(f"(Giá đã bao gồm VAT {vat}%)")
    if payment:
        paid = (total // 100000 + 1) * 100000
        lines.append(row("Tiền khách đưa:", vnd(paid, sep)))
        lines.append(row("Tiền thối lại:", vnd(paid - total, sep)))
    lines += ["Wifi: lauphan123", "Cảm ơn quý khách - Hẹn gặp lại!"]
    if not marks:
        lines = [strip_marks(l) for l in lines]
        items = [(strip_marks(n), q, t, u) for n, q, t, u in items]
    add(f"restaurant-{i:02d}", "restaurant", "thermal", lines, [(n, q, t) for n, q, t, _ in items], total, charges)


restaurant(1, service=5, vat=8)
restaurant(2, vat=10, vat_on_service=False, service=None)
restaurant(3, sep=",", discount=10, vat=8)
restaurant(4, marks=False, service=10)
restaurant(5, wrapped=True, vat=8, service=5)
restaurant(6, columns="short", discount=50000)
restaurant(7, kprice=True, payment=False)
restaurant(8, inclusive=True, vat=8)
restaurant(9, phu_thu=50000, service=5, vat=8)
restaurant(10, columns="short", marks=False, sep=",", vat=8)
restaurant(11, wrapped=True, discount=15)
restaurant(12)

# Karaoke: room hours are an item like any other.
lines = header("KARAOKE NICE", ["HÓA ĐƠN TÍNH TIỀN", "Phòng: VIP 05", "Giờ vào 20:05  Giờ ra 23:10"])
k_items = [("Giờ hát phòng VIP", 3, 900000), ("Bia Heineken", 24, 840000), ("Trái cây dĩa lớn", 1, 250000), ("Khô mực nướng", 1, 180000), ("Khăn lạnh", 6, 18000)]
for n, q, t in k_items:
    lines.append(row(f"{n}", f"{q}  {vnd(t)}", 40))
sub = sum(t for _, _, t in k_items)
svc = round(sub * 0.05)
tax = round((sub + svc) * 0.08)
lines += ["-" * 40, row("Cộng tiền:", vnd(sub)), row("Phí DV 5%:", vnd(svc)), row("Thuế VAT 8%:", vnd(tax)), row("Thanh toán:", vnd(sub + svc + tax)), "Hình thức: Chuyển khoản"]
add("restaurant-13-karaoke", "restaurant", "thermal", lines, k_items, sub + svc + tax, svc + tax)

# ---------------------------------------------------------------- café / milk tea
def cafe(i, brand, vat=None, toppings=True):
    lines = [brand, "Số 5 Hai Bà Trưng, Q.1", "PHIẾU THANH TOÁN", f"Order #{rng.randint(100, 999)}  20/12/2026 09:{rng.randint(10, 59)}", "-" * 40]
    items = []
    for name, price in rng.sample(CAFE, rng.randint(2, 4)):
        qty = rng.randint(1, 3)
        lines.append(row(f"{qty} {name}", vnd(price * qty, ",")))
        items.append((name, qty, price * qty))
        if rng.random() < 0.7:
            lines.append("  " + rng.choice(CAFE_OPTIONS))
        if toppings and rng.random() < 0.5:
            t, tp = rng.choice(TOPPINGS)
            lines.append(row(f"  + {t}", vnd(tp * qty, ",")))
            items.append((t, 1, tp * qty))
    sub = sum(t for _, _, t in items)
    lines += ["-" * 40, row("Cộng tiền hàng:", vnd(sub, ","))]
    charges = 0
    if vat:
        tax = round(sub * vat / 100)
        lines.append(row(f"VAT {vat}%:", vnd(tax, ",")))
        charges = tax
    lines += [row("Tổng cộng:", vnd(sub + charges, ",")), "Thanh toán: Momo", "Cảm ơn bạn!"]
    add(f"cafe-{i:02d}", "cafe", "thermal", lines, items, sub + charges, charges)


cafe(1, "HIGHLANDS COFFEE", vat=8)
cafe(2, "PHÚC LONG COFFEE & TEA")
cafe(3, "KATINAT SAIGON KAFE", vat=8)
cafe(4, "THE COFFEE HOUSE", toppings=False)
cafe(5, "GONG CHA VIỆT NAM", vat=10)

# ---------------------------------------------------------------- paper VAT invoices (A4 / A5)
def vat_invoice(i, rate, rows, discount=0, one_line_tax=False):
    lines = ["HÓA ĐƠN GIÁ TRỊ GIA TĂNG", "(Bản thể hiện của hóa đơn điện tử)", "Ngày 20 tháng 12 năm 2026", "Ký hiệu: 1C26TPL   Số: 000" + str(1200 + i),
             "Đơn vị bán hàng: CÔNG TY TNHH NHÀ HÀNG PHAN", "Mã số thuế: 0312345678", "Địa chỉ: 123 Nguyễn Trãi, Q.5, TP.HCM",
             "Họ tên người mua hàng: Nguyễn Văn A", "Hình thức thanh toán: TM/CK",
             "STT Tên hàng hóa, dịch vụ  Đơn vị tính  Số lượng  Đơn giá  Thành tiền", "1 2 3 4 5 6=4x5"]
    items = []
    for n, (name, unit_word, qty, unit) in enumerate(rows, 1):
        total = qty * unit
        lines.append(f"{n} {name} {unit_word} {qty} {vnd(unit)} {vnd(total)}")
        items.append((name, qty, total))
    sub = sum(t for _, _, t in items)
    lines.append(row("Cộng tiền hàng:", vnd(sub), 60))
    charges = 0
    if discount:
        lines.append(row("Chiết khấu thương mại:", vnd(discount), 60))
        charges -= discount
    tax = round((sub - discount) * rate / 100)
    if one_line_tax:
        lines.append(f"Thuế suất GTGT: {rate}%   Tiền thuế GTGT: {vnd(tax)}")
    else:
        lines.append(f"Thuế suất GTGT: {rate}%")
        lines.append(row("Tiền thuế GTGT:", vnd(tax), 60))
    charges += tax
    total = sub + charges
    lines += [row("Tổng cộng tiền thanh toán:", vnd(total), 60), "Số tiền viết bằng chữ: (theo số trên)", "Người mua hàng            Người bán hàng",
              "Tra cứu tại: https://hoadon.example.vn  Mã tra cứu: AB12CD34"]
    add(f"vat-{i:02d}", "vatInvoice", "a4", lines, items, total, charges)


vat_invoice(1, 8, [("Lẩu thái hải sản", "Nồi", 1, 329000), ("Bia Tiger bạc", "Lon", 24, 32000), ("Gà nướng mật ong", "Con", 1, 189000)])
vat_invoice(2, 10, [("Dịch vụ ăn uống", "Suất", 10, 250000), ("Nước suối", "Chai", 10, 15000)])
vat_invoice(3, 8, [("Phòng nghỉ Deluxe", "Đêm", 2, 1200000), ("Ăn sáng buffet", "Suất", 4, 150000)], one_line_tax=True)
vat_invoice(4, 8, [("Cà phê sữa", "Ly", 6, 35000), ("Bánh mì", "Cái", 6, 25000), ("Nước cam", "Ly", 2, 45000)], discount=20000)
vat_invoice(5, 10, [("Thuê xe 16 chỗ", "Ngày", 2, 1800000), ("Phí cầu đường", "Lần", 1, 240000)])

# ---------------------------------------------------------------- delivery apps (phone screenshots)
def delivery(i, platform, fee_words, discount_words, toppings=True, food_discount=True):
    title = {"grab": ["GrabFood", "Đơn hàng đã giao", "Tóm tắt đơn hàng"],
             "shopee": ["ShopeeFood", "Đơn hàng đã hoàn tất", "Chi tiết đơn hàng"],
             "be": ["beFood", "Giao thành công", "Thông tin đơn hàng"]}[platform]
    lines = title + [rng.choice(["Cơm Tấm Phúc Lộc Thọ - Nguyễn Trãi", "Bún Bò Huế O Xuân", "Gà Rán Popeyes - Lê Lợi", "Trà Sữa Tocotoco - Q.3"])]
    items = []
    for name, price in rng.sample(FOOD_APP, rng.randint(2, 4)):
        qty = rng.randint(1, 3)
        if platform == "shopee":
            lines.append(row(f"{name} x{qty}", vnd(price * qty) + "đ"))
        else:
            lines.append(row(f"{qty}x {name}", vnd(price * qty) + "₫"))
        total = price * qty
        if toppings and rng.random() < 0.5:
            t, tp = rng.choice(TOPPINGS)
            lines.append(row(f"  + {t}", vnd(tp * qty) + "₫"))
            total += tp * qty
        if rng.random() < 0.4:
            lines.append("  Ít cay")
        items.append((name, qty, total))
    sub = sum(t for _, _, t in items)
    ship = rng.choice([15000, 16000, 18000, 22000, 25000])
    fee = rng.choice([2000, 3000, 5000])
    lines += [row(f"Tạm tính ({sum(q for _, q, _ in items)} món)", vnd(sub) + "₫"), row(fee_words[0], vnd(ship) + "₫"), row(fee_words[1], vnd(fee) + "₫")]
    charges = ship + fee
    ship_disc = min(ship, 15000)
    lines.append(row(discount_words[0], "-" + vnd(ship_disc) + "₫"))
    charges -= ship_disc
    if food_discount:
        fd = rng.choice([10000, 20000, 25000])
        lines.append(row(discount_words[1], "-" + vnd(fd) + "₫"))
        charges -= fd
    total = sub + charges
    lines += [row("Tổng cộng", vnd(total) + "₫"), "Thanh toán bằng " + {"grab": "GrabPay by Moca", "shopee": "ShopeePay", "be": "Tiền mặt"}[platform],
              "Tài xế: Nguyễn Văn B - 59X1-12345", "Đặt lại"]
    add(f"delivery-{platform}-{i:02d}", "delivery", "phone", lines, items, total, charges)


for n in range(1, 4):
    delivery(n, "grab", ["Phí giao hàng", "Phí áp dụng"], ["Giảm phí giao hàng", "Khuyến mãi"], toppings=n != 2)
    delivery(n, "shopee", ["Phí vận chuyển", "Phí dịch vụ"], ["Giảm giá phí vận chuyển", "Voucher từ Shop"], food_discount=n != 3)
    delivery(n, "be", ["Phí giao hàng", "Phí nền tảng"], ["Ưu đãi phí giao hàng", "Mã giảm giá"])

# ---------------------------------------------------------------- supermarkets / convenience stores
def mart(i, brand, weighed=False, km=False, two_line=True):
    lines = [brand, "Đ/c: 45 Nguyễn Huệ, Q.1", "MST: 0104918404-123", "HÓA ĐƠN BÁN LẺ", "20/12/2026 18:40  Quầy 03  NV: 0123",
             "Mặt hàng        SL   Đ.Giá     T.Tiền", "-" * 40]
    items = []
    charges = 0
    for code, name, price in rng.sample(MART, rng.randint(3, 6)):
        qty = rng.randint(1, 5)
        if two_line:
            lines.append(f"{code} {name}")
            lines.append(row("", f"{qty}  {vnd(price)}  {vnd(price * qty)}"))
        else:
            lines.append(row(f"{name}", f"{qty} x {vnd(price)} {vnd(price * qty)}", 46))
        items.append((name, qty, price * qty))
        if km and rng.random() < 0.4:
            d = round(price * qty * 0.1 / 100) * 100
            lines.append(row("KM giảm 10%", "-" + vnd(d)))
            charges -= d
    if weighed:
        name, per_kg = rng.choice(WEIGHED)
        kg = rng.choice([0.452, 0.875, 1.214, 0.63])
        total = round(kg * per_kg / 100) * 100
        lines.append(f"{name} {str(kg).replace('.', ',')} kg x {vnd(per_kg)} {vnd(total)}")
        items.append((name, 1, total))
    sub = sum(t for _, _, t in items)
    lines += ["-" * 40, row("Tổng tiền hàng:", vnd(sub)), row("Tổng thanh toán:", vnd(sub + charges)), row("Tiền mặt:", vnd(500000)),
              row("Tiền thừa:", vnd(500000 - sub - charges)), "Điểm tích lũy: 12", "Cảm ơn quý khách"]
    add(f"mart-{i:02d}", "supermarket", "thermal", lines, items, sub + charges, charges)


mart(1, "WINMART+ HCM 123")
mart(2, "BÁCH HÓA XANH - CN 1.248", weighed=True)
mart(3, "CO.OPMART CỐNG QUỲNH", km=True)
mart(4, "CIRCLE K VIỆT NAM", two_line=False)
mart(5, "LOTTE MART Q.7", weighed=True, km=True)

# ---------------------------------------------------------------- hand-written bills (street stalls)
def handwritten(i, rows, total_style="plain"):
    lines = [rng.choice(["Quán ốc", "Bàn 5", "Lẩu dê 404", "Bia hơi"])]
    items = []
    for name, qty, price_k in rows:
        lines.append(f"{name} {price_k}" if qty == 1 else f"{name} {qty} {price_k}")
        items.append((name, qty if qty > 1 else 1, price_k * 1000))
    total = sum(p for _, _, p in items)
    lines.append(f"Tổng {total // 1000}" if total_style == "plain" or total < 1000000 else f"Tổng {vnd(total // 1000)}")
    add(f"handwritten-{i:02d}", "handwritten", "handwritten", lines, items, total, 0)


handwritten(1, [("Ốc hương xào bơ", 1, 150), ("Sò điệp nướng", 1, 120), ("Bia", 10, 200), ("Rau", 1, 20)])
handwritten(2, [("Lẩu dê", 1, 350), ("Dê nướng", 1, 250), ("Bia", 12, 240), ("Nước ngọt", 2, 30)])
handwritten(3, [("Bò tơ", 2, 480), ("Cơm cháy", 1, 60), ("Bia", 20, 400), ("Khăn", 1, 10)], total_style="dotted")
handwritten(4, [("Bia hơi", 15, 150), ("Nem chua rán", 1, 60), ("Lạc", 1, 20)])

os.makedirs(OUT, exist_ok=True)
for old in os.listdir(OUT):
    if old.endswith(".json"):
        os.remove(os.path.join(OUT, old))
for bill in bills:
    with open(os.path.join(OUT, bill["id"] + ".json"), "w", encoding="utf-8") as f:
        json.dump(bill, f, ensure_ascii=False, indent=1)
print(f"{len(bills)} bills -> {os.path.relpath(OUT, ROOT)}")
