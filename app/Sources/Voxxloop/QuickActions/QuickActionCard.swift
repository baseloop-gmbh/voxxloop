/// What is open above the capsule after an action.
enum QuickActionCard: Equatable, Sendable {
    /// The difference between the original text and the result.
    case changes
    /// The list of actions, to run one of them on the original text.
    case againMenu
}
