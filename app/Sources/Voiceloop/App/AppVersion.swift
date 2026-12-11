import Foundation

/// The app's version as read from its Info.plist, e.g. "0.1.0 (1)".
struct AppVersion: Equatable, Sendable, CustomStringConvertible {
    let marketing: String
    let build: String

    init(marketing: String, build: String) {
        self.marketing = marketing
        self.build = build
    }

    init(infoDictionary: [String: Any]) {
        self.marketing = Self.value(for: "CFBundleShortVersionString", in: infoDictionary) ?? "0.0.0"
        self.build = Self.value(for: "CFBundleVersion", in: infoDictionary) ?? "0"
    }

    var description: String {
        "\(marketing) (\(build))"
    }

    private static func value(for key: String, in infoDictionary: [String: Any]) -> String? {
        guard let value = infoDictionary[key] as? String else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
