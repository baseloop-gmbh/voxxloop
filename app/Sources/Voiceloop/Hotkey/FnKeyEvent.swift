/// What the Fn key event tap reports.
enum FnKeyEvent: Sendable {
    case pressed
    case released
    /// Another key or modifier changed while Fn was down.
    case otherKey
}
