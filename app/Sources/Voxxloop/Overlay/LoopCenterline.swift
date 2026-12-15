import SwiftUI

/// The line that runs through the middle of the loop symbol, as one closed path: a
/// figure of eight that starts at the right end. A trimmed stroke of it is the light
/// that runs around the loop while the app waits.
struct LoopCenterline: Shape {
    /// How far the line stands in from the ends of the symbol, as a share of its width:
    /// half the thickness of the symbol's stroke.
    static let strokeShare: CGFloat = 72.0 / 706.0

    func path(in rect: CGRect) -> Path {
        // `rect` holds the symbol; the symbol keeps its aspect ratio in it.
        let scale = min(rect.width / LoopGlyph.bounds.width, rect.height / LoopGlyph.bounds.height)
        let width = LoopGlyph.bounds.width * scale
        let height = LoopGlyph.bounds.height * scale
        let stroke = width * Self.strokeShare
        // A lemniscate of Bernoulli is 0.354 times as tall as it is wide; the symbol's
        // lobes are a little rounder.
        let halfWidth = (width - stroke) / 2
        let lobe = (height - stroke) / 2 / (halfWidth * 0.3536)

        var path = Path()
        let steps = 96
        for step in 0...steps {
            let t = Double(step) / Double(steps) * 2 * .pi
            let denominator = 1 + sin(t) * sin(t)
            let point = CGPoint(
                x: rect.midX + halfWidth * cos(t) / denominator,
                y: rect.midY - halfWidth * lobe * sin(t) * cos(t) / denominator)
            if step == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}
