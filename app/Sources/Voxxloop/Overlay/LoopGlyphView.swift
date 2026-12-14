import SwiftUI

/// The loop symbol as a SwiftUI shape, for small marks in the overlay.
struct LoopGlyphView: Shape {
    func path(in rect: CGRect) -> Path {
        // `LoopGlyph` draws with y pointing up; SwiftUI counts from the top.
        let flip = CGAffineTransform(translationX: 0, y: rect.minY + rect.maxY).scaledBy(x: 1, y: -1)
        return Path(LoopGlyph.path(fitting: rect)).applying(flip)
    }
}
