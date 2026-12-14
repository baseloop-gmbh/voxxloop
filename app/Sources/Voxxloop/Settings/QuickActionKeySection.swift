import KeyboardShortcuts
import SwiftUI

/// The quick action key: the one shortcut that reaches every action. Sits above the
/// list of actions.
struct QuickActionKeySection: View {
    /// The actions, whose own shortcuts the key cannot take.
    let actions: [QuickAction]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Quick action key")
                Spacer()
                KeyboardShortcuts.Recorder(for: .quickActions)
                    .shortcutValidation(validate)
            }
            Text(
                "Press and release to run the default action. Keep the modifier keys held to choose another: press the key again, an arrow key or a digit, then release."
            )
            .settingsFooter()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    /// The key needs a modifier, because the list is open for as long as it is held, and
    /// it cannot do what another shortcut already does.
    private func validate(_ shortcut: KeyboardShortcuts.Shortcut) -> KeyboardShortcuts.ValidationResult {
        if shortcut.modifiers.isDisjoint(with: [.control, .option, .command, .shift]) {
            return .disallow(reason: String(localized: "The quick action key needs a modifier key such as ⌃ or ⌥."))
        }
        if let other = actions.first(where: { $0.shortcut?.shortcut == shortcut }) {
            return .disallow(reason: String(localized: "“\(other.name)” already uses this shortcut."))
        }
        let own: [KeyboardShortcuts.Name] = [.dictation, .write, .insertLast]
        if QuickActionKey.isReserved(shortcut) || own.contains(where: { $0.shortcut == shortcut }) {
            return .disallow(reason: String(localized: "voxxloop already uses this shortcut."))
        }
        return .allow
    }
}
