import SwiftUI

/// The capsule above the glow for a quick action: what is happening or what happened,
/// and after an action the buttons for what comes next.
struct QuickActionCapsuleView: View {
    let text: String
    var buttons: [QuickActionButton] = []
    /// The card that is open, whose button is filled.
    var card: QuickActionCard?
    /// Whether Again offers other actions in a menu.
    var hasOtherActions = true
    /// Whether the capsule starts with the orb. A card above it has the orb in its header.
    var showsOrb = true
    /// The app waits: a light runs around the loop in the orb.
    var isBusy = false
    /// A spoken correction is being recorded: the button that ends it is filled.
    var isListening = false
    /// The text says what went wrong: the capsule is red.
    var isFailure = false
    var onButton: (QuickActionButton) -> Void = { _ in }
    var onAgainMenu: () -> Void = {}

    var body: some View {
        HStack(spacing: 6) {
            if showsOrb {
                OverlayOrb(content: isFailure ? .failed : isBusy ? .running : .loop)
                    .padding(.trailing, 3)
            }
            OverlayCapsuleText(text: text, isPlain: isFailure)
                .padding(.trailing, buttons.isEmpty ? 0 : 6)
            ForEach(buttons) { button in
                if button == .again {
                    again
                } else {
                    Button(button.title) { onButton(button) }
                        .buttonStyle(OverlayPillButtonStyle(kind: kind(of: button)))
                }
            }
        }
        .padding(.leading, showsOrb ? 6 : 16)
        .padding(.trailing, buttons.isEmpty ? 16 : 6)
        .frame(minHeight: 38)
        .overlaySurface(Capsule(style: .circular), kind: isFailure ? .failed : .capsule)
        .frame(maxWidth: 560)
    }

    /// Changes is the most likely next choice, and brand blue while its card is open.
    private func kind(of button: QuickActionButton) -> OverlayPillButtonStyle.Kind {
        if button == .correct, isListening { return .active }
        guard button == .changes else { return .quiet }
        return card == .changes ? .active : .prominent
    }

    /// Again runs the same action once more; the arrow next to it opens the other actions.
    private var again: some View {
        HStack(spacing: 2) {
            Button(QuickActionButton.again.title) { onButton(.again) }
                .buttonStyle(OverlayPillButtonStyle())
            if hasOtherActions {
                Button(action: onAgainMenu) {
                    Image(systemName: "chevron.up")
                        .font(.system(size: 9, weight: .semibold))
                        .padding(.horizontal, -4)
                }
                .buttonStyle(OverlayPillButtonStyle(kind: card == .againMenu ? .active : .quiet))
                .accessibilityLabel(Text("Other actions"))
            }
        }
    }
}
