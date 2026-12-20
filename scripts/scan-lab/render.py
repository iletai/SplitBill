#!/usr/bin/env python3
"""Renders every corpus bill as photos the way people actually take them, for the Vision OCR lab.

  python3 scripts/scan-lab/render.py <fonts-dir> <out-dir>

Styles (from the corpus "style" field):
  thermal      narrow 80 mm thermal paper, monospace, faded print
  a4           paper VAT invoice, proportional font, table spacing
  phone        app screenshot: white/grey cards, sans-serif, no paper effects
  handwritten  handwriting font on lined notepad paper
Each bill gets two shots: "easy" (straight, sharp) and "hard" (tilt, perspective, blur, shadow, noise, JPEG).
"""
import json, math, os, random, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BILLS = os.path.join(ROOT, "Packages/SplitBillCore/Tests/SplitBillCoreTests/Fixtures/bills")
FONTS, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)


def font(name, size):
    """"File.ttf" or "Variable.ttf#Bold" (a named instance of a variable font)."""
    path, _, instance = name.partition("#")
    f = ImageFont.truetype(os.path.join(FONTS, path), size)
    if instance:
        f.set_variation_by_name(instance)
    return f


STYLE = {
    "thermal": dict(font="IBMPlexMono-Regular.ttf", bold="IBMPlexMono-Bold.ttf", size=26, width=780, line=38, bg=246, ink=40),
    "a4": dict(font="NotoSans.ttf#Regular", bold="NotoSans.ttf#Bold", size=24, width=1240, line=40, bg=252, ink=20),
    "phone": dict(font="NotoSans.ttf#Regular", bold="NotoSans.ttf#Bold", size=30, width=900, line=54, bg=255, ink=25),
    "handwritten": dict(font="PatrickHand-Regular.ttf", bold="PatrickHand-Regular.ttf", size=46, width=820, line=72, bg=250, ink=35),
}


def draw_bill(bill):
    s = STYLE[bill["style"]]
    regular, bold = font(s["font"], s["size"]), font(s["bold"], s["size"])
    lines = bill["lines"]
    height = s["line"] * len(lines) + 160
    img = Image.new("L", (s["width"], height), s["bg"])
    d = ImageDraw.Draw(img)
    if bill["style"] == "handwritten":
        for y in range(80, height, s["line"]):
            d.line([(20, y + 12), (s["width"] - 20, y + 12)], fill=205, width=2)
    for i, text in enumerate(lines):
        y = 70 + i * s["line"]
        is_bold = text.isupper() or text.lower().startswith(("tổng", "tong", "thanh toán", "total"))
        f = bold if is_bold else regular
        if bill["style"] == "a4":
            # Proportional font: collapse the padding so the table reads like a printed invoice.
            d.text((40, y), " ".join(text.split()) if "  " in text else text, font=f, fill=s["ink"])
        elif bill["style"] == "phone" and "  " in text.strip():
            left, right = text.rstrip().rsplit("  ", 1)
            d.text((48, y), left.strip(), font=f, fill=s["ink"])
            w = d.textlength(right.strip(), font=f)
            d.text((s["width"] - 48 - w, y), right.strip(), font=f, fill=s["ink"])
        else:
            jitter = random.randint(-6, 6) if bill["style"] == "handwritten" else 0
            d.text((40 + jitter, y + jitter // 2), text, font=f, fill=s["ink"])
    return img


def thermal_fade(img, rng):
    """Thermal paper fades in bands and loses contrast."""
    px = img.load()
    w, h = img.size
    for _ in range(3):
        y0, band = rng.randrange(h), rng.randint(40, 160)
        strength = rng.uniform(0.2, 0.5)
        for y in range(y0, min(h, y0 + band)):
            for x in range(w):
                v = px[x, y]
                px[x, y] = int(v + (255 - v) * strength)
    return img


def hard(img, style, rng):
    if style == "thermal":
        img = thermal_fade(img, rng)
    img = img.convert("RGB")
    w, h = img.size
    # Photo of the bill lying on a table: margin, slight perspective, tilt.
    canvas = Image.new("RGB", (w + 160, h + 160), (rng.randint(90, 160),) * 3)
    canvas.paste(img, (80, 80))
    dx = rng.uniform(-0.05, 0.05) * w
    coeffs = perspective_coeffs([(0, 0), (w + 160, 0), (w + 160, h + 160), (0, h + 160)],
                                [(dx, 0), (w + 160 - dx, rng.uniform(-20, 20)), (w + 160, h + 160), (0, h + 160 + rng.uniform(-20, 20))])
    canvas = canvas.transform(canvas.size, Image.PERSPECTIVE, coeffs, Image.BICUBIC, fillcolor=(120, 120, 120))
    canvas = canvas.rotate(rng.uniform(-4, 4), expand=True, fillcolor=(120, 120, 120), resample=Image.BICUBIC)
    # Lamp shadow from one side.
    shadow = Image.new("L", canvas.size, 0)
    sd = ImageDraw.Draw(shadow)
    for x in range(canvas.width):
        sd.line([(x, 0), (x, canvas.height)], fill=int(70 * max(0, 1 - x / (canvas.width * 0.6))))
    canvas = Image.composite(Image.new("RGB", canvas.size, (0, 0, 0)), canvas, shadow.point(lambda v: v // 2))
    canvas = canvas.filter(ImageFilter.GaussianBlur(rng.uniform(0.6, 1.2)))
    canvas = ImageEnhance.Contrast(canvas).enhance(rng.uniform(0.75, 0.95))
    px = canvas.load()
    for _ in range(canvas.width * canvas.height // 30):
        x, y = rng.randrange(canvas.width), rng.randrange(canvas.height)
        r, g, b = px[x, y]
        n = rng.randint(-35, 35)
        px[x, y] = (max(0, min(255, r + n)),) * 3
    # Phones downscale before Vision sees it.
    scale = rng.uniform(0.7, 0.9)
    return canvas.resize((int(canvas.width * scale), int(canvas.height * scale)), Image.BILINEAR)


def perspective_coeffs(src, dst):
    import numpy
    matrix = []
    for p1, p2 in zip(dst, src):
        matrix.append([p1[0], p1[1], 1, 0, 0, 0, -p2[0] * p1[0], -p2[0] * p1[1]])
        matrix.append([0, 0, 0, p1[0], p1[1], 1, -p2[1] * p1[0], -p2[1] * p1[1]])
    a = numpy.array(matrix, dtype=float)
    b = numpy.array(src).reshape(8)
    return numpy.linalg.solve(a, b).tolist()


count = 0
for name in sorted(os.listdir(BILLS)):
    if not name.endswith(".json"):
        continue
    bill = json.load(open(os.path.join(BILLS, name), encoding="utf-8"))
    rng = random.Random(bill["id"])
    random.seed(bill["id"])
    base = draw_bill(bill)
    base.convert("RGB").save(os.path.join(OUT, f"{bill['id']}__easy.jpg"), quality=90)
    hard(base.copy(), bill["style"], rng).save(os.path.join(OUT, f"{bill['id']}__hard.jpg"), quality=rng.randint(60, 80))
    count += 2
print(f"rendered {count} photos -> {OUT}")
