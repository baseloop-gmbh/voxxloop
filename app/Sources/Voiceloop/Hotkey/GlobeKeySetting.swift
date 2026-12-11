import Foundation

/// The macOS setting "Press 🌐 key to". Anything but "Do Nothing" fires together with
/// voiceloop's Fn shortcut.
enum GlobeKeySetting {
    /// Whether macOS does something of its own when the Globe key is pressed.
    static var hasSystemAction: Bool {
        // 0 is "Do Nothing". The key is missing until the user changes the setting, and
        // the default is not "Do Nothing".
        let value = UserDefaults(suiteName: "com.apple.HIToolbox")?.object(forKey: "AppleFnUsageType") as? Int
        return value != 0
    }

    static let keyboardSettingsURL = URL(string: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension")
}
