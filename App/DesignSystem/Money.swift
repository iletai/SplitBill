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
    /// Home rows: the amount on top, coloured and signed, with a small word under it.
    var compact = false

    var body: some View {
        if compact { compactBody } else { fullBody }
    }

    private var compactBody: some View {
        VStack(alignment: .trailing, spacing: 2) {
            if balance == 0 {
                Label("balance.settled", systemImage: "checkmark").font(.footnote.weight(.semibold)).foregroundStyle(Color(.owed))
            } else {
                Text("\(balance > 0 ? "+" : "−") \(Money.string(abs(balance), currency))")
                    .amountFont(.body, weight: .semibold)
                    .foregroundStyle(Color(balance > 0 ? .owed : .owe))
                Text(balance > 0 ? "balance.owed.short" : "balance.owe.short").font(.caption2).foregroundStyle(Color(.inkMeta))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(balance == 0 ? Text("balance.settled")
                            : Text(balance > 0 ? "balance.owed.label" : "balance.owe.label") + Text(" ") + Text(Money.spoken(abs(balance), currency)))
    }

    private var fullBody: some View {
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
