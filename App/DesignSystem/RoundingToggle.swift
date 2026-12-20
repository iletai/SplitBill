import SplitBillCore
import SwiftUI

/// "Round to 1.000 đ, the odd part goes to whoever paid": one switch under every split.
struct RoundingToggle: View {
    @Bindable var draft: ExpenseDraft

    var body: some View {
        if draft.currency.fractionDigits == 0 {
            Toggle(isOn: Binding(get: { draft.roundingStep != nil },
                                 set: { draft.roundingStep = $0 ? (ExpenseDraft.defaultRounding(for: draft.currency) ?? 1000) : nil })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("split.round.title \(Money.string(draft.roundingStep ?? 1000, draft.currency))").font(.subheadline.weight(.semibold))
                    Group { draft.multiPayer ? Text("split.round.body.multi") : Text("split.round.body \(draft.payerName)") }
                        .font(.caption).foregroundStyle(Color(.inkSecondary))
                }
            }
            .tint(Color(.lantern))
            .frame(minHeight: 44)
            .accessibilityIdentifier("split.rounding")
        }
    }
}
