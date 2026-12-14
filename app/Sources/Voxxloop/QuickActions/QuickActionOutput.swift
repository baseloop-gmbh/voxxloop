/// Where the result of a quick action goes.
enum QuickActionOutput: String, Codable, CaseIterable, Sendable {
    case replaceSelection = "replace"
    case insertAfter = "insert-after"
    case copyToClipboard = "clipboard"
}
