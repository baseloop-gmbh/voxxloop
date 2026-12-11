import AppKit
import SwiftUI
import Testing

@testable import Voiceloop

/// Renders the settings window off-screen to PNG files for a visual check, in light
/// and dark mode. Runs only with `make snapshots`, which sets SNAPSHOT_DIR.
@MainActor
struct SettingsSnapshotTests {
    private nonisolated static let directory = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"]

    @Test(.enabled(if: directory != nil), arguments: [NSAppearance.Name.aqua, .darkAqua])
    func rendersSettings(_ appearance: NSAppearance.Name) async throws {
        let directory = try #require(Self.directory)
        let controller = DictationController(
            recorder: FakeAudioRecorder(),
            transcriber: FakeTranscriber(),
            inserter: FakeTextInserter(),
            modeResolver: FakeModeResolver(),
            polisher: FakePolisher(availability: .disabled)
        )
        await controller.prepare()

        let hosting = NSHostingView(
            rootView: SettingsView(
                hotkey: HotkeyMonitor(),
                controller: controller,
                cleanup: CleanupSettings(defaults: UserDefaults(suiteName: "SettingsSnapshotTests") ?? .standard),
                apiKeys: FakeAPIKeyStore(),
                polisher: ClaudePolisher(keyStore: FakeAPIKeyStore(), settings: CleanupSettings())
            ))
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 300),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.appearance = NSAppearance(named: appearance)
        window.contentView = hosting
        window.setContentSize(hosting.fittingSize)
        hosting.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .seconds(1))

        let rep = try #require(hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds))
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        let png = try #require(rep.representation(using: .png, properties: [:]))
        try png.write(to: URL(filePath: directory).appending(path: "settings-\(appearance.rawValue).png"))
    }
}
