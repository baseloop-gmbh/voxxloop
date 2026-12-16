import AppKit
import SwiftUI

/// Shown while the Fn key is switched on and macOS does not let voxxloop see it.
struct InputMonitoringHint: View {
    var body: some View {
        SettingsHint("Allow voxxloop in Input Monitoring.", button: "Open Settings…") {
            // Puts voxxloop on the list, where the user only has to switch it on.
            InputMonitoringPermission.request()
            if let url = InputMonitoringPermission.settingsURL { NSWorkspace.shared.open(url) }
        }
    }
}
