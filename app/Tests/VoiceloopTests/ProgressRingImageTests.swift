import AppKit
import Testing

@testable import Voiceloop

@MainActor
struct ProgressRingImageTests {
    @Test(arguments: [-0.5, 0, 0.42, 1, 1.5])
    func isAMenuBarSizedTemplateImage(_ fraction: Double) {
        let image = ProgressRingImage.make(fraction: fraction)

        #expect(image.isTemplate)
        #expect(image.size == NSSize(width: 16, height: 16))
        #expect(image.cgImage(forProposedRect: nil, context: nil, hints: nil) != nil)
    }
}
