import Foundation

/// Where a dictation went: the app and the title of its window when recording started. It
/// tells later what a dictation was about, such as the project open in a terminal.
struct DictationTarget: Codable, Equatable, Sendable {
    static let maximumTitleLength = 200

    var bundleID: String?
    var appName: String?
    /// On one line and no longer than `maximumTitleLength`; `nil` when the app gives none.
    var windowTitle: String?

    init(bundleID: String? = nil, appName: String? = nil, windowTitle: String? = nil) {
        self.bundleID = bundleID
        self.appName = appName
        let title = windowTitle?.split(whereSeparator: \.isWhitespace).joined(separator: " ") ?? ""
        self.windowTitle = title.isEmpty ? nil : String(title.prefix(Self.maximumTitleLength))
    }

    /// "Rex · voxxloop - Onboarding"; `nil` when nothing is known.
    var summary: String? {
        let parts = [appName ?? bundleID, windowTitle].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
