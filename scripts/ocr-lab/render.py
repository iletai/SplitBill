import random, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
random.seed(7)
F = ImageFont.truetype('/System/Library/Fonts/Supplemental/Courier New.ttf', 30)
FB = ImageFont.truetype('/System/Library/Fonts/Supplemental/Courier New Bold.ttf', 30)
import os; os.makedirs('/tmp/ocr-synth', exist_ok=True)
R = {
 'vn_kiotviet': ["CỬA HÀNG CƠM TẤM BÀ TƯ","12 Lê Lợi, Quận 1, TP.HCM","ĐT: 0903 123 456","HÓA ĐƠN BÁN HÀNG","Số HĐ: HD004512","Ngày: 21/11/2026 12:05","Thu ngân: Lan","------------------------------------------",
   "Mặt hàng        SL   Đ.Giá     T.Tiền","Cơm tấm sườn bì   2   45,000    90,000","Canh khổ qua      1   20,000    20,000","Trà đá            4    5,000    20,000","------------------------------------------",
   "Tổng tiền hàng:               130,000","Giảm giá:                      10,000","Khách cần trả:                120,000","Tiền khách đưa:               150,000","Tiền thừa:                     30,000","Cảm ơn quý khách!"],
 'vn_minimart': ["WINMART+ HCM 123","Đ/c: 45 Nguyễn Huệ, Q1","MST: 0104918404-123","HÓA ĐƠN THANH TOÁN","21/11/2026 18:40  NV: 0123","------------------------------------------",
   "Sữa tươi TH 1L","  2 x 32.500            65.000","Bánh mì sandwich","  1 x 18.000            18.000","Nước suối Aquafina","  3 x 6.000             18.000","------------------------------------------",
   "TỔNG TIỀN:                  101.000","Tiền mặt:                    200.000","Tiền thừa:                    99.000","Điểm tích lũy: 101","CẢM ƠN QUÝ KHÁCH"],
 'vn_cafe': ["HIGHLANDS COFFEE","Số 5 Hai Bà Trưng, Hà Nội","PHIẾU THANH TOÁN","Bàn 7        21/11/2026 09:12","------------------------------------------",
   "1 Phin Sữa Đá (M)              55,000","1 Bạc Xỉu Đá (L)               59,000","  + Thạch Cà Phê               10,000","2 Bánh Croissant               78,000","------------------------------------------",
   "Cộng tiền hàng:               202,000","VAT 8%:                         16,160","Tổng cộng:                    218,160","Thanh toán: Momo"],
 'us_diner': ["JOE'S DINER","123 Main St, Austin TX","Server: Mike   Table 12   Guests: 4","Order #4471  11/21/2026 7:42 PM","------------------------------------------",
   "2 Cheeseburger            $24.00","1 Caesar Salad             $9.50","3 Draft Beer              $18.00","1 Fries                    $6.00","------------------------------------------",
   "Subtotal                  $57.50","Tax 8.25%                  $4.74","Total                     $62.24","","Suggested Tip:","18%  $10.35   20%  $11.50   22%  $12.65","Thank you!"],
 'uk_pub': ["THE ROYAL OAK","14 High Street, London","VAT No: GB 123 4567 89","Table 5   21/11/2026 20:15","------------------------------------------",
   "2 x Fish & Chips          £26.00","1 x Sticky Toffee Pudding   £6.50","2 x Pint of Lager          £11.00","------------------------------------------",
   "Subtotal                  £43.50","Service charge 12.5%        £5.44","Total                     £48.94","VAT 20% included            £8.16","Card ending 4242"],
 'de_cafe': ["CAFÉ SCHMIDT","Hauptstraße 12, Berlin","Tel: 030 123456","Rechnung 0042   21.11.2026","------------------------------------------",
   "2 Cappuccino              7,60 EUR","1 Apfelstrudel            4,90 EUR","1 Wasser 0,5l             3,20 EUR","------------------------------------------",
   "Zwischensumme            15,70 EUR","MwSt 19%                  2,51 EUR","Total                    15,70 EUR","Vielen Dank!"],
}
for name, lines in R.items():
    w, lh = 760, 44
    img = Image.new('L', (w, lh*len(lines)+80), 245)
    d = ImageDraw.Draw(img)
    for i, t in enumerate(lines):
        bold = t.isupper() or t.startswith(('Tổng','Total','Khách cần'))
        d.text((30, 40+i*lh), t, font=FB if bold else F, fill=25)
    img = img.rotate(random.uniform(-2.5, 2.5), expand=True, fillcolor=200, resample=Image.BICUBIC).filter(ImageFilter.GaussianBlur(0.7))
    px = img.load()
    for _ in range(img.width*img.height//40):
        x, y = random.randrange(img.width), random.randrange(img.height); px[x, y] = max(0, px[x, y]-random.randint(10, 60))
    img.convert('RGB').save(f'/tmp/ocr-synth/{name}.jpg', quality=82)
print(list(R))
