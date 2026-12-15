import AppKit
import SwiftUI
import Testing

@testable import Voxxloop

/// Renders each settings tab off-screen to PNG files for a visual check, in light and
/// dark mode. Runs only with `make snapshots`, which sets SNAPSHOT_DIR.
@MainActor
struct SettingsSnapshotTests {
    private nonisolated static let directory = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"]

    /// The model row as a new user sees it: known, not downloaded.
    private static var cleanupModels: CleanupModelStore {
        let manifest = CleanupModelManifest(
            upstream: .init(repository: "Qwen/Qwen3.5-4B", revision: "0", license: "Apache-2.0"),
            files: [.init(name: "model.safetensors", bytes: 2_900_000_000, sha256: "0")])
        let model = CleanupModel(
            name: "Qwen3.5 4B", repository: "baseloop/voxxloop-qwen3.5-4b-mlx-4bit", revision: "0", manifest: manifest)
        return CleanupModelStore(model: model, directory: URL.temporaryDirectory.appending(path: "no-cleanup-model"))
    }

    private enum Tab: String, CaseIterable {
        case window, windowModes, windowQuickActions, general, modes, emailMode, agentMode, quickActions, vocabulary,
            cleanup, cleanupSections, onboardingLocal, speechModel, history
    }

    @Test(.enabled(if: directory != nil), arguments: [NSAppearance.Name.aqua, .darkAqua])
    func rendersSettings(_ appearance: NSAppearance.Name) async throws {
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
        let defaults = UserDefaults(suiteName: "SettingsSnapshotTests") ?? .standard

        for tab in Tab.allCases {
            let view: AnyView
            switch tab {
            case .window, .windowModes, .windowQuickActions:
                let history = DictationHistory(defaults: defaults, log: nil)
                let shown: SettingsTab =
                    switch tab {
                    case .windowModes: .modes
                    case .windowQuickActions: .quickActions
                    default: .general
                    }
                view = AnyView(
                    SettingsView(
                        hotkey: HotkeyMonitor(), controller: controller, general: GeneralSettings(defaults: defaults),
                        loginItem: LoginItem(), microphone: MicrophoneSettings(defaults: defaults),
                        speechModels: SpeechModelSettings(defaults: defaults, storageDirectory: URL.temporaryDirectory),
                        sounds: DictationSounds(defaults: defaults), updater: AppUpdater(),
                        modes: ModeStore(file: nil), quickActions: QuickActionStore(file: nil),
                        vocabulary: VocabularyStore(file: nil),
                        cleanup: CleanupSettings(defaults: defaults), apiKeys: FakeAPIKeyStore(),
                        polisher: ClaudePolisher(keyStore: FakeAPIKeyStore(), settings: CleanupSettings()),
                        cleanupModels: CleanupModelStore(model: nil, directory: URL.temporaryDirectory),
                        context: ContextSettings(defaults: defaults), history: history, tab: shown))
            case .general:
                view = AnyView(
                    GeneralSettingsTab(
                        hotkey: HotkeyMonitor(), general: GeneralSettings(defaults: defaults),
                        loginItem: LoginItem(), microphone: MicrophoneSettings(defaults: defaults),
                        sounds: DictationSounds(defaults: defaults), updater: AppUpdater()))
            case .modes:
                view = AnyView(
                    ModesSettingsTab(store: ModeStore(file: nil), cleanup: CleanupSettings(defaults: defaults)))
            case .quickActions:
                // The actions that ship with the app, as a new user sees them.
                view = AnyView(QuickActionsSettingsTab(store: QuickActionStore(file: nil)))
            case .emailMode:
                view = AnyView(
                    ModeDetailView(mode: .constant(.email), cleanup: CleanupSettings(defaults: defaults)).frame(
                        width: 480, height: 1300))
            case .agentMode:
                view = AnyView(
                    ModeDetailView(mode: .constant(.agentPrompt), cleanup: CleanupSettings(defaults: defaults)).frame(
                        width: 480, height: 700))
            case .vocabulary:
                let store = VocabularyStore(file: nil)
                store.vocabulary.replacements = [Replacement(spoken: "voks loop", written: "voxxloop")]
                view = AnyView(VocabularySettingsTab(store: store))
            case .cleanup:
                view = AnyView(
                    CleanupSettingsTab(
                        cleanup: CleanupSettings(defaults: defaults), apiKeys: FakeAPIKeyStore(),
                        polisher: ClaudePolisher(keyStore: FakeAPIKeyStore(), settings: CleanupSettings()),
                        models: Self.cleanupModels, context: ContextSettings(defaults: defaults)))
            case .cleanupSections:
                // The whole page, which scrolls in the window.
                view = AnyView(
                    GlassForm {
                        CleanupBackendSection(cleanup: CleanupSettings(defaults: defaults))
                        LocalCleanupSection(models: Self.cleanupModels)
                        ClaudeSection(
                            cleanup: CleanupSettings(defaults: defaults), apiKeys: FakeAPIKeyStore(),
                            polisher: ClaudePolisher(keyStore: FakeAPIKeyStore(), settings: CleanupSettings()))
                        ContextSection(context: ContextSettings(defaults: defaults))
                    }
                    .frame(width: SettingsPage.width, height: 1_000))
            case .onboardingLocal:
                // Settings of its own: the choice must not show on the other pages.
                let cleanup = CleanupSettings(
                    defaults: UserDefaults(suiteName: "SettingsSnapshotTests.onboarding") ?? defaults)
                cleanup.backend = .localMLX
                view = AnyView(
                    OnboardingView(
                        controller: controller, permissions: PermissionMonitor(), hotkey: HotkeyMonitor(),
                        cleanup: cleanup, apiKeys: FakeAPIKeyStore(),
                        polisher: ClaudePolisher(keyStore: FakeAPIKeyStore(), settings: cleanup),
                        cleanupModels: Self.cleanupModels, loginItem: LoginItem(), onFinish: {}, step: .cleanup))
            case .speechModel:
                let models = SpeechModelSettings(defaults: defaults, storageDirectory: URL.temporaryDirectory)
                view = AnyView(SpeechModelSettingsTab(models: models, controller: controller))
            case .history:
                let history = DictationHistory(defaults: defaults, log: nil)
                history.isEnabled = true
                history.record(
                    InsertedDictation(
                        text: "Bitte schick mir die Unterlagen bis Freitag, dann schaue ich sie mir am Wochenende an.",
                        transcript:
                            "äh bitte schick mir die unterlagen bis freitag dann schau ich sie mir am wochenende an",
                        modeID: "email", modeName: "Email", cleanupModel: "Qwen3.5 4B"))
                history.record(
                    InsertedDictation(
                        text: "The build fails because the signing identity is missing on the CI runner.",
                        modeID: "terminal", modeName: "Terminal"))
                view = AnyView(HistorySettingsTab(history: history))
            }
            // A page alone stands on the window's glass, as it does in the window. The guide
            // has a window of its own.
            let shown: AnyView =
                switch tab {
                case .window, .windowModes, .windowQuickActions, .onboardingLocal: view
                default:
                    AnyView(
                        view.foregroundStyle(GlassColor.text).tint(GlassColor.blue).background(GlassWindowBackground()))
                }
            try await render(shown, appearance: appearance, to: directory, name: "settings-\(tab.rawValue)")
        }
    }

    private func render(_ view: AnyView, appearance: NSAppearance.Name, to directory: String, name: String) async throws
    {
        let hosting = NSHostingView(rootView: view)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 500, height: 300), styleMask: [.titled], backing: .buffered,
            defer: false)
        window.appearance = NSAppearance(named: appearance)
        window.contentView = hosting
        window.setContentSize(hosting.fittingSize)
        hosting.layoutSubtreeIfNeeded()
        try await Task.sleep(for: .milliseconds(600))

        let rep = try #require(hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds))
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        let png = try #require(rep.representation(using: .png, properties: [:]))
        let suffix = appearance == .darkAqua ? "dark" : "light"
        try png.write(to: URL(filePath: directory).appending(path: "\(name)-\(suffix).png"))
    }
}
