import SplitBillCore
import SwiftUI

/// Formatting of money for display and VoiceOver. VND shows no decimals.
enum Money {
    static func string(_ amount: Decimal, _ currency: Currency, locale: Locale = .current) -> String {
        amount.formatted(.currency(code: currency.code).locale(locale).precision(.fractionLength(currency.fractionDigits)))
    }

    /// Spoken form, e.g. "767.270 đồng Việt Nam".
    static func spoken(_ amount: Decimal, _ currency: Currency, locale: Locale = .current) -> String {
        amount.formatted(.currency(code: currency.code).locale(locale).presentation(.fullName)
            .precision(.fractionLength(currency.fractionDigits)))
    }
}

/// A money amount with a spoken accessibility label and rolling digits.
struct MoneyText: View {
    let amount: Decimal
    let currency: Currency
    var style: Font.TextStyle = .body
    var weight: Font.Weight = .semibold

    var body: some View {
        Text(Money.string(amount, currency))
            .amountFont(style, weight: weight)
            .contentTransition(.numericText())
            .accessibilityLabel(Money.spoken(amount, currency))
    }
}

/// Owe/owed label: arrow + word + amount, never colour only.
struct BalanceLabel: View {
    let balance: Decimal
    let currency: Currency
    var alignment: HorizontalAlignment = .trailing

    var body: some View {
        VStack(alignment: alignment, spacing: 2) {
            if balance == 0 {
                Label("balance.settled", systemImage: "checkmark.seal.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(.owed))
            } else {
                Label(balance > 0 ? "balance.owed.label" : "balance.owe.label",
                      systemImage: balance > 0 ? "arrow.down.left" : "arrow.up.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(balance > 0 ? .owed : .owe))
                MoneyText(amount: abs(balance), currency: currency, style: .title3, weight: .bold)
                    .foregroundStyle(Color(.ink))
            }
        }
        .accessibilityElement(children: .combine)
    }
}
