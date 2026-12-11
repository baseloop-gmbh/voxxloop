import AppKit
import SwiftUI

/// The menu bar icon: the voxxloop loop in blue. It pulses with the voice while
/// recording and breathes while transcribing.
struct MenuBarIcon: View {
    let state: DictationState
    let transcriberStatus: TranscriberStatus
    let pulse: MenuBarPulse

    var body: some View {
        Image(nsImage: image)
            .renderingMode(image.isTemplate ? .template : .original)
            .accessibilityLabel(Text("voxxloop"))
    }

    private var image: NSImage {
        switch transcriberStatus {
        case .downloading(let fraction):
            return ProgressRingImage.make(fraction: fraction)
        case .notPrepared, .loading:
            // Not usable yet: the plain loop, dimmed.
            return MenuBarLoopImage.make(color: nil, opacity: 0.45)
        case .failed:
            return Self.warning
        case .ready:
            break
        }

        switch state {
        case .idle, .cancelled:
            return MenuBarLoopImage.make(color: BrandColor.blue)
        case .recording, .transcribing, .polishing, .writing, .inserting:
            let intensity = CGFloat(pulse.intensity)
            let color = BrandColor.blue.blended(withFraction: intensity, of: BrandColor.brightBlue) ?? BrandColor.blue
            return MenuBarLoopImage.make(color: color, glow: intensity)
        case .failed:
            return Self.warning
        }
    }

    private static let warning: NSImage = {
        let image =
            NSImage(systemSymbolName: "exclamationmark.triangle", accessibilityDescription: nil) ?? NSImage()
        image.isTemplate = true
        return image
    }()
}
