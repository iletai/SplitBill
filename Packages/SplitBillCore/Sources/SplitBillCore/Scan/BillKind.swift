import Foundation

/// The shape of a bill. Each kind has its own reader on top of the generic line parser; `.auto` lets the classifier decide.
public enum BillKind: String, Codable, Sendable, CaseIterable, Identifiable {
    case auto
    /// Thermal receipt from a restaurant, quán, karaoke, bar (most common).
    case restaurant
    /// Café / milk-tea chains: size and topping lines under the drink.
    case cafe
    /// Paper "Hóa đơn GTGT" with a STT | Tên hàng | ĐVT | SL | Đơn giá | Thành tiền table.
    case vatInvoice
    /// Electronic invoice: XML file, PDF text or the lookup QR printed on a cash-register invoice.
    case eInvoice
    /// Screenshot of a GrabFood / ShopeeFood / Be / Baemin order.
    case delivery
    /// Supermarket / convenience store: barcode lines, weighed goods, line discounts.
    case supermarket
    /// Hand-written bill from a street stall: "150" often means 150.000.
    case handwritten

    public var id: String { rawValue }

    /// Kinds the user can pick on the scan screen (everything but `.auto` is a hint, not a requirement).
    public static let pickable: [BillKind] = [.auto, .restaurant, .vatInvoice, .eInvoice, .delivery, .supermarket, .cafe, .handwritten]
}

/// Food-delivery platforms, used to name the bill and to know which fee words they print.
public enum DeliveryPlatform: String, Codable, Sendable, CaseIterable {
    case grab, shopeeFood, be, baemin, gojek, other
}

/// Something the review screen should tell the user about a reading.
public enum BillWarning: Hashable, Sendable {
    /// Items + charges do not add up to the printed total; `difference` = printed - computed.
    case totalMismatch(difference: Decimal)
    /// No printed total was found, so the sum could not be checked.
    case noPrintedTotal
    /// Some rows were read with low confidence (highlighted).
    case uncertainRows(count: Int)
    /// A hand-written bill: amounts were read as thousands ("150" = 150.000).
    case thousandsShorthand
    /// The payment QR on the bill carries an amount that differs from the printed total.
    case paymentQRMismatch(qrAmount: Decimal)
    /// VAT was printed but is already inside the prices, so it was not added again.
    case inclusiveTax
}
