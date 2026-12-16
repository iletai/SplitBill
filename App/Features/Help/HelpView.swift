import SwiftUI

/// Self-service help: FAQ, contact, refunds, legal. Reachable from Settings.
struct HelpView: View {
    private let faqs = FAQ.all

    var body: some View {
        List {
            Section("help.faq") {
                ForEach(faqs) { faq in
                    DisclosureGroup {
                        Text(faq.answerKey)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    } label: {
                        Text(faq.questionKey)
                    }
                }
            }

            Section("help.contact") {
                if let email = AppConfiguration.supportEmail, let url = URL(string: "mailto:\(email)") {
                    Link(destination: url) {
                        Label("help.email", systemImage: "envelope")
                    }
                }
                if let url = AppConfiguration.supportURL {
                    Link(destination: url) {
                        Label("help.website", systemImage: "safari")
                    }
                }
                if let url = URL(string: "https://reportaproblem.apple.com") {
                    Link(destination: url) {
                        Label("help.refund", systemImage: "arrow.uturn.backward.circle")
                    }
                }
            }

            legalSection
        }
        .scrollContentBackground(.hidden)
        .canvasBackground()
        .navigationTitle("help.title")
        .toolbarVisibility(.hidden, for: .tabBar)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("help.root")
    }

    @ViewBuilder
    private var legalSection: some View {
        if AppConfiguration.privacyURL != nil || AppConfiguration.termsURL != nil {
            Section("help.legal") {
                if let url = AppConfiguration.privacyURL {
                    Link("help.privacy", destination: url)
                }
                if let url = AppConfiguration.termsURL {
                    Link("help.terms", destination: url)
                }
            }
        }
    }
}

private struct FAQ: Identifiable {
    let id: Int
    let questionKey: LocalizedStringKey
    let answerKey: LocalizedStringKey

    static var all: [FAQ] {
        [
            FAQ(id: 0, questionKey: "help.q1", answerKey: "help.a1"),
            FAQ(id: 1, questionKey: "help.q2", answerKey: "help.a2"),
            FAQ(id: 2, questionKey: "help.q3", answerKey: "help.a3"),
            FAQ(id: 3, questionKey: "help.q4", answerKey: "help.a4"),
            FAQ(id: 4, questionKey: "help.q5", answerKey: "help.a5"),
            FAQ(id: 5, questionKey: "help.q6", answerKey: "help.a6")
        ]
    }
}

#Preview {
    NavigationStack {
        HelpView()
    }
}
