import AppKit
import SwiftUI
import Testing

@testable import Voxxloop

/// Renders each page of the first-launch guide to PNG files for a visual check. Runs
/// only with `make snapshots`, which sets SNAPSHOT_DIR.
@MainActor
struct OnboardingSnapshotTests {
    private nonisolated static let directory = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"]

    @Test(.enabled(if: directory != nil))
    func rendersEveryStep() async throws {
        let directory = try #require(Self.directory)
        let controller = DictationController(
            recorder: FakeAudioRecorder(),
            transcriber: FakeTranscriber(),
            inserter: FakeTextInserter(),
            modeResolver: FakeModeResolver(),
            polisher: FakePolisher(availability: .disabled),
            contextCapture: FakeContextCapture()
        )
        await controller.prepare()
        let defaults = UserDefaults(suiteName: "OnboardingSnapshotTests") ?? .standard

        for step in OnboardingStep.allCases {
            let view = OnboardingView(
                controller: controller, permissions: PermissionMonitor(), hotkey: HotkeyMonitor(),
                cleanup: CleanupSettings(defaults: defaults), apiKeys: FakeAPIKeyStore(),
                polisher: ClaudePolisher(keyStore: FakeAPIKeyStore(), settings: CleanupSettings(defaults: defaults)),
                cleanupModels: CleanupModelStore(model: nil, directory: URL.temporaryDirectory),
                claudeModels: .sample(), history: DictationHistory(defaults: defaults, log: nil),
                loginItem: LoginItem(), onFinish: {},
                step: step)
            let hosting = NSHostingView(rootView: view)
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 600, height: 560), styleMask: [.titled], backing: .buffered,
                defer: false)
            window.appearance = NSAppearance(named: .aqua)
            window.contentView = hosting
            hosting.wantsLayer = true
            hosting.layer?.backgroundColor = NSColor(white: 0.93, alpha: 1).cgColor
            hosting.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(500))

            let rep = try #require(hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds))
            hosting.cacheDisplay(in: hosting.bounds, to: rep)
            let png = try #require(rep.representation(using: .png, properties: [:]))
            try png.write(to: URL(filePath: directory).appending(path: "onboarding-\(step.rawValue)-\(step).png"))
        }
    }

    /// The page about other apps as each macOS version and grant shows it.
    @Test(.enabled(if: directory != nil))
    func rendersEveryStateOfTheAccessPage() async throws {
        let directory = try #require(Self.directory)
        for pane in ControlSettingsPane.allCases {
            for access in [ControlAccess.notAllowed, .chosenApps, .allApps] {
                let view = ControlAccessPage(permissions: PermissionMonitor(check: { access }), pane: pane)
                    .padding(.horizontal, 40)
                    .padding(.top, 36)
                    .frame(width: 600, height: 500, alignment: .topLeading)
                    .background(Color(white: 0.93))
                    .environment(\.colorScheme, .light)
                let hosting = NSHostingView(rootView: view)
                hosting.frame = NSRect(x: 0, y: 0, width: 600, height: 500)
                hosting.appearance = NSAppearance(named: .aqua)
                hosting.layoutSubtreeIfNeeded()
                let rep = try #require(hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds))
                hosting.cacheDisplay(in: hosting.bounds, to: rep)
                let png = try #require(rep.representation(using: .png, properties: [:]))
                try png.write(to: URL(filePath: directory).appending(path: "access-\(pane)-\(access).png"))
            }
        }
    }
}
