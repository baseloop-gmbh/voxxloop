import SwiftUI

/// Picks which audio to delete, by age and mode, and says how much that is before it is
/// deleted.
struct DeleteAudioForm: View {
    let history: DictationHistory
    let delete: (RecordingRule) -> Void

    @State private var rule = RecordingRule()

    var body: some View {
        let matching = history.entriesWithAudio(matching: rule)

        VStack(alignment: .leading, spacing: 14) {
            Form {
                Picker("Age", selection: $rule.days) {
                    Text("Any Age").tag(Int?.none)
                    ForEach(RecordingRule.ages, id: \.self) { days in
                        Text("Older than \(days) Days").tag(Int?.some(days))
                    }
                }
                Picker("Mode", selection: $rule.modeID) {
                    Text("All Modes").tag(String?.none)
                    ForEach(modes, id: \.id) { mode in
                        Text(verbatim: mode.name).tag(String?.some(mode.id))
                    }
                }
                LabeledContent("Recordings") {
                    Text(
                        verbatim: HistoryAudioSection.summary(
                            count: matching.count, bytes: history.recordings.bytes(of: matching.map(\.id)))
                    )
                    .monospacedDigit()
                }
            }
            Text("The audio is deleted from this Mac. The texts stay.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Delete Audio", role: .destructive) { delete(rule) }
                .disabled(matching.isEmpty)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(16)
        .frame(width: 300)
    }

    /// The modes that have audio, each by its newest name.
    private var modes: [(id: String, name: String)] {
        var seen: Set<String> = []
        return history.entriesWithAudio(matching: RecordingRule()).compactMap { entry in
            guard let id = entry.modeID, let name = entry.modeName, seen.insert(id).inserted else { return nil }
            return (id, name)
        }
    }
}
