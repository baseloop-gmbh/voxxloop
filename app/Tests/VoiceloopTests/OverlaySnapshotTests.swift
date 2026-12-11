import AppKit
import SwiftUI
import Testing

@testable import Voiceloop

/// Renders the overlay glow over a light and a dark backdrop to PNG files for a visual
/// check. Runs only with `make snapshots`, which sets SNAPSHOT_DIR.
@MainActor
struct OverlaySnapshotTests {
    private nonisolated static let directory = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"]

    private static let cases: [(name: String, phase: OverlayPhase, level: Double, label: String?)] = [
        ("listening-quiet", .listening, 0.05, nil),
        ("listening-loud", .listening, 0.85, nil),
        ("listening-terminal", .listening, 0.4, Mode.terminal.name),
        ("processing", .processing, 0, nil),
        ("failed", .failed, 0, TextInserterError.secureInput.errorDescription),
    ]

    @Test(.enabled(if: directory != nil), arguments: [false, true])
    func rendersOverlay(dark: Bool) async throws {
        let directory = try #require(Self.directory)
        let size = NSSize(width: 1200, height: OverlayPresenter.height)

        for snapshot in Self.cases {
            let view = ZStack(alignment: .bottom) {
                (dark ? Color(white: 0.12) : Color(white: 0.96))
                OverlayGlow(phase: snapshot.phase, level: snapshot.level, time: 0.8)
                if let label = snapshot.label {
                    OverlayLabelView(text: label).padding(.bottom, 28)
                }
            }
            .frame(width: size.width, height: size.height)
            .environment(\.colorScheme, dark ? .dark : .light)

            // ImageRenderer, unlike cacheDisplay, includes the blur.
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            let image = try #require(renderer.nsImage)
            let tiff = try #require(image.tiffRepresentation)
            let png = try #require(NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]))
            let name = "overlay-\(snapshot.name)-\(dark ? "dark" : "light").png"
            try png.write(to: URL(filePath: directory).appending(path: name))
        }
    }

    /// The menu bar loop in its states, enlarged, on a light and a dark menu bar.
    @Test(.enabled(if: directory != nil))
    func rendersMenuBarLoop() throws {
        let directory = try #require(Self.directory)
        let states: [NSImage] = [
            MenuBarLoopImage.make(color: nil, opacity: 0.45),
            MenuBarLoopImage.make(color: BrandColor.blue),
            MenuBarLoopImage.make(
                color: BrandColor.blue.blended(withFraction: 0.5, of: BrandColor.brightBlue), glow: 0.5),
            MenuBarLoopImage.make(color: BrandColor.brightBlue, glow: 1),
        ]
        let scale: CGFloat = 8
        let cell = NSSize(width: MenuBarLoopImage.size.width * scale, height: MenuBarLoopImage.size.height * scale)
        let sheet = NSImage(size: NSSize(width: cell.width * 4, height: cell.height * 2), flipped: false) { _ in
            for (row, background) in [NSColor(white: 0.93, alpha: 1), NSColor(white: 0.16, alpha: 1)].enumerated() {
                background.setFill()
                NSRect(x: 0, y: CGFloat(row) * cell.height, width: cell.width * 4, height: cell.height).fill()
                for (column, image) in states.enumerated() {
                    let rect = NSRect(
                        x: CGFloat(column) * cell.width, y: CGFloat(row) * cell.height,
                        width: cell.width, height: cell.height)
                    if image.isTemplate {
                        // What the menu bar does with a template image.
                        let tinted = NSImage(size: image.size, flipped: false) { bounds in
                            image.draw(in: bounds)
                            (row == 0 ? NSColor.black : NSColor.white).set()
                            bounds.fill(using: .sourceAtop)
                            return true
                        }
                        tinted.draw(in: rect)
                    } else {
                        image.draw(in: rect)
                    }
                }
            }
            return true
        }
        let tiff = try #require(sheet.tiffRepresentation)
        let png = try #require(NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]))
        try png.write(to: URL(filePath: directory).appending(path: "menubar-loop.png"))
    }
}
