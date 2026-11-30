import SwiftUI

/// Paywall host (cover or sheet). `limitReached` adds the free-scan context banner.
struct PaywallHostView: View {
    var limitReached = false

    var body: some View {
        PaywallView(limitReached: limitReached)
    }
}
