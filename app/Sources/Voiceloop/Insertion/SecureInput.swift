import Carbon.HIToolbox

/// Whether an app has secure keyboard input on, as password fields and some terminals
/// do. Text must not be typed or pasted then.
enum SecureInput {
    static var isEnabled: Bool { IsSecureEventInputEnabled() }
}
