import AppKit
import KeyboardShortcuts
import Observation

/// Owns the long-lived objects and starts them once the app has launched.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let cleanup = CleanupSettings()
    let contextSettings = ContextSettings()
    let microphone = MicrophoneSettings()
    let speechModels = SpeechModelSettings()
    let sounds = DictationSounds()
    let updater = AppUpdater()
    let general = GeneralSettings()
    let modes = ModeStore()
    let quickActionStore = QuickActionStore()
    let vocabulary = VocabularyStore()
    let history: DictationHistory
    let reprocessor: HistoryReprocessor
    let player = RecordingPlayer()
    let agentAccess = AgentAccessSettings()
    let loginItem = LoginItem()
    let apiKeys = KeychainAPIKeyStore()
    let cleanupModels = CleanupModelStore()
    /// The Claude models to choose from.
    let claudeModels: ClaudeModelStore
    /// Cleanup with the API; the settings test the key and the model with it.
    let claudePolisher: ClaudePolisher
    /// What the dictation and the quick actions talk to: picks the backend per request.
    let polisher: PolisherRouter
    let modeResolver: FrontmostAppModeResolver
    let controller: DictationController
    let quickActions: QuickActionController
    let review: DictationReviewController
    private let selectionTarget = SystemSelectionTarget()
    /// Where the last dictation went, apart from the selection a quick action works on.
    private let dictationTarget = SystemSelectionTarget()
    private var reviewOverlay: DictationReviewPresenter?
    private var quickActionHotkeys: QuickActionHotkeys?
    private var quickActionOverlay: QuickActionPresenter?
    private var onboarding: OnboardingWindow?
    let permissions = PermissionMonitor()
    let hotkey = HotkeyMonitor()
    lazy var menuBarPulse = MenuBarPulse(levelMeter: controller.levelMeter)
    private let cancelKey = CancelKeyMonitor()
    private var overlay: OverlayPresenter?

    override init() {
        claudeModels = ClaudeModelStore(keyStore: apiKeys, settings: cleanup)
        claudePolisher = ClaudePolisher(keyStore: apiKeys, settings: cleanup, models: claudeModels)
        // Cleans up and runs quick actions with one loaded model.
        let localPolisher = MLXPolisher(store: cleanupModels)
        polisher = PolisherRouter(
            settings: cleanup,
            backends: [
                .claude: claudePolisher,
                .localMLX: localPolisher,
                .appleOnDevice: AppleOnDevicePolisher(),
            ],
            rewriters: [.claude: claudePolisher, .localMLX: localPolisher],
            corrector: claudePolisher)
        modeResolver = FrontmostAppModeResolver(store: modes)
        history = DictationHistory(recordings: RecordingLibrary(folder: .standard))
        controller = DictationController.live(
            polisher: polisher,
            modeResolver: modeResolver,
            recordings: history,
            settings: { [general, vocabulary, contextSettings, microphone, speechModels, history] in
                DictationSettings(
                    language: general.language, vocabulary: vocabulary.vocabulary, context: contextSettings.options,
                    microphone: microphone.preferredUID, speechModel: speechModels.selectedID,
                    readsTarget: history.wantsTarget)
            }
        )
        reprocessor = HistoryReprocessor(history: history) { [controller] audio, mode in
            try await controller.reprocess(audio, in: mode)
        }
        quickActions = QuickActionController(
            store: quickActionStore,
            rewriter: polisher,
            inserter: SystemTextInserter(),
            contextCapture: SystemContextCapture(),
            target: selectionTarget,
            modeResolver: modeResolver,
            spokenInput: controller,
            listKeys: SystemActionListKeys(),
            vocabulary: { [vocabulary] in vocabulary.vocabulary.cleanHints },
            hasAccess: { AccessibilityPermission.isGranted && AccessibilityPermission.deniedTarget == nil }
        )
        review = DictationReviewController(
            inserter: SystemTextInserter(), target: dictationTarget, corrector: polisher, spokenInput: controller,
            mode: { [modes] in modes.mode(id: $0) },
            vocabulary: { [vocabulary] in vocabulary.vocabulary.cleanHints },
            showsChangesAtOnce: { [cleanup] in cleanup.showsChanges })
        super.init()
        controller.onInserted = { [history, review, unowned controller] dictation in
            history.record(dictation)
            // A notice about the dictation is shown where the review's capsule would be.
            review.offer(dictation, quietly: controller.notice != nil)
        }
        review.onExchanged = { [controller, history] old, new in
            controller.replaceLast(old, with: new.text)
            history.replaceLast(old, with: new)
        }
        controller.onSpokenAction = { [quickActions] transcript, context in
            guard let action = quickActions.action(spoken: transcript) else { return false }
            Task { await quickActions.run(action, captured: context) }
            return true
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard !TestEnvironment.isActive else { return }

        hotkey.start(isRecording: { [controller] in controller.state == .recording }) {
            [controller, quickActions, review] action in
            // Not awaited, so later key presses still arrive while a dictation runs.
            Task {
                switch action {
                // With a quick action's result on show, the key records a correction to it.
                case .start where quickActions.takesDictationKey: await quickActions.refine()
                case .start: await controller.start()
                case .startWriting: await controller.start(writing: true)
                case .insertLast:
                    // What the app would undo afterwards is no longer the dictation.
                    review.dismiss()
                    await controller.insertLast()
                case .stop: await controller.stop()
                case .endHold: await controller.endHold()
                case .discard: await controller.discard()
                }
            }
        }
        permissions.onChange = { [hotkey] in hotkey.checkFnKey() }
        permissions.startMonitoring()
        modeResolver.startObservingFrontmostApp()
        microphone.startObservingDevices()
        updater.start()
        observeState()

        let overlay = OverlayPresenter(controller: controller, quickActions: quickActions, review: review)
        overlay.start()
        self.overlay = overlay
        let quickActionOverlay = QuickActionPresenter(controller: quickActions, target: selectionTarget)
        quickActionOverlay.start()
        self.quickActionOverlay = quickActionOverlay
        let own: [KeyboardShortcuts.Name] = [.quickActions, .dictation, .write, .insertLast]
        let reviewOverlay = DictationReviewPresenter(
            controller: review, target: dictationTarget,
            isTaken: { [quickActionStore] shortcut in
                own.contains { $0.shortcut == shortcut }
                    || quickActionStore.actions.contains { $0.shortcut?.shortcut == shortcut }
            })
        reviewOverlay.start()
        self.reviewOverlay = reviewOverlay
        // A quick action takes the place of the review of the last dictation.
        let quickActionHotkeys = QuickActionHotkeys(
            store: quickActionStore,
            onKey: { [quickActions, review] event in
                switch event {
                case .keyDown:
                    review.dismiss()
                    quickActions.keyDown()
                case .keyUp: quickActions.keyUp()
                }
            },
            onRun: { [quickActions, review] id in
                review.dismiss()
                Task { await quickActions.run(id: id) }
            })
        quickActionHotkeys.start()
        self.quickActionHotkeys = quickActionHotkeys

        if !general.hasCompletedOnboarding {
            showOnboarding()
        }

        Task { [controller, speechModels] in
            await controller.prepare()
            speechModels.refresh()
        }
        Task { [history] in await history.loadRecordings() }
        // Without them, German words in the middle of a sentence keep their capital.
        Task { await WordClassAssets.requestMissing() }
    }

    /// Escape cancels only while there is something to cancel, and the menu bar loop
    /// pulses only while a dictation runs.
    private func observeState() {
        withObservationTracking {
            sounds.follow(controller.state, microphoneLive: controller.isMicrophoneLive)
            switch controller.state {
            case .recording:
                // The microphone would record it.
                player.stop()
                // A dictation takes the overlay; a spoken correction keeps the preview.
                if !controller.isListeningForAction {
                    quickActions.dictationStarted()
                    review.dismiss()
                }
                cancelKey.activate { [controller] in await controller.cancel() }
                menuBarPulse.run(followsVoice: true)
            case .transcribing, .polishing, .writing:
                cancelKey.activate { [controller] in await controller.cancel() }
                menuBarPulse.run(followsVoice: false)
            case .inserting:
                cancelKey.deactivate()
            case .idle, .cancelled, .failed:
                cancelKey.deactivate()
                menuBarPulse.stop()
            }
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeState() }
        }
    }

    /// The first-launch guide; also opened from the menu.
    func showOnboarding(at step: OnboardingStep? = nil) {
        if onboarding == nil {
            onboarding = OnboardingWindow(
                makeView: { [unowned self] step, finish in
                    OnboardingView(
                        controller: controller, permissions: permissions, hotkey: hotkey, cleanup: cleanup,
                        apiKeys: apiKeys, polisher: claudePolisher, cleanupModels: cleanupModels,
                        claudeModels: claudeModels, history: history, loginItem: loginItem, onFinish: finish,
                        step: step)
                },
                onFinish: { [general] in general.hasCompletedOnboarding = true }
            )
        }
        onboarding?.show(at: step)
    }
}
