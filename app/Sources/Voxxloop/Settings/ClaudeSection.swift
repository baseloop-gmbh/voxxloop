import SwiftUI

/// Settings for Claude: the API key (Keychain only), the models and a test of both.
struct ClaudeSection: View {
    let cleanup: CleanupSettings
    let apiKeys: any APIKeyStore
    let polisher: ClaudePolisher

    @State private var storedKey: String?
    @State private var draft = ""
    @State private var keyError: String?
    @State private var checkResult: CheckResult?

    /// The width of the fields for the key and the models, which stand in one column.
    private static let fieldWidth: CGFloat = 250

    private enum CheckResult: Equatable {
        case running
        case passed
        case failed(String)
    }

    var body: some View {
        @Bindable var cleanup = cleanup

        GlassSection {
            if let storedKey {
                LabeledContent("API Key") {
                    HStack(spacing: 8) {
                        Text(APIKeyMask.mask(storedKey))
                            .foregroundStyle(GlassColor.secondaryText)
                            .monospaced()
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .glassField()
                            .frame(width: Self.fieldWidth - 78)
                        Button("Remove") { removeKey() }
                    }
                }
            } else {
                LabeledContent("API Key") {
                    HStack(spacing: 8) {
                        SecureField("API Key", text: $draft, prompt: Text(verbatim: "sk-ant-…"))
                            .labelsHidden()
                            .glassField()
                            .frame(width: Self.fieldWidth - 62)
                            .onSubmit(saveKey)
                        Button("Save", action: saveKey)
                            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }

            LabeledContent("Model") {
                TextField("Model", text: $cleanup.model, prompt: Text(verbatim: CleanupSettings.defaultModel))
                    .labelsHidden()
                    .monospaced()
                    .glassField()
                    .frame(width: Self.fieldWidth)
            }
            LabeledContent("Model for writing") {
                TextField(
                    "Model for writing", text: $cleanup.writingModel,
                    prompt: Text(verbatim: CleanupSettings.defaultModel)
                )
                .labelsHidden()
                .monospaced()
                .glassField()
                .frame(width: Self.fieldWidth)
            }

            if storedKey != nil {
                LabeledContent {
                    HStack(spacing: 8) {
                        if checkResult == .passed {
                            GlassStatusPill(title: "Cleanup works", symbol: "checkmark", kind: .positive)
                        }
                        Button("Test") { runCheck() }
                            .buttonStyle(GlassButtonStyle(kind: .primary))
                            // The test sends a sentence to the API.
                            .disabled(checkResult == .running || cleanup.isLocalOnly)
                    }
                } label: {
                    checkLabel
                }
            }
            if let keyError {
                Text(keyError)
                    .foregroundStyle(GlassColor.destructive)
                    .glassRow()
            }
        } header: {
            Text("Claude")
        } footer: {
            Text(
                "With Claude, the transcript is sent to the Anthropic API and billed to your API key. Writing can use a larger model; a mode can name its own. The key is stored in your Keychain."
            )
            .settingsFooter()
        }
        .onAppear { storedKey = apiKeys.read() }
    }

    @ViewBuilder
    private var checkLabel: some View {
        switch checkResult {
        case nil, .passed:
            Text("Check the key and model")
        case .running:
            Text("Checking…")
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .symbolRenderingMode(.multicolor)
        }
    }

    private func saveKey() {
        let key = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return }
        do {
            try apiKeys.save(key)
            storedKey = key
            draft = ""
            keyError = nil
            checkResult = nil
        } catch {
            keyError = error.localizedDescription
        }
    }

    private func removeKey() {
        do {
            try apiKeys.delete()
            storedKey = nil
            keyError = nil
            checkResult = nil
        } catch {
            keyError = error.localizedDescription
        }
    }

    private func runCheck() {
        checkResult = .running
        Task {
            let failure = await polisher.check()
            checkResult = failure.map(CheckResult.failed) ?? .passed
        }
    }
}
