import SwiftUI

/// What changed between two texts, after a quick action or a cleaned-up dictation.
struct ChangesCard: View {
    enum Layout: Equatable, Sendable {
        /// One text with the words taken out struck through and the words put in marked.
        case inline
        /// The text before on the left with what was taken out marked, the text after on
        /// the right with what was put in marked.
        case columns
        /// The two texts next to each other as they are, where they share too little for
        /// a difference, as with a translation.
        case plainColumns
    }

    /// What made the change: the name of the action, or the cleanup.
    let name: String
    /// Shown next to the name in place of the number of changes, such as the direction
    /// of a translation.
    var detail: String?
    let before: String
    let after: String
    var layout = Layout.inline
    var beforeTitle: LocalizedStringKey = "Before"
    var afterTitle: LocalizedStringKey = "After"
    var onClose: () -> Void = {}

    var body: some View {
        let segments = layout == .plainColumns ? [] : WordDiff.segments(from: before, to: after)
        VStack(alignment: .leading, spacing: 0) {
            QuickActionCardHeader(name: name, detail: detail ?? Self.count(segments)) {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .padding(.horizontal, -5)
                }
                .buttonStyle(OverlayPillButtonStyle(height: 20))
                .accessibilityLabel(Text("Close"))
            }
            ScrollView {
                Group {
                    switch layout {
                    case .inline:
                        Text(ChangesText.attributed(segments))
                            .font(.system(size: 13))
                            .lineSpacing(2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                    case .columns:
                        columns(ChangesText.before(segments), ChangesText.after(segments))
                    case .plainColumns:
                        columns(AttributedString(before), AttributedString(after))
                    }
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

    private func columns(_ before: AttributedString, _ after: AttributedString) -> some View {
        HStack(alignment: .top, spacing: 16) {
            column(beforeTitle, before, secondary: true)
            column(afterTitle, after, secondary: false)
        }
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
