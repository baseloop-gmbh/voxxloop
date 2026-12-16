import Foundation

/// The page in System Settings where the user allows voxxloop to control other apps.
/// macOS has renamed it twice and changed how an app gets onto its list.
enum ControlSettingsPane: CaseIterable, Sendable {
    case accessibility
    /// macOS 27.0 to 27.2.
    case deviceControl
    /// Since macOS 27.3. Apps without an entitlement from Apple cannot show a prompt any
    /// more; the user adds them by hand and chooses between single apps and the whole Mac.
    case protectionOverride

    static let current: ControlSettingsPane = pane(for: ProcessInfo.processInfo.operatingSystemVersion)

    static func pane(for version: OperatingSystemVersion) -> ControlSettingsPane {
        switch (version.majorVersion, version.minorVersion) {
        case (...26, _): .accessibility
        case (27, ..<3): .deviceControl
        default: .protectionOverride
        }
    }

    /// The name as macOS writes it.
    var name: String {
        switch self {
        case .accessibility: String(localized: "Accessibility")
        case .deviceControl: String(localized: "Device Control and Data Access")
        case .protectionOverride: String(localized: "System & App Protection Override")
        }
    }

    /// Opens the page under each of its names.
    static let url = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
}
