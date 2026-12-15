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
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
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
                .font(.system(size: 12))
                .foregroundStyle(GlassColor.secondaryText)

                if let transcript = entry.transcript {
                    if showsChanges, let segments {
                        labelled("Changes", Text(ChangesText.attributed(segments)))
                    } else {
                        labelled("Spoken", Text(transcript))
                            .foregroundStyle(GlassColor.secondaryText)
                        labelled("Cleaned Up", Text(entry.text))
                    }
                } else {
                    Text(entry.text)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            VStack(spacing: 8) {
                Button("Copy", systemImage: "doc.on.doc") {
                    ClipboardFallback.leave(entry.text, on: .general)
                }
                .buttonStyle(GlassIconButtonStyle())
                .help("Copy")
                if canShowChanges {
                    Button("Changes", systemImage: "plusminus") {
                        showsChanges.toggle()
                    }
                    .buttonStyle(GlassIconButtonStyle(isActive: showsChanges))
                    .help("Changes")
                }
            }
        }
        .padding(.vertical, 5)
        .glassRow()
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

    /// Wide enough for "Cleaned Up" and "Gesprochen".
    private static let labelWidth: CGFloat = 78
}
