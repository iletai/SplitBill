import SwiftUI

/// Onboarding on first run, then the tab shell. Routers live per tab (see MainTabView).
struct RootView: View {
    @AppStorage(OnboardingView.completedKey) private var hasCompletedOnboarding = false
    @AppStorage(AppAppearance.storageKey) private var appearance = AppAppearance.system.rawValue
    @AppStorage(AppTheme.storageKey) private var theme = AppTheme.lantern.rawValue
    @Environment(\.isPro) private var isPro

    var body: some View {
        Group {
            if hasCompletedOnboarding {
                MainTabView()
            } else {
                OnboardingView {
                    hasCompletedOnboarding = true
                }
            }
        }
        .tint((isPro ? AppTheme(rawValue: theme) : nil)?.tint ?? AppTheme.lantern.tint)
        .preferredColorScheme(AppAppearance(rawValue: appearance)?.colorScheme)
    }
}
