import AppKit
import SwiftUI

struct GeneralSettingsTab: View {
    let permissions: PermissionMonitor
    let hotkey: HotkeyMonitor
    let general: GeneralSettings
    let loginItem: LoginItem
    let microphone: MicrophoneSettings
    let sounds: DictationSounds
    let updater: AppUpdater

    var body: some View {
        @Bindable var general = general
        @Bindable var microphone = microphone
        @Bindable var sounds = sounds

        GlassForm {
            DictationKeysSection(hotkey: hotkey)

            ControlAccessSection(permissions: permissions)

            GlassSection {
                Toggle("Sound at start and stop", isOn: $sounds.isEnabled)
            }

            GlassSection {
                GlassPicker("Microphone", selection: $microphone.preferredUID) {
                    Text("System Default").tag(String?.none)
                    Divider()
                    ForEach(microphone.devices) { device in
                        Text(device.name).tag(String?.some(device.uid))
                    }
                    if let uid = microphone.preferredUID, !microphone.isPreferredConnected {
                        Text("\(microphone.preferredName ?? uid) (not connected)").tag(String?.some(uid))
                    }
                }
                GlassPicker("Language", selection: $general.language) {
                    Text("Automatic").tag(Language?.none)
                    Text(verbatim: "Deutsch").tag(Language?.some(.german))
                    Text(verbatim: "English").tag(Language?.some(.english))
                }
            } header: {
                Text("Speech")
            } footer: {
                Text(
                    "Speech is transcribed on this Mac. Audio is never sent anywhere, and kept only if you switch that on in History."
                )
                .settingsFooter()
            }

            if updater.isAvailable, !loginItem.needsApproval {
                // Two short sections share a line.
                HStack(alignment: .top, spacing: SettingsPage.listSpacing) {
                    updates
                    startup
                }
            } else {
                if updater.isAvailable {
                    updates
                }
                startup
            }
        }
        .settingsPage()
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            loginItem.refresh()
        }
    }

    private var updates: some View {
        @Bindable var updater = updater
        return GlassSection("Updates") {
            Toggle("Check for updates automatically", isOn: $updater.checksAutomatically)
        }
    }

    private var startup: some View {
        @Bindable var loginItem = loginItem
        return GlassSection("Startup") {
            Toggle("Open at login", isOn: $loginItem.isEnabled)
            if loginItem.needsApproval {
                SettingsHint(
                    "Allow voxxloop in Login Items.", button: "Open Settings…",
                    action: loginItem.openSystemSettings)
            }
        }
    }
}
