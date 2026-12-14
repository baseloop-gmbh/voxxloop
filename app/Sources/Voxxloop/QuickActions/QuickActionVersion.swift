/// One result of a quick action. Every attempt is kept until the overlay closes.
struct QuickActionVersion: Equatable, Sendable, Identifiable {
    enum Origin: Equatable, Sendable {
        /// The action ran on the original text.
        case action
        /// The same action ran again.
        case again
        /// The result before was changed by a spoken correction.
        case refinement(String)
    }

    /// Counted from 1, in the order the versions were made.
    let id: Int
    let action: QuickAction
    let direction: TranslationDirection?
    let origin: Origin
    let text: String
}
