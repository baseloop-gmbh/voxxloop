/// Where the result of a quick action ended up.
enum QuickActionOutcome: Equatable, Sendable {
    case replaced
    case insertedAfter
    /// On the clipboard: the action is set to copy, or the text could not be edited.
    case copied
}
