import AppKit

/// The voiceloop blues. The app icon, the menu bar loop and the overlay glow use the
/// same family.
enum BrandColor {
    static let blue = NSColor(srgbRed: 0.18, green: 0.48, blue: 1.00, alpha: 1)
    /// The peak of the menu bar pulse: brighter, but still readable on a light menu bar.
    static let brightBlue = NSColor(srgbRed: 0.32, green: 0.64, blue: 1.00, alpha: 1)
}
