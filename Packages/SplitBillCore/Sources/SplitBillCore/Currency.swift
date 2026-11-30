import Foundation

/// A currency and how many fraction digits its smallest unit has (VND has none).
public struct Currency: Hashable, Sendable, Codable {
    public let code: String
    public let fractionDigits: Int

    public init(code: String, fractionDigits: Int) {
        self.code = code
        self.fractionDigits = fractionDigits
    }

    public static let vnd = Currency(code: "VND", fractionDigits: 0)
    public static let usd = Currency(code: "USD", fractionDigits: 2)
    public static let eur = Currency(code: "EUR", fractionDigits: 2)
    public static let jpy = Currency(code: "JPY", fractionDigits: 0)
    public static let krw = Currency(code: "KRW", fractionDigits: 0)
    public static let thb = Currency(code: "THB", fractionDigits: 2)

    public static let all: [Currency] = [.vnd, .usd, .eur, .jpy, .krw, .thb]

    /// Unknown codes fall back to two fraction digits.
    public static func forCode(_ code: String) -> Currency {
        all.first { $0.code == code } ?? Currency(code: code, fractionDigits: 2)
    }

    /// Smallest representable amount, e.g. 1 for VND, 0.01 for USD.
    public var unit: Decimal { Decimal(sign: .plus, exponent: -fractionDigits, significand: 1) }

    /// Plain rounding (half away from zero) to the currency's smallest unit.
    public func round(_ value: Decimal) -> Decimal {
        var input = value
        var output = Decimal()
        NSDecimalRound(&output, &input, fractionDigits, .plain)
        return output
    }
}
