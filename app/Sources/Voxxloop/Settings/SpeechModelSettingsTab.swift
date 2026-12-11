import SwiftUI

struct SpeechModelSettingsTab: View {
    let models: SpeechModelSettings
    let controller: DictationController

    var body: some View {
        Form {
            Section {
                ForEach(SpeechModel.all) { model in
                    SpeechModelRow(
                        model: model,
                        isSelected: model.id == models.selectedID,
                        isInstalled: models.installed.contains(model.id),
                        status: controller.transcriberStatus,
                        use: { use(model) },
                        delete: { models.delete(model) }
                    )
                }
            } header: {
                Text("Model")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if case .failed(let message) = controller.transcriberStatus {
                        Text(message).foregroundStyle(.red)
                    }
                    Text(
                        "Models are downloaded once and run on this Mac. While a model loads, dictation waits."
                    )
                }
                .settingsFooter()
            }

            Section("Storage") {
                LabeledContent("Location") {
                    HStack {
                        Text(verbatim: models.storageDirectory.path(percentEncoded: false).abbreviatingHome)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .foregroundStyle(.secondary)
                        Button("Show in Finder", action: models.showInFinder)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 560)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { models.refresh() }
    }

    private func use(_ model: SpeechModel) {
        models.selectedID = model.id
        Task {
            await controller.loadSpeechModel()
            models.refresh()
        }
    }
}

extension String {
    /// `/Users/name/Library` as `~/Library`.
    fileprivate var abbreviatingHome: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path(percentEncoded: false)
        return hasPrefix(home) ? "~/" + dropFirst(home.count) : self
    }
}
