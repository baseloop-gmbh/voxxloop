import SwiftUI

/// What a kept recording gave when it was transcribed again, below the entry it belongs
/// to, until the user takes it or drops it.
struct HistoryResultCard: View {
    let result: ReprocessedDictation
    /// Whether the entry already has this text.
    let isSame: Bool
    let canReplace: Bool
    let replace: () -> Void
    let dismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Text("New Text")
                Text(verbatim: "·")
                Text(verbatim: result.modeName)
                if let model = result.cleanupModel {
                    Text(verbatim: "·")
                    Text(verbatim: model)
                }
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(GlassColor.blueText)
            Text(verbatim: result.text)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let notice = result.notice {
                Text(verbatim: notice)
                    .glassSubtitle()
            }
            HStack(spacing: 8) {
                if isSame {
                    Text("Same text as before.")
                        .foregroundStyle(GlassColor.secondaryText)
                }
                Spacer()
                Button("Close", action: dismiss)
                Button("Copy") { ClipboardFallback.leave(result.text, on: .general) }
                if canReplace, !isSame {
                    Button("Replace", action: replace)
                        .buttonStyle(GlassButtonStyle(kind: .accent))
                }
            }
        }
        .padding(12)
        .background(GlassColor.blue.opacity(0.1), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
