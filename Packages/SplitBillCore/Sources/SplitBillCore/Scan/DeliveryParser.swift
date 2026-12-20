import Foundation

/// Reads a GrabFood / ShopeeFood / Be / Baemin / GoFood order screenshot: "1x Cơm tấm 55.000₫" rows, topping lines under
/// a dish, then the platform's fees and discounts. Delivery and platform fees are split equally (everyone ordered once),
/// food discounts by what each person ate.
public enum DeliveryParser {
    private enum Line {
        case item(qty: Decimal, name: String, amount: Decimal?)
        case addOn(name: String, amount: Decimal?)
        case lonePrice(Decimal)
        case subtotal(Decimal)
        case charge(Charge)
        case total(Decimal)
        case noise
        case text(String)

        var isBareAddOn: Bool {
            if case .addOn(_, .none) = self { true } else { false }
        }
    }

    static let shippingWords = ["phi giao hang", "phi van chuyen", "phi ship", "cuoc giao hang", "phi giao", "delivery fee", "shipping"]
    static let feeWords = ["phi ap dung", "phi dich vu", "phi nen tang", "phi dong goi", "phi don hang nho", "phi tien ich", "phu phi",
                           "phi bao bi", "phi xu ly", "service fee", "platform fee", "small order fee", "phi hop", "phi tui"]
    static let discountWords = ["giam gia", "giam", "khuyen mai", "uu dai", "voucher", "ma giam", "freeship", "mien phi giao", "discount", "promo",
                                "khuyen mai phi giao hang", "tro gia", "hoan tien", "coupon"]
    static let tipWords = ["tip", "tien tip", "tip cho tai xe", "boa"]
    static let subtotalWords = ["tam tinh", "tong tam tinh", "tong tien mon", "thanh tien", "subtotal", "tien mon", "tong tien hang"]
    static let totalWords = ["tong cong", "tong thanh toan", "thanh toan", "tong tien", "tong", "total", "tong so tien", "so tien thanh toan", "khach tra"]
    static let noiseWords = ["grabpay", "moca", "momo", "shopeepay", "airpay", "zalopay", "vnpay", "tien mat", "the tin dung", "the ghi no", "tai xe",
                             "dia chi", "giao den", "giao toi", "ma don", "ma don hang", "don hang", "dat luc", "giao luc", "thoi gian", "hinh thuc",
                             "phuong thuc", "ghi chu", "danh gia", "dat lai", "ho tro", "lien he", "bien so", "khoang cach", "km", "diem thuong",
                             "grabrewards", "xu", "shopee xu", "visa", "mastercard", "cash"]

    /// Running state while the order is read top to bottom.
    private struct Reader {
        var receipt = ParsedReceipt()
        var lastItem: Int?
        var pendingItem: (qty: Decimal, name: String)?
        var sawItem = false
        /// "+ Kem cheese" read without its price, which Vision put on the next row.
        var bareAddOn = false

        /// Add-ons and options only belong to a dish while the fee block has not started.
        var inItemArea: Bool { receipt.charges.isEmpty && receipt.subtotal == nil && receipt.printedTotal == nil }

        mutating func addItem(qty: Decimal, name: String, amount: Decimal?) {
            sawItem = true
            guard let amount else { pendingItem = (qty, name); return }
            receipt.items.append(ParsedItem(name: name, quantity: qty, price: amount))
            lastItem = receipt.items.count - 1
            pendingItem = nil
        }

        mutating func addPrice(_ amount: Decimal) {
            if let pending = pendingItem {
                addItem(qty: pending.qty, name: pending.name, amount: amount)
            } else if bareAddOn, let index = lastItem, inItemArea {
                receipt.items[index].price += amount
            }
        }

        mutating func addNote(_ name: String, amount: Decimal?) {
            guard let index = lastItem, pendingItem == nil, inItemArea else { return }
            receipt.items[index].price += amount ?? 0
            receipt.items[index].name = DeliveryParser.appendNote(receipt.items[index].name, note: name)
        }

        mutating func addOption(_ name: String) {
            if name.count <= 40, DeliveryParser.isOption(name) { addNote(name, amount: nil) }
        }

        mutating func apply(_ line: Line) {
            defer { bareAddOn = line.isBareAddOn }
            switch line {
            case .item(let qty, let name, let amount): addItem(qty: qty, name: name, amount: amount)
            case .lonePrice(let amount): addPrice(amount)
            case .addOn(let name, let amount): addNote(name, amount: amount)
            case .text(let name): addOption(name)
            case .subtotal(let amount): receipt.subtotal = amount
            case .charge(let charge): receipt.charges.append(charge)
            // The first "Tổng" after the fees wins; later "Thanh toán 57.000" lines repeat it.
            case .total(let amount): if receipt.printedTotal == nil { receipt.printedTotal = amount }
            case .noise: break
            }
        }
    }

