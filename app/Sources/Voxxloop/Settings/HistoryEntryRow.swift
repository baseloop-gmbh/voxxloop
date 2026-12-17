import SwiftUI

/// One kept dictation in the History tab: when, in which mode and by which model, into
/// which app and window, what was said if
/// cleanup changed it, the inserted text, and buttons to copy that text and to see what
/// cleanup changed. With audio also how long it is, a button to play it and a menu to
/// transcribe it again.
struct HistoryEntryRow: View {
    let entry: HistoryEntry
    let history: DictationHistory
    let modes: ModeStore
    let reprocessor: HistoryReprocessor
    let player: RecordingPlayer

    /// The difference between what was said and what was inserted, once worked out.
    @State private var segments: [WordDiff.Segment]?
    @State private var showsChanges = false
    @State private var isConfirmingDelete = false

    private var file: RecordingFile? { history.recordings.files[entry.id] }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    summary
                    if let target = entry.target?.summary {
                        Text(verbatim: target)
                            .font(.system(size: 12))
                            .foregroundStyle(GlassColor.secondaryText)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .help(Text(verbatim: target))
                    }
                }
                Spacer(minLength: 8)
                buttons
            }
            texts
            if reprocessor.running == entry.id {
                GlassProgressBar(value: nil)
                    .padding(.vertical, 4)
            }
            if let message = reprocessor.failures[entry.id] {
                Text(verbatim: message)
                    .font(.callout)
                    .foregroundStyle(GlassColor.destructive)
            }
            if let result = reprocessor.results[entry.id] {
                HistoryResultCard(
                    result: result, isSame: result.text == entry.text,
                    canReplace: history.isEnabled || !entry.text.isEmpty,
                    replace: { reprocessor.accept(entry.id) }, dismiss: { reprocessor.dismiss(entry.id) })
            }
        }
        .padding(.vertical, 5)
        .glassRow()
        .task(id: entry) {
            // Once per text, not with every redraw of the list.
            segments = entry.transcript.map { WordDiff.segments(from: $0, to: entry.text) }
        }
        .confirmationDialog("Delete this dictation?", isPresented: $isConfirmingDelete) {
            Button("Delete Dictation", role: .destructive) {
                stopPlaying()
                reprocessor.dismiss(entry.id)
                history.delete(entry.id)
            }
        } message: {
            Text("Its text and its audio are deleted from this Mac.")
        }
    }

    private var summary: some View {
        HStack(spacing: 4) {
            Text(entry.date.formatted(date: .abbreviated, time: .shortened))
            if let mode = entry.modeName {
                Text(verbatim: "·")
                Text(verbatim: mode)
            }
            if let model = entry.cleanupModel {
                Text(verbatim: "·")
                Text(verbatim: model)
                    .help("Cleaned up by this model")
            }
            if let recording = entry.recording, file != nil {
                Text(verbatim: "·")
                Text(verbatim: Self.length(recording.duration))
                    .monospacedDigit()
                    .help(Text(verbatim: Self.origin(of: recording)))
            }
        }
        .font(.system(size: 12))
        .foregroundStyle(GlassColor.secondaryText)
        .lineLimit(1)
    }

    private var buttons: some View {
        HStack(spacing: 8) {
            if let file {
                let isPlaying = player.playing == entry.id
                Button(isPlaying ? "Stop" : "Play", systemImage: isPlaying ? "stop.fill" : "play.fill") {
                    player.toggle(entry.id, file: file)
                }
                .buttonStyle(GlassIconButtonStyle(isActive: isPlaying))
                .help(isPlaying ? "Stop" : "Play")
            }
            if canShowChanges {
                Button("Changes", systemImage: "plusminus") {
                    showsChanges.toggle()
                }
                .buttonStyle(GlassIconButtonStyle(isActive: showsChanges))
                .help("Changes")
            }
            if !entry.text.isEmpty {
                Button("Copy", systemImage: "doc.on.doc") {
                    ClipboardFallback.leave(entry.text, on: .general)
                }
                .buttonStyle(GlassIconButtonStyle())
                .help("Copy")
            }
            menu
        }
    }

    private var menu: some View {
        Menu {
            if file != nil {
                Group {
                    Button("Transcribe Again") { reprocess(in: entryMode) }
                    Menu("Process with Mode") {
                        ForEach(modes.modes) { mode in
                            Button(mode.name) { reprocess(in: mode) }
                        }
                    }
                }
                .disabled(reprocessor.running != nil)
                Divider()
                Button("Delete Audio", role: .destructive) {
                    stopPlaying()
                    history.deleteAudio(of: [entry.id])
                }
            }
            Button("Delete Dictation…", role: .destructive) { isConfirmingDelete = true }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 12, weight: .semibold))
                .frame(width: GlassIconMenu.diameter, height: GlassIconMenu.diameter)
                .contentShape(Circle())
        }
        .glassIconMenu()
        .accessibilityLabel(Text("More"))
        .help("More")
    }

    @ViewBuilder private var texts: some View {
        if let failure = entry.failure {
            Label(failure.description, systemImage: "exclamationmark.triangle.fill")
                .font(.callout)
                .foregroundStyle(GlassColor.warning)
        } else if entry.text.isEmpty {
            Text("Only the audio was kept.")
                .foregroundStyle(GlassColor.secondaryText)
        }
        if let transcript = entry.transcript {
            if showsChanges, let segments {
                labelled("Changes", Text(ChangesText.attributed(segments)))
            } else {
                labelled("Spoken", Text(transcript))
                    .foregroundStyle(GlassColor.secondaryText)
                labelled("Cleaned Up", Text(entry.text))
            }
        } else if !entry.text.isEmpty {
            Text(entry.text)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// The mode the dictation ran in, as it is now; the default mode if it is gone.
    private var entryMode: Mode {
        entry.modeID.flatMap(modes.mode(id:)) ?? modes.defaultMode
    }

    private func reprocess(in mode: Mode) {
        Task { await reprocessor.run(entry, in: mode) }
    }

    private func stopPlaying() {
        if player.playing == entry.id { player.stop() }
    }

    /// A translation or a text written from an instruction has no difference worth
    /// showing: the two texts stay next to each other.
    private var canShowChanges: Bool {
        entry.transcript != nil && segments.map { !WordDiff.isRewrite($0) } ?? false
    }

    private func labelled(_ label: LocalizedStringKey, _ text: Text) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(GlassColor.secondaryText)
                .frame(width: Self.labelWidth, alignment: .leading)
            text
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// "0:12"
    static func length(_ seconds: Double) -> String {
        Duration.seconds(seconds.rounded()).formatted(.time(pattern: .minuteSecond))
    }

    /// The speech model and the microphone, as far as they are known.
    private static func origin(of recording: RecordingDetails) -> String {
        let model = recording.speechModel.map { SpeechModel.model(id: $0)?.name ?? $0 }
        return [model, recording.microphone].compactMap(\.self).joined(separator: " · ")
    }

    /// Wide enough for "Cleaned Up" and "Gesprochen".
    private static let labelWidth: CGFloat = 78
}
