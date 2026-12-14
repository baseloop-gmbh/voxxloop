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
    var onButton: (QuickActionButton) -> Void = { _ in }
    var onAgainMenu: () -> Void = {}

    var body: some View {
        HStack(spacing: 5) {
            Text(text)
                .font(.callout.weight(.medium))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .foregroundStyle(.primary)
                .padding(.trailing, buttons.isEmpty ? 0 : 5)
            ForEach(buttons) { button in
                if button == .again {
                    again
                } else {
                    Button(button.title) { onButton(button) }
                        .buttonStyle(
                            OverlayPillButtonStyle(kind: button == .changes && card == .changes ? .active : .quiet))
                }
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, buttons.isEmpty ? 14 : 3)
        .padding(.vertical, buttons.isEmpty ? 7 : 3)
        .overlaySurface(Capsule())
        .frame(maxWidth: 560)
    }

    /// Again runs the same action once more; the arrow next to it opens the other actions.
    private var again: some View {
        HStack(spacing: 1) {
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