    public static func parse(lines: [String]) -> ParsedReceipt? {
        var reader = Reader()
        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { continue }
            reader.apply(classify(line, afterItems: reader.sawItem))
        }
        guard !reader.receipt.items.isEmpty else { return nil }
        if reader.receipt.printedTotal == nil, reader.receipt.charges.isEmpty { reader.receipt.printedTotal = reader.receipt.subtotal }
        return reader.receipt
    }

    private static func classify(_ line: String, afterItems: Bool) -> Line {
        let amount = TextFold.trailingAmount(line)
        let head = TextFold.head(line)
        if let item = quantityItem(head, amount: amount?.value) { return item }
        if head.isEmpty, let amount { return amount.negative ? .noise : .lonePrice(amount.value) }
        guard let amount else { return unpriced(head) }
        return priced(head, amount: amount, afterItems: afterItems)
    }

    /// "1x Cơm tấm", "2 x Trà đá", "x2 Trà sữa", "Trà sữa x2".
    private static func quantityItem(_ head: String, amount: Decimal?) -> Line? {
        guard let (qtyText, name) = quantityAndName(head), let qty = Decimal(string: qtyText) else { return nil }
        return .item(qty: qty, name: clean(name), amount: amount)
    }

    private static func quantityAndName(_ head: String) -> (String, String)? {
        if let match = head.wholeMatch(of: /(?<qty>\d{1,2})\s*[xX×]\s+(?<name>.*\p{L}.*)/) {
            return (String(match.qty), String(match.name))
        }
        if let match = head.wholeMatch(of: /[xX×]\s*(?<qty>\d{1,2})\s+(?<name>.*\p{L}.*)/) {
            return (String(match.qty), String(match.name))
        }
        if let match = head.wholeMatch(of: /(?<name>.*\p{L}.*?)\s+[xX×]\s*(?<qty>\d{1,2})/) {
            return (String(match.qty), String(match.name))
        }
        return nil
    }

    private static func unpriced(_ head: String) -> Line {
        if TextFold.contains(head, any: noiseWords) || head.count < 2 { return .noise }
        if head.hasPrefix("+") || head.hasPrefix("-") || head.hasPrefix("•") { return .addOn(name: clean(head), amount: nil) }
        return .text(clean(head))
    }

    private static func priced(_ head: String, amount: (value: Decimal, negative: Bool), afterItems: Bool) -> Line {
        if let charge = charge(head, amount: amount, afterItems: afterItems) { return .charge(charge) }
        let padded = TextFold.padded(head)
        if TextFold.starts(head, any: subtotalWords) || padded.wholeMatch(of: /\s*tong\s*\d*\s*mon\s*/) != nil { return .subtotal(amount.value) }
        if TextFold.starts(head, any: totalWords) { return .total(amount.value) }
        if TextFold.contains(head, any: noiseWords) { return .noise }
        if head.hasPrefix("+") || TextFold.starts(head, any: ["them", "topping", "size", "add"]) { return .addOn(name: clean(head), amount: amount.value) }
        // A dish printed without a quantity marker ("Cơm tấm sườn 55.000₫").
        return .item(qty: 1, name: clean(head), amount: amount.value)
    }

    /// Delivery and platform fees are per order (equal); food discounts follow the food, delivery discounts the delivery.
    private static func charge(_ head: String, amount: (value: Decimal, negative: Bool), afterItems: Bool) -> Charge? {
        let shipping = TextFold.contains(head, any: shippingWords + ["freeship"])
        let discount = TextFold.contains(head, any: discountWords) || (amount.negative && afterItems && !TextFold.contains(head, any: noiseWords))
        if discount { return Charge(kind: .discount, value: .fixed(amount.value), allocation: shipping ? .equal : .proportional) }
        if shipping { return Charge(kind: .shipping, value: .fixed(amount.value)) }
        if TextFold.contains(head, any: feeWords) { return Charge(kind: .fee, value: .fixed(amount.value)) }
        if TextFold.starts(head, any: tipWords) { return Charge(kind: .tip, value: .fixed(amount.value), allocation: .equal) }
        return nil
    }

    private static func clean(_ text: String) -> String {
        text.trimmingCharacters(in: CharacterSet(charactersIn: " +-•*:·\t"))
    }

    static func appendNote(_ name: String, note: String) -> String {
        guard !note.isEmpty else { return name }
        if name.hasSuffix(")"), name.contains("(") { return String(name.dropLast()) + ", \(note))" }
        return "\(name) (\(note))"
    }

    /// Option words printed under a drink or dish ("Ít đá", "Size L", "50% đường", "Không hành").
    static func isOption(_ text: String) -> Bool {
        text.contains("%") || TextFold.starts(text, any: ["it", "nhieu", "khong", "them", "size", "da", "nong", "lanh", "duong", "topping", "cay", "vua",
                                                           "lon", "nho", "sot", "rau", "hanh", "an kem", "ghi chu mon", "note"])
    }
}
