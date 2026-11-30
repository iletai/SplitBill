import BaseNavigationStack
import SwiftUI

/// Colour themes: Lantern is free, the rest need Pro (tapping one opens the paywall).
struct ThemeSection: View {
    @AppStorage(AppTheme.storageKey) private var theme = AppTheme.lantern.rawValue
    @Environment(\.isPro) private var isPro
    @Environment(AppRouter.self) private var router

    var body: some View {
        Section("set.theme") {
            ForEach(AppTheme.allCases) { item in
                Button {
                    if item.isFree || isPro { theme = item.rawValue } else { _ = router.present(cover: .paywall) }
                } label: {
                    HStack {
                        Circle().fill(item.tint).frame(width: 24, height: 24).accessibilityHidden(true)
                        Text(item.titleKey).foregroundStyle(Color(.ink))
                        Spacer()
                        if !item.isFree && !isPro { Image(systemName: "crown.fill").foregroundStyle(Color(.lanternInk)) }
                        if theme == item.rawValue { Image(systemName: "checkmark") }
                    }
                    .frame(minHeight: 44)
                }
                .accessibilityAddTraits(theme == item.rawValue ? .isSelected : [])
            }
        }
    }
}
