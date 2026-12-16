import SwiftUI

/// The audio of the dictations: whether it is kept, after what age it is deleted, the
/// space it takes and deleting it by rule.
struct HistoryAudioSection: View {
    let history: DictationHistory
    let player: RecordingPlayer

    @State private var isDeleting = false
    /// An age for automatic deletion that would delete recordings right away.
    @State private var pendingDays: Int?

    private var recordings: RecordingLibrary { history.recordings }

    var body: some View {
        @Bindable var recordings = history.recordings

        GlassSection {
            Toggle("Keep audio", isOn: $recordings.isEnabled)
            if recordings.isEnabled || !recordings.files.isEmpty {
                GlassPicker("Delete automatically", selection: deletionAge) {
                    Text("Never").tag(Int?.none)
                    ForEach(RecordingRule.ages, id: \.self) { days in
                        Text("After \(days) Days").tag(Int?.some(days))
                    }
                }
                LabeledContent("Recordings") {
                    HStack(spacing: 10) {
                        Text(verbatim: Self.summary(count: recordings.files.count, bytes: recordings.totalBytes))
                            .foregroundStyle(GlassColor.secondaryText)
                            .monospacedDigit()
                        Button("Delete Audio…") { isDeleting = true }
                            .disabled(recordings.files.isEmpty)
                            .popover(isPresented: $isDeleting, arrowEdge: .bottom) {
                                DeleteAudioForm(history: history) { rule in
                                    player.stop()
                                    history.deleteAudio(matching: rule)
                                    isDeleting = false
                                }
                            }
                    }
                }
            }
            if recordings.isEnabled, recordings.isDiskNearlyFull {
                Label(
                    "Less than 5 GB of disk space is free. No new audio is kept until there is room again.",
                    systemImage: "exclamationmark.triangle.fill"
                )
                .font(.callout)
                .foregroundStyle(GlassColor.warning)
                .fixedSize(horizontal: false, vertical: true)
                .glassRow()
            }
        } header: {
            Text("Audio")
        } footer: {
            Text(
                "Keeps the recording of every dictation on this Mac, about 0.8 MB per minute, to play it or transcribe it again. It stays until you delete it and is left out of Time Machine. Deleting audio keeps the texts."
            )
            .settingsFooter()
        }
        .task { await recordings.checkDiskSpace() }
        .confirmationDialog(
            "Delete older audio now?", isPresented: isConfirmingAge, presenting: pendingDays
        ) { days in
            Button("Delete Audio", role: .destructive) {
                player.stop()
                recordings.deletesAfterDays = days
                history.deleteExpiredAudio()
            }
        } message: { days in
            let expired = history.entriesWithAudio(matching: RecordingRule(days: days))
            Text(
                "Already older than \(days) days: \(Self.summary(count: expired.count, bytes: recordings.bytes(of: expired.map(\.id)))). The texts stay."
            )
        }
    }

    /// Choosing an age asks first if it deletes something right away.
    private var deletionAge: Binding<Int?> {
        Binding(
            get: { recordings.deletesAfterDays },
            set: { days in
                if let days, !history.entriesWithAudio(matching: RecordingRule(days: days)).isEmpty {
                    pendingDays = days
                } else {
                    recordings.deletesAfterDays = days
                }
            })
    }

    private var isConfirmingAge: Binding<Bool> {
        Binding(get: { pendingDays != nil }, set: { if !$0 { pendingDays = nil } })
    }

    /// "38 · 12 MB"
    static func summary(count: Int, bytes: Int64) -> String {
        "\(count.formatted()) · \(bytes.formatted(.byteCount(style: .file)))"
    }
}
