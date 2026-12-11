import AppKit
import SwiftUI

/// The first-launch guide: permissions, the dictation key, an optional API key and a
/// field to try a first dictation (SPEC section 2, step 1).
struct OnboardingView: View {
    let controller: DictationController
    let permissions: PermissionMonitor
    let hotkey: HotkeyMonitor
    let cleanup: CleanupSettings
    let apiKeys: any APIKeyStore
    let polisher: ClaudePolisher
    let loginItem: LoginItem
    let onFinish: () -> Void

    @State var step: OnboardingStep = .welcome
    @State private var isMicrophoneGranted = MicrophonePermission.isGranted
    @State private var wasMicrophoneAsked = MicrophonePermission.hasBeenAsked
    @State private var practiceText = ""

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                page
                    .padding(.horizontal, 40)
                    .padding(.top, 36)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            Divider()
            footer
        }
        .frame(width: 600, height: 560)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            isMicrophoneGranted = MicrophonePermission.isGranted
            wasMicrophoneAsked = MicrophonePermission.hasBeenAsked
        }
    }

    // MARK: Pages

    @ViewBuilder
    private var page: some View {
        switch step {
        case .welcome: welcome
        case .microphone: microphone
        case .accessibility: accessibility
        case .keys: keys
        case .claude: claude
        case .tryIt: tryIt
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .frame(width: 96, height: 96)
            Text("Welcome to voxxloop")
                .font(.largeTitle.weight(.semibold))
            Text(
                "Speak instead of typing, in any app. Tap a key, talk, tap again, and the text appears at the cursor."
            )
            .font(.title3)
            .foregroundStyle(.secondary)
            Text(
                "Speech is recognised on this Mac. If you add an Anthropic API key, Claude can tidy up the text before it is inserted."
            )
            .foregroundStyle(.secondary)
            Text("Setting up takes about a minute.")
                .foregroundStyle(.secondary)
        }
    }

    private var microphone: some View {
        StepPage(
            symbol: "mic",
            title: "Microphone",
            text: "voxxloop listens only while you dictate. Audio never leaves this Mac and is not stored.",
            isDone: isMicrophoneGranted,
            doneText: "Microphone access is on."
        ) {
            if wasMicrophoneAsked {
                Button("Open Privacy Settings…") {
                    if let url = MicrophonePermission.settingsURL { NSWorkspace.shared.open(url) }
                }
                Text("Turn on voxxloop under Microphone, then come back here.")
                    .foregroundStyle(.secondary)
            } else {
                Button("Allow Microphone Access") {
                    Task {
                        isMicrophoneGranted = await MicrophonePermission.request()
                        wasMicrophoneAsked = true
                    }
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private var accessibility: some View {
        StepPage(
            symbol: "accessibility",
            title: "Accessibility",
            text:
                "To put the text at the cursor, voxxloop sends the keystrokes for pasting and typing to the app you are working in. macOS calls this Accessibility access.",
            isDone: permissions.isAccessibilityGranted,
            doneText: "Accessibility access is on."
        ) {
            Button("Allow Accessibility Access…") {
                AccessibilityPermission.request()
                permissions.startMonitoring()
            }
            .buttonStyle(.borderedProminent)
            Text("In System Settings, turn on voxxloop. This page notices it by itself.")
                .foregroundStyle(.secondary)
        }
    }

    private var keys: some View {
        VStack(alignment: .leading, spacing: 12) {
            StepHeader(
                symbol: "keyboard", title: "Your dictation key",
                text: "Tap it to start, talk as long as you like, tap again to insert. Or hold it while you talk.")
            Form {
                DictationKeysSection(hotkey: hotkey)
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
            .scrollContentBackground(.hidden)
            .padding(.horizontal, -20)
            if hotkey.isFnKeyEnabled {
                Text(
                    "If macOS Dictation also starts with the 🌐 key, give it another shortcut in Keyboard settings, so the two do not collide."
                )
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var claude: some View {
        VStack(alignment: .leading, spacing: 12) {
            StepHeader(
                symbol: "text.badge.checkmark", title: "Cleanup with Claude (optional)",
                text:
                    "Claude removes filler words and fixes punctuation, in a style that fits the app. It needs your own Anthropic API key and is billed by Anthropic per use. Without a key, the text is inserted as recognised."
            )
            Form {
                CleanupSection(cleanup: cleanup, apiKeys: apiKeys, polisher: polisher)
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
            .scrollContentBackground(.hidden)
            .padding(.horizontal, -20)
            Link("Create an API key in the Anthropic Console", destination: Self.consoleURL)
        }
    }

    private var tryIt: some View {
        VStack(alignment: .leading, spacing: 12) {
            StepHeader(symbol: "waveform", title: "Try it", text: tryItText)
            if controller.transcriberStatus == .ready {
                TextEditor(text: $practiceText)
                    .font(.body)
                    .frame(height: 140)
                    .padding(6)
                    .background(.background, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.separator))
            } else {
                Label(controller.transcriberStatus.localizedDescription, systemImage: "arrow.down.circle")
                    .foregroundStyle(.secondary)
                if case .downloading(let progress) = controller.transcriberStatus {
                    ProgressView(value: progress)
                }
            }
            @Bindable var loginItem = loginItem
            Toggle("Open voxxloop at login", isOn: $loginItem.isEnabled)
                .padding(.top, 8)
        }
    }

    private var tryItText: LocalizedStringKey {
        guard controller.transcriberStatus == .ready else {
            return "The speech model is still being prepared. This happens once and can take a few minutes."
        }
        let key = hotkey.isFnKeyEnabled ? "fn" : (hotkey.shortcutDescription ?? "fn")
        return "Click into the field below, press \(key), say a sentence and press \(key) again."
    }

    // MARK: Footer

    private var footer: some View {
        HStack {
            HStack(spacing: 6) {
                ForEach(OnboardingStep.allCases, id: \.self) { item in
                    Circle()
                        .fill(item == step ? Color.accentColor : Color.secondary.opacity(0.3))
                        .frame(width: 7, height: 7)
                }
            }
            Spacer()
            if let previous = step.previous {
                Button("Back") { step = previous }
            }
            if let next = step.next {
                Button(step == .welcome ? "Get Started" : "Continue") { step = next }
                    .keyboardShortcut(.defaultAction)
            } else {
                Button("Done", action: onFinish)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(16)
    }

    private static let consoleURL: URL = {
        guard let url = URL(string: "https://console.anthropic.com/settings/keys") else {
            preconditionFailure("Invalid Console URL")
        }
        return url
    }()
}
