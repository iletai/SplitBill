import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

/// Vietnamese electronic invoice (NĐ 123/2020, TT 78/2021 XML: `HDon/DLHDon/NDHDon`). The XML is the legal source, so it
/// is read exactly: no OCR guesswork, every row and rate as printed.
public enum EInvoiceXML {
    public struct Invoice: Sendable, Equatable {
        public var seller: String?
        public var sellerTaxCode: String?
        public var number: String?
        public var date: String?
        public var items: [ParsedItem] = []
        public var discounts: Decimal = 0
        public var subtotal: Decimal?
        public var tax: Decimal?
        public var total: Decimal?
    }

    public static func parse(_ data: Data) -> Invoice? {
        let delegate = Collector()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        guard parser.parse() || !delegate.rows.isEmpty else { return nil }
        var invoice = Invoice()
        invoice.seller = delegate.value("NBan/Ten")
        invoice.sellerTaxCode = delegate.value("NBan/MST")
        invoice.number = delegate.value("TTChung/SHDon")
        invoice.date = delegate.value("TTChung/NLap")
        for row in delegate.rows {
            let nature = row["TChat"].flatMap { Int($0) } ?? 1
            let amount = number(row["ThTien"]) ?? 0
            switch nature {
            case 3:                 // chiết khấu thương mại
                invoice.discounts += abs(amount)
            case 4:                 // ghi chú, diễn giải
                continue
            default:
                guard let name = row["THHDVu"]?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { continue }
                let quantity = number(row["SLuong"]) ?? 1
                // Promotional rows (TChat 2) are free goods: kept so the list matches the paper, at 0 đ.
                invoice.items.append(ParsedItem(name: name, quantity: quantity, price: nature == 2 ? 0 : amount))
            }
        }
        invoice.subtotal = number(delegate.value("TToan/TgTCThue"))
        invoice.tax = number(delegate.value("TToan/TgTThue"))
        invoice.total = number(delegate.value("TToan/TgTTTBSo"))
        if let commercialDiscount = number(delegate.value("TToan/TTCKTMai")), commercialDiscount > 0, invoice.discounts == 0 {
            invoice.discounts = commercialDiscount
        }
        return invoice.items.isEmpty ? nil : invoice
    }

    /// The invoice as a reading for the review screen: VAT as one fixed charge, commercial discount as a discount.
    public static func receipt(_ invoice: Invoice) -> ParsedReceipt {
        var receipt = ParsedReceipt()
        receipt.items = invoice.items
        if invoice.discounts > 0 { receipt.charges.append(Charge(kind: .discount, value: .fixed(invoice.discounts))) }
        if let tax = invoice.tax, tax > 0 { receipt.charges.append(Charge(kind: .tax, value: .fixed(tax))) }
        receipt.subtotal = invoice.items.reduce(0) { $0 + $1.price }
        receipt.printedTotal = invoice.total
        return receipt
    }

    /// "1.250.000" never appears in the XML; amounts are plain decimals ("1250000", "1250000.00").
    static func number(_ text: String?) -> Decimal? {
        guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        return Decimal(string: text.replacingOccurrences(of: ",", with: "."), locale: Locale(identifier: "en_US_POSIX"))
    }

    private final class Collector: NSObject, XMLParserDelegate {
        var path: [String] = []
        var text = ""
        var values: [String: String] = [:]
        var rows: [[String: String]] = []
        var row: [String: String]?

        func value(_ suffix: String) -> String? {
            values.first { $0.key.hasSuffix("/" + suffix) }?.value
        }

        func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?,
                    attributes attributeDict: [String: String] = [:]) {
            path.append(local(elementName))
            text = ""
            if local(elementName) == "HHDVu" { row = [:] }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            text += string
        }

