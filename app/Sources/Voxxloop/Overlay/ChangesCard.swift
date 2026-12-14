import SwiftUI

/// What changed between two texts, after a quick action or a cleaned-up dictation: the
/// words taken out and put in, or the text before and after where the two share too
/// little for that, as with a translation.
struct ChangesCard: View {
    /// What made the change: the name of the action, or the cleanup.
    let name: String
    /// Shown next to the name in place of the number of changes, such as the direction
    /// of a translation.
    var detail: String?
    let before: String
    let after: String
    /// Show the two texts next to each other instead of their difference.
    var sideBySide = false
    var beforeTitle: LocalizedStringKey = "Before"
    var afterTitle: LocalizedStringKey = "After"
    var onClose: () -> Void = {}

    var body: some View {
        let segments = sideBySide ? [] : WordDiff.segments(from: before, to: after)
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
                    if sideBySide {
                        HStack(alignment: .top, spacing: 16) {
                            column(beforeTitle, before, secondary: true)
                            column(afterTitle, after, secondary: false)
                        }
                    } else {
                        Text(ChangesText.attributed(segments))
                            .font(.system(size: 13))
                            .lineSpacing(2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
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

    private func column(_ title: LocalizedStringKey, _ text: String, secondary: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
            Text(text)
                .font(.system(size: 13))
                .lineSpacing(2)
                .foregroundStyle(secondary ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
