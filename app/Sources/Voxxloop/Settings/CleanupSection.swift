import SwiftUI

/// Settings for cleanup with Claude: on or off, the API key (Keychain only) and the model.
struct CleanupSection: View {
    let cleanup: CleanupSettings
    let apiKeys: any APIKeyStore
    let polisher: ClaudePolisher

    @State private var storedKey: String?
    @State private var draft = ""
    @State private var keyError: String?
    @State private var checkResult: CheckResult?

    private enum CheckResult: Equatable {
        case running
        case passed
        case failed(String)
    }

    var body: some View {
        @Bindable var cleanup = cleanup

        Section {
            Toggle("Clean up with Claude", isOn: $cleanup.isEnabled)
            Toggle("Show changes after dictating", isOn: $cleanup.showsChanges)
                .disabled(!cleanup.isEnabled)

            if let storedKey {
                LabeledContent("API Key") {
                    HStack {
                        Text(APIKeyMask.mask(storedKey))
                            .foregroundStyle(.secondary)
                            .monospaced()
                        Button("Remove") { removeKey() }
                    }
                }
            } else {
                LabeledContent("API Key") {
                    HStack {
                        SecureField("API Key", text: $draft, prompt: Text(verbatim: "sk-ant-…"))
                            .labelsHidden()
                            .frame(minWidth: 220)
                            .onSubmit(saveKey)
                        Button("Save", action: saveKey)
                            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }

            LabeledContent("Model") {
                TextField("Model", text: $cleanup.model, prompt: Text(verbatim: CleanupSettings.defaultModel))
                    .labelsHidden()
                    .multilineTextAlignment(.trailing)
            }
            LabeledContent("Model for writing") {
                TextField(
                    "Model for writing", text: $cleanup.writingModel,
                    prompt: Text(verbatim: CleanupSettings.defaultModel)
                )
                .labelsHidden()
                .multilineTextAlignment(.trailing)
            }

            if storedKey != nil {
                LabeledContent {
                    Button("Test") { runCheck() }
                        .disabled(checkResult == .running)
                } label: {
                    checkLabel
                }
            }
            if let keyError {
                Text(keyError).foregroundStyle(.red)
            }
        } header: {
            Text("Cleanup")
        } footer: {
            Text(
                "Removes filler words and fixes punctuation. Writing (replies, rewrites, texts from an instruction) can use a larger model; a mode can name its own. The transcript is sent to the Anthropic API and billed to your API key. The key is stored in your Keychain."
            )
            .settingsFooter()
        }
        .onAppear { storedKey = apiKeys.read() }
    }

    @ViewBuilder
    private var checkLabel: some View {
        switch checkResult {
        case nil:
            Text("Check the key and model")
        case .running:
            Text("Checking…")
        case .passed:
            Label("Cleanup works", systemImage: "checkmark.circle.fill")
                .symbolRenderingMode(.multicolor)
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
