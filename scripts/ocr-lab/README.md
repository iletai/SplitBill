# OCR lab

Runs the real Vision pipeline plus `ReceiptParser` on receipt photos from the Mac, no simulator needed.

```bash
python3 scripts/ocr-lab/render.py            # writes /tmp/ocr-/tmp/ocr-synth/*.jpg (6 rendered VN/US/UK/DE receipts, tilted + noisy)
swiftc -O -enable-bare-slash-regex -o /tmp/ocr scripts/ocr-lab/ocr.swift Packages/SplitBillCore/Sources/SplitBillCore/*.swift
SHOW_LINES=1 /tmp/ocr path/to/bill.jpg /tmp/ocr-synth/*.jpg   # prints rows, items, subtotal, charges, total
```
Add every real bill that fails as a fixture test in `ReceiptParserTests` using the printed rows.
