import SwiftUI

/// What changed between two texts, after a quick action or a cleaned-up dictation: the
/// text before on the left with what was taken out marked, the text after on the right
/// with what was put in marked. Where the two share too little for a difference, as with
/// a translation, they stand next to each other as they are.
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
    var beforeTitle: LocalizedStringKey = "Before"
    var afterTitle: LocalizedStringKey = "After"
    var onClose: () -> Void = {}

    var body: some View {
        let segments = isTranslation ? [] : WordDiff.segments(from: before, to: after)
        let marked = !isTranslation && !WordDiff.isRewrite(segments)
        VStack(alignment: .leading, spacing: 0) {
            QuickActionCardHeader(name: name, detail: marked ? Self.count(segments) : detail) {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, -5)
                }
                .buttonStyle(OverlayPillButtonStyle(height: 20))
                .accessibilityLabel(Text("Close"))
            }
            ScrollView {
                HStack(alignment: .top, spacing: 16) {
                    column(
                        beforeTitle, marked ? ChangesText.before(segments) : AttributedString(before),
                        secondary: true)
                    column(
                        afterTitle, marked ? ChangesText.after(segments) : AttributedString(after),
                        secondary: false)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 14)
            }
            .frame(maxHeight: 260)
        }
        .frame(width: QuickActionPreviewCard.width)
        .overlaySurface(RoundedRectangle(cornerRadius: 18, style: .continuous), isCard: true)
    }

    static func count(_ segments: [WordDiff.Segment]) -> String {
        let count = WordDiff.changeCount(segments)
        return count == 1 ? String(localized: "1 change") : String(localized: "\(count) changes")
    }

    private func column(_ title: LocalizedStringKey, _ text: AttributedString, secondary: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
            // The colour of a marked word comes with the text and wins over this one.
            Text(text)
                .font(.system(size: 13))
                .lineSpacing(2)
                .foregroundStyle(secondary ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
