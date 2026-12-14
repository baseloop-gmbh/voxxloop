import Carbon.HIToolbox

/// What the keyboard does to the list of actions while it is open (SPEC section 13).
enum ActionListKey: Equatable, Sendable {
    /// The quick action key again, or an arrow down: the highlight moves on.
    case next
    /// The quick action key with Shift, or an arrow up.
    case previous
    /// A digit from 1 to 9: the action at that position runs at once.
    case digit(Int)
    case escape
    /// The modifiers of the quick action key were let go: the highlighted action runs.
    case released

    private static let digits: [Int: Int] = [
        kVK_ANSI_1: 1, kVK_ANSI_2: 2, kVK_ANSI_3: 3, kVK_ANSI_4: 4, kVK_ANSI_5: 5, kVK_ANSI_6: 6,
        kVK_ANSI_7: 7, kVK_ANSI_8: 8, kVK_ANSI_9: 9,
        kVK_ANSI_Keypad1: 1, kVK_ANSI_Keypad2: 2, kVK_ANSI_Keypad3: 3, kVK_ANSI_Keypad4: 4,
        kVK_ANSI_Keypad5: 5, kVK_ANSI_Keypad6: 6, kVK_ANSI_Keypad7: 7, kVK_ANSI_Keypad8: 8,
        kVK_ANSI_Keypad9: 9,
    ]

    /// The meaning of a key press while the list is open, or `nil` for a key that goes on
    /// to the frontmost app.
    /// - Parameters:
    ///   - quickKey: The key code of the quick action key.
    ///   - shift: Whether Shift is down without being part of the quick action key.
    init?(keyCode: Int, shift: Bool, quickKey: Int) {
        if keyCode == quickKey {
            self = shift ? .previous : .next
        } else if keyCode == kVK_DownArrow {
            self = .next
        } else if keyCode == kVK_UpArrow {
            self = .previous
        } else if keyCode == kVK_Escape {
            self = .escape
        } else if let digit = Self.digits[keyCode] {
            self = .digit(digit)
        } else {
            return nil
        }
    }
}
