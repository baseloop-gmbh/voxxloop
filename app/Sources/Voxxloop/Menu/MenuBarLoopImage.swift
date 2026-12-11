import AppKit

/// The loop as a menu bar image.
enum MenuBarLoopImage {
    static let size = NSSize(width: 24, height: 16)

    /// - Parameters:
    ///   - color: `nil` draws a template image that follows the menu bar's appearance.
    ///   - glow: 0 to 1, a soft halo in the same colour while dictating.
    static func make(color: NSColor?, opacity: CGFloat = 1, glow: CGFloat = 0) -> NSImage {
        let image = NSImage(size: size, flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            let glyphRect = rect.insetBy(dx: 2, dy: 3)
            let path = LoopGlyph.path(fitting: glyphRect)
            let fill = (color ?? .black).withAlphaComponent(opacity)

            context.saveGState()
            if let color, glow > 0 {
                context.setShadow(offset: .zero, blur: 1 + 3 * glow, color: color.withAlphaComponent(glow).cgColor)
            }
            context.addPath(path)
            context.setFillColor(fill.cgColor)
            context.fillPath()
            context.restoreGState()
            return true
        }
        image.isTemplate = color == nil
        return image
    }
}
