import SwiftUI

/// First-run value tour. No login wall and no permission prompts: permissions wait for the feature that needs them.
struct OnboardingView: View {
    /// Persisted by RootView; UI tests override it with `-hasCompletedOnboarding NO`.
    static let completedKey = "hasCompletedOnboarding"

    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = 0

    private let pages = OnboardingPage.all

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                if page < pages.count - 1 {
                    Button("onb.skip") { onFinish() }
                        .accessibilityIdentifier("onboarding.skip")
                }
            }
            .padding()

            TabView(selection: $page) {
                ForEach(pages) { item in
                    OnboardingPageView(page: item)
                        .tag(item.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(reduceMotion ? nil : .easeInOut, value: page)

            HStack(spacing: 8) {
                ForEach(pages) { item in
                    Circle()
                        .fill(item.id == page ? Color(.lantern) : Color(.fill2))
                        .frame(width: 8, height: 8)
                        .accessibilityHidden(true)
                }
            }
            .padding(.bottom, 24)

            Button(page == pages.count - 1 ? "onb.start" : "onb.next") {
                if page == pages.count - 1 {
                    onFinish()
                } else {
                    withAnimation(reduceMotion ? nil : .easeInOut) {
                        page += 1
                    }
                }
            }
            .buttonStyle(.lantern)
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
            .accessibilityIdentifier("onboarding.primary")
        }
        .canvasBackground()
    }
}

private struct OnboardingPage: Identifiable {
    let id: Int
    let image: ImageResource
    let titleKey: LocalizedStringKey
    let bodyKey: LocalizedStringKey

    static var all: [OnboardingPage] {
        [
            OnboardingPage(id: 0, image: .onboarding1Table, titleKey: "onb.1.title", bodyKey: "onb.1.body"),
            OnboardingPage(id: 1, image: .onboarding2Scan, titleKey: "onb.2.title", bodyKey: "onb.2.body"),
            OnboardingPage(id: 2, image: .onboarding3Qr, titleKey: "onb.3.title", bodyKey: "onb.3.body")
        ]
    }
}

private struct OnboardingPageView: View {
    let page: OnboardingPage

    var body: some View {
        VStack(spacing: 24) {
            Image(page.image)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 280)
                .accessibilityHidden(true)
            Text(page.titleKey)
                .displayFont(.largeTitle)
                .multilineTextAlignment(.center)
            Text(page.bodyKey)
                .font(.body)
                .foregroundStyle(Color(.inkSecondary))
                .multilineTextAlignment(.center)
            if page.id == 2 {
                // Analytics is on by default, so it is disclosed here (and can be turned off in Settings).
                Text("onb.3.privacy")
                    .font(.footnote)
                    .foregroundStyle(Color(.inkMeta))
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    OnboardingView {}
}
