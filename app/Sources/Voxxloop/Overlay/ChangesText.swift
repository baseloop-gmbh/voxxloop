import AppKit
import SwiftUI

/// A word difference as text to show: what was taken out struck through, what was put in
/// in the brand blue.
enum ChangesText {
    /// Removed words, struck through. Differs from the blue of added words in lightness
    /// too, not only in hue.
    static let removedColor = GlassColor.dynamic(
        light: NSColor(srgbRed: 0.74, green: 0.33, blue: 0.04, alpha: 1),
        dark: NSColor(srgbRed: 1, green: 0.64, blue: 0.38, alpha: 1))
    /// Added words: the brand blue, deep on white glass and light on dark glass.
    static let addedColor = GlassColor.blueText

    /// The text before the change, with what was taken out marked.
    static func before(_ segments: [WordDiff.Segment]) -> AttributedString {
        attributed(segments.filter { $0.kind != .added })
    }

    /// The text after the change, with what was put in marked.
    static func after(_ segments: [WordDiff.Segment]) -> AttributedString {
        attributed(segments.filter { $0.kind != .removed })
    }

    /// Both texts as one: what was taken out and what was put in, in reading order.
    static func attributed(_ segments: [WordDiff.Segment]) -> AttributedString {
        var result = AttributedString()
        for segment in segments {
            var part = AttributedString(segment.text)
            switch segment.kind {
            case .same:
                break
            case .removed:
                part.foregroundColor = removedColor
                part.backgroundColor = removedColor.opacity(0.16)
                part.strikethroughStyle = .single
            case .added:
                part.foregroundColor = addedColor
                part.backgroundColor = GlassColor.blue.opacity(0.22)
            }
            result += part
        }
        return result
    }
}
