import SwiftUI

/// A word difference as text to show: what was taken out struck through, what was put in
/// in the brand blue.
enum ChangesText {
    /// Removed words, struck through. Differs from the blue of added words in lightness
    /// too, not only in hue.
    static let removedColor = Color(red: 0.85, green: 0.42, blue: 0.12)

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
