/// Whether the result of a quick action changes the text right away.
enum QuickActionApply: String, Codable, CaseIterable, Sendable {
    case directly
    /// The result is shown first; the text in the app changes only on Apply.
    case preview
}
