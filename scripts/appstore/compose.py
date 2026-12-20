"""App Store 6.9" frames (1320x2868) from fastlane snapshot PNGs.
Usage: compose.py RAW_DIR OUT_DIR FONT_DIR   (RAW_DIR has vi/ and en-US/ from branch asc-raw; fonts: Be Vietnam Pro)"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

RAW, OUT, FD = map(Path, sys.argv[1:4])
W, H = 1320, 2868
GREEN = (14, 124, 90); DEEP = (9, 58, 44); MINT = (50, 213, 131); INK = (16, 24, 20); WHITE = (255, 255, 255)
SAND = (247, 244, 236)

def F(w, s): return ImageFont.truetype(str(FD / f"BeVietnamPro-{w}.ttf"), s)

# key, bg, fg, kicker colour, {lang: (kicker, title, sub)}
PANELS = [
    ("01-home", GREEN, WHITE, MINT, {
        "vi": ("CHIA BILL NHÓM", "Ai nợ ai,\nnhìn là biết", "Số dư cả nhóm gọn trên một màn hình"),
        "en-US": ("GROUP BILLS", "Who owes whom,\nat a glance", "Every group's balance on one screen")}),
    ("02-scan", SAND, INK, GREEN, {
        "vi": ("QUÉT MỌI LOẠI BILL", "Nhà hàng, siêu thị,\nGrab, hóa đơn VAT", "Cả hóa đơn điện tử XML, PDF và mã QR"),
        "en-US": ("SCAN ANY BILL", "Restaurants, shops,\ndelivery, invoices", "E-invoices too: XML, PDF and QR codes")}),
    ("03-review", DEEP, WHITE, MINT, {
        "vi": ("ĐỌC ĐÚNG TỪNG MÓN", "Đúng món,\nkhớp tổng tiền", "Lệch tiền là báo ngay, sửa một chạm"),
        "en-US": ("EVERY LINE, RIGHT", "Right items,\nright total", "Any gap is flagged and fixed in one tap")}),
    ("04-assign", GREEN, WHITE, MINT, {
        "vi": ("CHIA THEO MÓN", "Ai ăn gì\ntrả nấy", "VAT, phí phục vụ chia theo tỉ lệ, ship chia đều"),
        "en-US": ("SPLIT BY ITEM", "Pay for\nwhat you had", "Tax and service in proportion, delivery split evenly")}),
    ("05-balances", SAND, INK, GREEN, {
        "vi": ("CÔNG BẰNG TỪNG ĐỒNG", "Làm tròn\n1.000đ gọn gàng", "Phần lẻ tính cho người trả, tổng luôn khớp"),
        "en-US": ("FAIR TO THE DONG", "Neat rounding\nto 1,000đ", "The odd amount goes to the payer, totals always match")}),
    ("06-settle", DEEP, WHITE, MINT, {
        "vi": ("TRẢ TIỀN BẰNG VIETQR", "Quét mã\nlà xong nợ", "Mã VietQR tạo ngay trên máy, đúng số tiền"),
        "en-US": ("SETTLE WITH VIETQR", "Scan the code,\ndebt cleared", "A VietQR code with the exact amount, made on device")}),
    ("07-dark", INK, WHITE, MINT, {
        "vi": ("SÁNG, TỐI, WIDGET", "Đẹp cả\nban đêm", "Chế độ tối, widget số dư, Tiếng Việt và English"),
        "en-US": ("LIGHT, DARK, WIDGETS", "Easy on\nthe eyes", "Dark mode, balance widgets, Vietnamese and English")}),
]

def rr(size, r):
    m = Image.new("L", size, 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, size[0] - 1, size[1] - 1), r, fill=255); return m

def find(lang, key):
    hits = sorted((RAW / lang).glob(f"*{key}*.png"))
    return hits[0] if hits else None

for lang in ("vi", "en-US"):
    out = OUT / lang; out.mkdir(parents=True, exist_ok=True)
    for key, bg, fg, kc, text in PANELS:
        src = find(lang, key)
        if not src: print("missing", lang, key); continue
        kicker, title, sub = text[lang]
        shot = Image.open(src).convert("RGB")
        im = Image.new("RGB", (W, H), bg)
        ov = Image.new("RGBA", (W, H)); od = ImageDraw.Draw(ov)
        tint = (255, 255, 255, 24) if bg != SAND else (14, 124, 90, 22)
        od.ellipse((W - 440, -280, W + 280, 440), fill=tint); od.ellipse((-300, H - 940, 520, H - 120), fill=tint)
        im.paste(ov, (0, 0), ov); d = ImageDraw.Draw(im)
        d.text((100, 170), kicker, font=F("Bold", 42), fill=kc)
        y = 240
        for line in title.split("\n"):
            d.text((96, y), line, font=F("ExtraBold", 112), fill=fg); y += 136
        d.text((100, y + 18), sub, font=F("Medium", 44), fill=fg)
        top = y + 130
        pw = int(W * 0.80); ph = int(pw * shot.height / shot.width); s = shot.resize((pw, ph), Image.LANCZOS)
        x = (W - pw) // 2; bez = 24; R = int(pw * 0.135)
        sh = Image.new("RGBA", (W, H)); ImageDraw.Draw(sh).rounded_rectangle((x - bez, top - bez + 40, x + pw + bez, top + ph + bez + 40), R + bez, fill=(0, 0, 0, 110))
        sh = sh.filter(ImageFilter.GaussianBlur(45)); im.paste(sh, (0, 0), sh)
        d = ImageDraw.Draw(im); d.rounded_rectangle((x - bez, top - bez, x + pw + bez, top + ph + bez), R + bez, fill=(18, 18, 24))
        im.paste(s, (x, top), rr(s.size, R))
        im.save(out / f"iPhone 17 Pro Max-{key}.png"); print("ok", lang, key)
