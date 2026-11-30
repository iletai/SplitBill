import SplitBillCore
import SwiftUI

extension SplitMode {
    var titleKey: LocalizedStringKey {
        switch self {
        case .equal: "ex.mode.equal"
        case .items: "ex.mode.items"
        case .percent: "ex.mode.percent"
        case .shares: "ex.mode.shares"
        case .exact: "ex.mode.exact"
        }
    }
}

/// Custom 5-segment strip with a sliding amber pill. VoiceOver sees a segmented Picker.
struct SplitModePicker: View {
    @Binding var mode: SplitMode
    @Namespace private var pill
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(SplitMode.allCases, id: \.self) { item in
                Button { mode = item } label: {
                    Text(item.titleKey)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(mode == item ? Color(.lanternOn) : Color(.inkSecondary))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if mode == item {
                                Capsule().fill(Color(.lantern)).matchedGeometryEffect(id: "pill", in: pill)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("mode.\(item.rawValue)")
            }
        }
        .padding(2)
        .background(Color(.fill2), in: .capsule)
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.75), value: mode)
        .sensoryFeedback(.selection, trigger: mode)
        .accessibilityRepresentation {
            Picker("ex.split", selection: $mode) {
                ForEach(SplitMode.allCases, id: \.self) { Text($0.titleKey).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }
}
