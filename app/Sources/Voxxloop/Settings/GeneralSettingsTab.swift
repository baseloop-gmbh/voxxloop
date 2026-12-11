import AppKit
import SwiftUI

struct GeneralSettingsTab: View {
    let hotkey: HotkeyMonitor
    let general: GeneralSettings
    let loginItem: LoginItem
    let microphone: MicrophoneSettings
    let sounds: DictationSounds
    let updater: AppUpdater

    var body: some View {
        @Bindable var general = general
        @Bindable var loginItem = loginItem
        @Bindable var microphone = microphone
        @Bindable var sounds = sounds
        @Bindable var updater = updater

        Form {
            DictationKeysSection(hotkey: hotkey)

            Section {
                Toggle("Sound at start and stop", isOn: $sounds.isEnabled)
            }

            Section {
                Picker("Microphone", selection: $microphone.preferredUID) {
                    Text("System Default").tag(String?.none)
                    Divider()
                    ForEach(microphone.devices) { device in
                        Text(device.name).tag(String?.some(device.uid))
                    }
                    if let uid = microphone.preferredUID, !microphone.isPreferredConnected {
                        Text("\(microphone.preferredName ?? uid) (not connected)").tag(String?.some(uid))
                    }
                }
                Picker("Language", selection: $general.language) {
                    Text("Automatic").tag(Language?.none)
                    Text(verbatim: "Deutsch").tag(Language?.some(.german))
                    Text(verbatim: "English").tag(Language?.some(.english))
                }
            } header: {
                Text("Speech")
            } footer: {
                Text("Speech is transcribed on this Mac. Audio is never stored or sent anywhere.")
                    .settingsFooter()
            }

            if updater.isAvailable {
                Section("Updates") {
                    Toggle("Check for updates automatically", isOn: $updater.checksAutomatically)
                }
            }

            Section("Startup") {
                Toggle("Open at login", isOn: $loginItem.isEnabled)
                if loginItem.needsApproval {
                    SettingsHint(
                        "Allow voxxloop in Login Items.", button: "Open Settings…",
                        action: loginItem.openSystemSettings)
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            loginItem.refresh()
        }
    }
}
