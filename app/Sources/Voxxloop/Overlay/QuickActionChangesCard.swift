import SwiftUI

/// What a quick action changed: the words taken out and put in, or for a translation the
/// text before and after.
struct QuickActionChangesCard: View {
    let original: String
    let version: QuickActionVersion
    var onClose: () -> Void = {}

    /// Removed words, struck through. Differs from the blue of added words in lightness
    /// too, not only in hue.
    static let removedColor = Color(red: 0.85, green: 0.42, blue: 0.12)

    var body: some View {
        let segments = version.action.isTranslation ? [] : WordDiff.segments(from: original, to: version.text)
        VStack(alignment: .leading, spacing: 0) {
            QuickActionCardHeader(name: version.action.name, detail: detail(segments)) {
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
                    if version.action.isTranslation {
                        HStack(alignment: .top, spacing: 16) {
                            column("Before", original, secondary: true)
                            column("After", version.text, secondary: false)
                        }
                    } else {
                        Text(Self.attributed(segments))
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

    private func detail(_ segments: [WordDiff.Segment]) -> String {
        if let direction = version.direction { return direction.label }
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

    static func attributed(_ segments: [WordDiff.Segment]) -> AttributedString {
        var result = AttributedString()
        for segment in segments {
            var part = AttributedString(segment.text)
            switch segment.kind {
            case .same:
                break
            case .removed:
                part.foregroundColor = removedColor
                part.strikethroughStyle = .single
            case .added:
                part.foregroundColor = Color(nsColor: BrandColor.blue)
            }
            result += part
        }
        return result
    }
}
