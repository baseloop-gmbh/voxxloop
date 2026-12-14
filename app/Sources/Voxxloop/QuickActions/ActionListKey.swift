/// What the keyboard does to the list of actions while it is open (SPEC section 13).
enum ActionListKey: Equatable, Sendable {
    /// Arrow down, or the quick action key again: the highlight moves on.
    case next
    /// Arrow up.
    case previous
    /// A digit from 1 to 9: the action at that position runs at once.
    case digit(Int)
    /// Return: the highlighted action runs.
    case run
    case escape
}
