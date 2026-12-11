import Foundation
import Observation
import ServiceManagement

/// Opening the app at login, through `SMAppService` (macOS 13 and later).
@MainActor
@Observable
final class LoginItem {
    private(set) var status: SMAppService.Status

    init() {
        status = SMAppService.mainApp.status
    }

    var isEnabled: Bool {
        get { status == .enabled || status == .requiresApproval }
        set { set(newValue) }
    }

    /// macOS registered the app but waits for the user to allow it in System Settings.
    var needsApproval: Bool { status == .requiresApproval }

    func refresh() {
        status = SMAppService.mainApp.status
    }

    func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    private func set(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            Log.settings.error("Login item change failed: \(error.localizedDescription, privacy: .public)")
        }
        refresh()
    }
}
