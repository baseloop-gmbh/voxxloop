import SwiftUI

@main
struct VoiceloopApp: App {
    private let version = AppVersion(infoDictionary: Bundle.main.infoDictionary ?? [:])

    var body: some Scene {
        MenuBarExtra {
            Text("Version \(version.description)")
            Divider()
            Button("Quit voiceloop") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        } label: {
            Image(systemName: "waveform")
                .accessibilityLabel(Text("voiceloop"))
        }
        .menuBarExtraStyle(.menu)
    }
}
