import AppKit
import SwiftUI
import Testing

@testable import Voiceloop

@MainActor
struct OverlayGlowTests {
    /// The glow must fade out completely before the top of its window, or the window
    /// edge shows as a hard line across the screen.
    @Test(arguments: [OverlayPhase.listening, .processing, .failed])
    func fadesOutBeforeTheTopEdge(_ phase: OverlayPhase) throws {
        let view = OverlayGlow(phase: phase, level: 1, time: 0)
            .frame(width: 600, height: OverlayPresenter.height)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let image = try #require(renderer.cgImage)
        let bitmap = NSBitmapImageRep(cgImage: image)

        let topAlpha = (0..<bitmap.pixelsWide).map { bitmap.colorAt(x: $0, y: 0)?.alphaComponent ?? 0 }.max() ?? 0
        let bottomAlpha =
            (0..<bitmap.pixelsWide).map { bitmap.colorAt(x: $0, y: bitmap.pixelsHigh - 1)?.alphaComponent ?? 0 }
            .max() ?? 0

        #expect(topAlpha < 0.02, "top edge alpha \(topAlpha)")
        #expect(bottomAlpha > 0.3, "bottom edge alpha \(bottomAlpha)")
    }
}
