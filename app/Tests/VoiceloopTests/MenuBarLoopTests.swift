import AppKit
import Testing

@testable import Voiceloop

@MainActor
struct MenuBarLoopTests {
    @Test func loopFitsTheRectAndKeepsItsShape() {
        let rect = CGRect(x: 2, y: 3, width: 20, height: 10)
        let box = LoopGlyph.path(fitting: rect).boundingBoxOfPath

        #expect(box.minX >= rect.minX - 0.01 && box.maxX <= rect.maxX + 0.01)
        #expect(box.minY >= rect.minY - 0.01 && box.maxY <= rect.maxY + 0.01)
        #expect(abs(box.width / box.height - LoopGlyph.aspectRatio) < 0.02)
        #expect(abs(box.midX - rect.midX) < 0.01 && abs(box.midY - rect.midY) < 0.01)
    }

    @Test func colouredLoopIsNotATemplate() {
        #expect(!MenuBarLoopImage.make(color: BrandColor.blue).isTemplate)
        #expect(MenuBarLoopImage.make(color: nil).isTemplate)
    }

    @Test func loopIsDrawn() throws {
        let image = MenuBarLoopImage.make(color: BrandColor.blue)
        let cgImage = try #require(image.cgImage(forProposedRect: nil, context: nil, hints: nil))
        let bitmap = NSBitmapImageRep(cgImage: cgImage)
        let opaque = (0..<bitmap.pixelsWide).flatMap { x in
            (0..<bitmap.pixelsHigh).map { y in bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0 }
        }
        .filter { $0 > 0.5 }
        #expect(opaque.count > 30)
    }
}
