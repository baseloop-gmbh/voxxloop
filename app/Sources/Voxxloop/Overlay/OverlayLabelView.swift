import SwiftUI

/// The capsule with the overlay's label: the orb with the loop, and the text. While the
/// dictation is processed a light runs around the loop; after a failure the capsule is
/// red.
struct OverlayLabelView: View {
    let text: String
    var phase = OverlayPhase.hidden

    var body: some View {
        HStack(spacing: 9) {
            OverlayOrb(content: orb)
            OverlayCapsuleText(text: text, isPlain: phase == .failed)
        }
        .padding(.leading, 6)
        .padding(.trailing, 16)
        .frame(minHeight: 38)
        .overlaySurface(Capsule(style: .circular), kind: phase == .failed ? .failed : .capsule)
        .frame(maxWidth: 560)
    }

    private var orb: OverlayOrb.Content {
        switch phase {
        case .processing: .running
        case .failed: .failed
        case .listening, .hidden: .loop
        }
    }
}
