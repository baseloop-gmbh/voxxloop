import AppKit
import SwiftUI

/// The colours of the glass look, each with a value for the light and the dark
/// appearance. Layers are white or navy at a low opacity, so they take on what is behind
/// them; the brand blue marks what is on, in use or open.
enum GlassColor {
    static let navy = NSColor(srgbRed: 0.05, green: 0.09, blue: 0.22, alpha: 1)

    /// Text on a page or a card.
    static let text = dynamic(light: navy, dark: NSColor(white: 1, alpha: 0.96))
    static let secondaryText = dynamic(
        light: NSColor(srgbRed: 0.33, green: 0.38, blue: 0.51, alpha: 1),
        dark: NSColor(srgbRed: 0.66, green: 0.71, blue: 0.85, alpha: 1))

    /// A section of a page.
    static let cardFill = dynamic(light: NSColor(white: 1, alpha: 0.9), dark: NSColor(white: 1, alpha: 0.055))
    static let cardStroke = dynamic(light: NSColor(white: 1, alpha: 0.9), dark: NSColor(white: 1, alpha: 0.1))
    static let cardShadow = dynamic(light: navy.withAlphaComponent(0.1), dark: .clear)
    static let divider = dynamic(light: navy.withAlphaComponent(0.08), dark: NSColor(white: 1, alpha: 0.07))

    /// Pop-up buttons, quiet buttons and tags.
    static let controlFill = dynamic(light: navy.withAlphaComponent(0.055), dark: NSColor(white: 1, alpha: 0.1))
    static let controlPressedFill = dynamic(
        light: navy.withAlphaComponent(0.12), dark: NSColor(white: 1, alpha: 0.18))
    static let controlStroke = dynamic(light: navy.withAlphaComponent(0.1), dark: NSColor(white: 1, alpha: 0.14))

    /// Fields that take text.
    static let fieldFill = dynamic(light: navy.withAlphaComponent(0.04), dark: NSColor(white: 0, alpha: 0.32))
    static let fieldStroke = dynamic(light: navy.withAlphaComponent(0.12), dark: NSColor(white: 1, alpha: 0.12))

    /// The main button of a group: white on dark glass, navy on white glass.
    static let primaryFill = dynamic(light: navy, dark: .white)
    static let primaryText = dynamic(light: .white, dark: navy)

    /// The selected row of a list on a page: the white pill of the sidebar on dark glass,
    /// its inverse on white glass.
    static let selectionFill = dynamic(light: BrandColor.blue, dark: .white)
    static let selectionText = dynamic(light: .white, dark: navy)

    static let switchOff = dynamic(light: navy.withAlphaComponent(0.16), dark: NSColor(white: 1, alpha: 0.18))

    static let blue = Color(nsColor: BrandColor.blue)
    /// The brand blue as text and symbols: deeper on white, lighter on dark glass.
    static let blueText = dynamic(
        light: NSColor(srgbRed: 0.1, green: 0.36, blue: 0.92, alpha: 1),
        dark: NSColor(srgbRed: 0.5, green: 0.72, blue: 1, alpha: 1))
    static let positive = dynamic(
        light: NSColor(srgbRed: 0.08, green: 0.52, blue: 0.33, alpha: 1),
        dark: NSColor(srgbRed: 0.38, green: 0.88, blue: 0.64, alpha: 1))
    static let warning = dynamic(
        light: NSColor(srgbRed: 0.72, green: 0.4, blue: 0.02, alpha: 1),
        dark: NSColor(srgbRed: 1, green: 0.72, blue: 0.36, alpha: 1))
    static let destructive = dynamic(
        light: NSColor(srgbRed: 0.76, green: 0.14, blue: 0.2, alpha: 1),
        dark: NSColor(srgbRed: 1, green: 0.62, blue: 0.66, alpha: 1))

    static func dynamic(light: NSColor, dark: NSColor) -> Color {
        Color(
            nsColor: NSColor(name: nil) { appearance in
                appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            })
    }
}
