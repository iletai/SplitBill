import SwiftUI
import UIKit

/// Keyboard release for every screen: tap outside a text input closes it (SwiftUI has no built-in for this),
/// and `keyboardDismissible()` adds drag-to-dismiss plus a Done button for number pads that have no Return key.
@MainActor
enum KeyboardDismisser {
    private static let handler = Handler()
    /// Attaches the tap recognizer to every window of every connected scene (idempotent). Call once the UI is on screen.
    static func install() {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        for window in windows where !(window.gestureRecognizers ?? []).contains(where: { $0.delegate === handler }) {
            let tap = UITapGestureRecognizer(target: handler, action: #selector(Handler.tapped))
            tap.cancelsTouchesInView = false
            tap.delegate = handler
            window.addGestureRecognizer(tap)
        }
    }

    static func dismiss() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private final class Handler: NSObject, UIGestureRecognizerDelegate {
        @objc func tapped() { KeyboardDismisser.dismiss() }

        /// Touches on text inputs must keep editing; everything else dismisses.
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            var view = touch.view
            while let current = view {
                if current is UITextField || current is UITextView { return false }
                view = current.superview
            }
            return true
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}

extension View {
    /// Apply once to the root scroll container of any screen with text fields.
    func keyboardDismissible() -> some View {
        scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("common.done") { KeyboardDismisser.dismiss() }
                        .accessibilityIdentifier("keyboard.done")
                }
            }
    }
}
