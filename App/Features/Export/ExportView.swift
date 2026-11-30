import BaseNavigationStack
import SwiftUI

/// Export sheet (Pro): CSV spreadsheet or PDF summary for a date range.
struct ExportView: View {
    let group: SplitGroup
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPro) private var isPro
    @Environment(AppRouter.self) private var router
    @State private var format = Format.csv
    @State private var range = ExportRange.all
    @State private var file: URL?
    @State private var failed = false

    enum Format: CaseIterable { case csv, pdf }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    ForEach(Format.allCases, id: \.self) { item in
                        Button { format = item; file = nil } label: {
                            HStack {
                                Image(systemName: item == .csv ? "tablecells" : "doc.richtext").frame(width: 32)
                                Text(item == .csv ? "exp.csv" : "exp.pdf").font(.headline)
                                Spacer()
                                if format == item { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color(.lanternInk)) }
                            }
                            .frame(minHeight: 44)
                            .card()
                            .overlay { if format == item { RoundedRectangle(cornerRadius: Radius.card).strokeBorder(Color(.lantern), lineWidth: 2) } }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(format == item ? .isSelected : [])
                    }
                    Picker("exp.range", selection: $range) {
                        ForEach(ExportRange.allCases) { Text($0.titleKey).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: range) { file = nil }
                    action
                }
                .padding(Spacing.lg)
            }
            .canvasBackground()
            .navigationTitle("exp.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("common.done") { dismiss() } } }
        }
    }

    @ViewBuilder
    private var action: some View {
        if !isPro {
            Text("exp.pro").foregroundStyle(Color(.inkSecondary))
            Button("pw.cta") { dismiss(); _ = router.present(cover: .paywall) }.buttonStyle(.lantern)
        } else if let file {
            ShareLink(item: file) { Label("exp.cta", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity, minHeight: 50) }
                .buttonStyle(.lantern)
                .accessibilityIdentifier("export.share")
        } else {
            Button("exp.cta") { prepare() }.buttonStyle(.lantern).accessibilityIdentifier("export.prepare")
            if failed { Text("common.error.title").foregroundStyle(Color(.owe)) }
        }
    }

    private func prepare() {
        file = format == .csv ? try? ExportBuilder.writeCSV(group: group, range: range) : ExportBuilder.writePDF(group: group, range: range)
        failed = file == nil
    }
}