        func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
            let name = local(elementName)
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if name == "HHDVu", let current = row {
                rows.append(current)
                row = nil
            } else if row != nil, !trimmed.isEmpty {
                row?[name] = trimmed
            } else if !trimmed.isEmpty {
                let key = path.joined(separator: "/")
                // Keep the first value: TToan/.../TSuat repeats per rate block.
                if values[key] == nil { values[key] = trimmed }
            }
            text = ""
            path.removeLast()
        }

        private func local(_ name: String) -> String {
            name.split(separator: ":").last.map(String.init) ?? name
        }
    }
}

/// The payment QR many Vietnamese bills print ("Quét mã để thanh toán"): an EMVCo / VietQR payload. Its amount (tag 54)
/// is what the shop expects to receive, a second opinion on the printed total.
public enum PaymentQR {
    public struct Info: Sendable, Equatable {
        public var amount: Decimal?
        public var merchantName: String?
        public var bankBIN: String?
        public var account: String?
        public var note: String?
    }

    public static func parse(_ payload: String) -> Info? {
        guard payload.hasPrefix("000201"), let fields = tlv(payload) else { return nil }
        var info = Info()
        info.amount = fields["54"].flatMap { Decimal(string: $0, locale: Locale(identifier: "en_US_POSIX")) }
        info.merchantName = fields["59"]
        if let merchant = fields["38"].flatMap(tlv), let beneficiary = merchant["01"].flatMap(tlv) {
            info.bankBIN = beneficiary["00"]
            info.account = beneficiary["01"]
        }
        info.note = fields["62"].flatMap(tlv)?["08"]
        return info
    }

    /// Two-digit tag, two-digit length, value; nil when the lengths run past the end.
    static func tlv(_ text: String) -> [String: String]? {
        var fields: [String: String] = [:]
        var index = text.startIndex
        while index < text.endIndex {
            guard text.distance(from: index, to: text.endIndex) >= 4 else { return nil }
            let tag = String(text[index..<text.index(index, offsetBy: 2)])
            guard let length = Int(text[text.index(index, offsetBy: 2)..<text.index(index, offsetBy: 4)]) else { return nil }
            let start = text.index(index, offsetBy: 4)
            guard text.distance(from: start, to: text.endIndex) >= length else { return nil }
            let end = text.index(start, offsetBy: length)
            fields[tag] = String(text[start..<end])
            index = end
        }
        return fields
    }
}

/// The QR printed on a cash-register e-invoice ("Hóa đơn khởi tạo từ máy tính tiền"): usually a lookup link, sometimes a
/// field list with the seller's tax code and the total. Nothing is fetched: the app shows the link and uses any total.
public enum EInvoiceQR {
    public struct Info: Sendable, Equatable {
        public var lookupURL: URL?
        public var sellerTaxCode: String?
        public var total: Decimal?
    }

    public static func parse(_ payload: String) -> Info? {
        let text = payload.trimmingCharacters(in: .whitespacesAndNewlines)
        if PaymentQR.parse(text) != nil { return nil }
        var info = Info()
        if let url = URL(string: text), let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http" {
            info.lookupURL = url
            if let query = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems {
                for item in query {
                    let key = item.name.lowercased()
                    if ["mst", "taxcode", "tax_code", "masothue"].contains(key) { info.sellerTaxCode = item.value }
                    if ["tongtien", "total", "amount", "tgtttbso", "sotien"].contains(key) { info.total = item.value.flatMap(EInvoiceXML.number) }
                }
            }
            return info
        }
        // Field list: "0312345678;1C25MAA;0000123;20/12/2025;1350490" (separators ; | ,).
        let fields = text.split(whereSeparator: { ";|\n".contains($0) }).map { $0.trimmingCharacters(in: .whitespaces) }
        guard fields.count >= 3 else { return nil }
        info.sellerTaxCode = fields.first { $0.wholeMatch(of: /\d{10}(-\d{3})?/) != nil }
        info.total = fields.reversed().compactMap { field -> Decimal? in
            guard field.wholeMatch(of: /\d{4,12}(\.\d{1,2})?/) != nil, field != info.sellerTaxCode else { return nil }
            return EInvoiceXML.number(field)
        }.first
        return info.sellerTaxCode == nil && info.total == nil ? nil : info
    }
}
