import SwiftUI

/// One kept dictation in the History tab: when, in which mode and by which model, what was said if
/// cleanup changed it, the inserted text, and buttons to copy that text and to see what
/// cleanup changed.
struct HistoryEntryRow: View {
    let entry: HistoryEntry

    /// The difference between what was said and what was inserted, once worked out.
    @State private var segments: [WordDiff.Segment]?
    @State private var showsChanges = false

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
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
                }
                .font(.footnote)
                .foregroundStyle(.secondary)

                if let transcript = entry.transcript {
                    if showsChanges, let segments {
                        labelled("Changes", Text(ChangesText.attributed(segments)))
                    } else {
                        labelled("Spoken", Text(transcript))
                            .foregroundStyle(.secondary)
                        labelled("Cleaned Up", Text(entry.text))
                    }
                } else {
                    Text(entry.text)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            VStack(spacing: 8) {
                Button {
                    ClipboardFallback.leave(entry.text, on: .general)
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .help("Copy")
                if canShowChanges {
                    Button {
                        showsChanges.toggle()
                    } label: {
                        Image(systemName: showsChanges ? "plusminus.circle.fill" : "plusminus.circle")
                    }
                    .help("Changes")
                    .accessibilityLabel(Text("Changes"))
                }
            }
            .buttonStyle(.borderless)
        }
        .task(id: entry.id) {
            // Once per row, not with every redraw of the list.
            guard let transcript = entry.transcript else { return }
            segments = WordDiff.segments(from: transcript, to: entry.text)
        }
    }

    /// A translation or a text written from an instruction has no difference worth
    /// showing: the two texts stay next to each other.
    private var canShowChanges: Bool {
        segments.map { !WordDiff.isRewrite($0) } ?? false
    }

    private func labelled(_ label: LocalizedStringKey, _ text: Text) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            text
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
