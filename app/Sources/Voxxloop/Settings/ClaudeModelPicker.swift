import SwiftUI

/// A choice of Claude model as a row of a glass section: the models the API lists, and
/// "Other…", which adds a row to type a model ID.
struct ClaudeModelPicker: View {
    private let title: LocalizedStringKey
    @Binding private var selection: String
    private let models: ClaudeModelStore
    private let emptyTitle: LocalizedStringKey?

    @State private var isTyping = false

    /// Not a model ID.
    private static let other = "other…"

    /// - Parameter emptyTitle: What no choice means. Without it, no choice is the default
    ///   model.
    init(
        _ title: LocalizedStringKey, selection: Binding<String>, models: ClaudeModelStore,
        emptyTitle: LocalizedStringKey? = nil
    ) {
        self.title = title
        _selection = selection
        self.models = models
        self.emptyTitle = emptyTitle
    }

    var body: some View {
        Group {
            GlassPicker(title, selection: choice) {
                if let emptyTitle {
                    Text(emptyTitle).tag("")
                    Divider()
                }
                ForEach(options) { model in
                    Text(verbatim: name(of: model)).tag(model.id)
                }
                Divider()
                Text("Other…").tag(Self.other)
            }
            .task { await models.loadIfNeeded() }
            if isTyping {
                GlassTextRow("Model ID", text: $selection, prompt: Text(verbatim: CleanupSettings.defaultModel))
            }
        }
    }

    private var chosen: String {
        let trimmed = selection.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty && emptyTitle == nil ? CleanupSettings.defaultModel : trimmed
    }

    private var choice: Binding<String> {
        Binding(
            get: { isTyping ? Self.other : chosen },
            set: { new in
                isTyping = new == Self.other
                if !isTyping { selection = new }
            }
        )
    }

    /// The listed models, and the default and the chosen one if the list lacks them: it may
    /// not be loaded, and an ID can be typed.
    private var options: [ClaudeModel] {
        var options = models.models
        for id in [CleanupSettings.defaultModel, chosen] where !id.isEmpty && !options.contains(where: { $0.id == id })
        {
            options.append(ClaudeModel(id: id, name: id))
        }
        return options
    }

    private func name(of model: ClaudeModel) -> String {
        if model.id == CleanupSettings.defaultModel { return String(localized: "\(model.name) (default)") }
        return model.isDeprecated ? String(localized: "\(model.name) (being retired)") : model.name
    }
}
