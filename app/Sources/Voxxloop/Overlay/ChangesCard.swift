import SwiftUI

/// What changed between two texts, after a quick action or a cleaned-up dictation.
/// After a quick action in the same language it is one text, with what was taken out
/// struck through and what was put in marked. A cleaned-up dictation shows what was said
/// and what was written in two columns, each with its marks. Where the two share too
/// little for a difference, as with a translation, they stand next to each other as
/// they are.
struct ChangesCard: View {
    /// What made the change: the name of the action, or the cleanup.
    let name: String
    /// Shown next to the name where the texts stand without marks, in place of the
    /// number of changes: the direction of a translation, or the mode that rewrote.
    var detail: String?
    let before: String
    let after: String
    /// Whether the two texts are in different languages, so that a difference in words
    /// says nothing.
    var isTranslation = false
    /// Whether the two texts stand next to each other even where they can be told apart
    /// word by word: what was said is a text of its own, not an earlier state.
    var inColumns = false
    var beforeTitle: LocalizedStringKey = "Before"
    var afterTitle: LocalizedStringKey = "After"
    var onClose: () -> Void = {}

    var body: some View {
        let segments = isTranslation ? [] : WordDiff.segments(from: before, to: after)
        let marked = !isTranslation && !WordDiff.isRewrite(segments)
        VStack(alignment: .leading, spacing: 0) {
            QuickActionCardHeader(name: name, detail: marked ? Self.count(segments) : detail) {
                Button("Close", systemImage: "xmark", action: onClose)
                    .buttonStyle(GlassIconButtonStyle(diameter: 24))
            }
            ScrollView {
                Group {
                    if marked, !inColumns {
                        text(ChangesText.attributed(segments), dimmed: false)
                    } else {
                        HStack(alignment: .top, spacing: 16) {
                            column(
                                beforeTitle, marked ? ChangesText.before(segments) : AttributedString(before),
                                dimmed: true
                            )
                            Rectangle().fill(GlassColor.divider).frame(width: 1)
                            column(
                                afterTitle, marked ? ChangesText.after(segments) : AttributedString(after),
                                dimmed: false
                            )
                        }
                        // As tall as the longer text, so the hairline divides all of it.
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 2)
                .padding(.bottom, 16)
            }
            .frame(maxHeight: 260)
        }
        .frame(width: QuickActionPreviewCard.width)
        .overlaySurface(
            RoundedRectangle(cornerRadius: QuickActionPreviewCard.cornerRadius, style: .continuous), kind: .card)
    }

    static func count(_ segments: [WordDiff.Segment]) -> String {
        let count = WordDiff.changeCount(segments)
        return count == 1 ? String(localized: "1 change") : String(localized: "\(count) changes")
    }

    private func column(_ title: LocalizedStringKey, _ text: AttributedString, dimmed: Bool) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(GlassColor.secondaryText)
            self.text(text, dimmed: dimmed)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func text(_ text: AttributedString, dimmed: Bool) -> some View {
        // The colour of a marked word comes with the text and wins over this one.
        Text(text)
            .font(.system(size: 13.5))
            .lineSpacing(3)
            .foregroundStyle(dimmed ? GlassColor.secondaryText : GlassColor.text)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
