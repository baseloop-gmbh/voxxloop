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
}
