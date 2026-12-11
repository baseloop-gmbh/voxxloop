import SwiftUI

/// A soft glow along the bottom edge of the screen. A pure function of phase, voice
/// level and time, so it can be rendered for snapshots; `OverlayView` animates it.
struct OverlayGlow: View {
    let phase: OverlayPhase
    /// Smoothed voice level from 0 to 1.
    let level: Double
    /// Seconds since some fixed point, for the slow drift of the colour blobs.
    let time: Double

    /// The height the glow itself is sized for. The window is taller, so the glow can
    /// fade out well before the window's top edge.
    static let glowHeight: CGFloat = 160

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            let glowHeight = min(height, Self.glowHeight)
            ZStack {
                ForEach(Array(blobs.enumerated()), id: \.offset) { index, blob in
                    Ellipse()
                        .fill(blob.color)
                        .frame(width: width * blob.width, height: glowHeight * blobHeight(index))
                        .position(
                            x: width * blobX(blob, index),
                            y: height  // centred on the bottom edge, so half is off screen
                        )
                        .opacity(blobOpacity(index))
                }
            }
            .blur(radius: glowHeight * 0.32)
            .frame(width: width, height: height)
            // Fades the glow out towards the top. A smooth curve: a gradient with corners
            // in it shows its corners as faint lines.
            .mask {
                LinearGradient(stops: Self.fadeStops, startPoint: .top, endPoint: .bottom)
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: Fade

    /// Opacity from the top of the window (0) to the bottom (1): zero for the top tenth,
    /// then a smoothstep, which starts and ends without a corner.
    static func fade(at position: Double) -> Double {
        let t = min(max((position - 0.1) / 0.9, 0), 1)
        return t * t * (3 - 2 * t)
    }

    private static let fadeStops: [Gradient.Stop] = (0...24).map { step in
        let position = Double(step) / 24
        return Gradient.Stop(color: .black.opacity(fade(at: position)), location: position)
    }

    // MARK: Look

    private struct Blob {
        let color: Color
        let width: Double
        let x: Double
        let drift: Double
        let speed: Double
    }

    private var blobs: [Blob] {
        switch phase {
        case .listening, .hidden:
            return [
                // Shades of the voiceloop blue: deep, bright and a light sky blue.
                Blob(color: Color(red: 0.10, green: 0.36, blue: 1.00), width: 0.45, x: 0.30, drift: 0.06, speed: 0.31),
                Blob(color: Color(red: 0.22, green: 0.62, blue: 1.00), width: 0.40, x: 0.55, drift: 0.08, speed: 0.23),
                Blob(color: Color(red: 0.16, green: 0.46, blue: 0.98), width: 0.42, x: 0.75, drift: 0.05, speed: 0.37),
            ]
        case .processing:
            return [
                // Paler and calmer than listening, so the change is visible.
                Blob(color: Color(red: 0.45, green: 0.62, blue: 1.00), width: 0.40, x: 0.30, drift: 0.20, speed: 0.50),
                Blob(color: Color(red: 0.62, green: 0.78, blue: 1.00), width: 0.40, x: 0.70, drift: 0.20, speed: 0.50),
            ]
        case .failed:
            return [
                Blob(color: Color(red: 1.00, green: 0.25, blue: 0.25), width: 0.90, x: 0.50, drift: 0, speed: 0)
            ]
        }
    }

    private func blobX(_ blob: Blob, _ index: Int) -> Double {
        if phase == .processing {
            // A slow sweep from side to side, the two blobs half a cycle apart.
            return blob.x + blob.drift * sin(time * blob.speed * 2 * .pi + Double(index) * .pi)
        }
        return blob.x + blob.drift * sin(time * blob.speed * 2 * .pi + Double(index))
    }

    private func blobHeight(_ index: Int) -> Double {
        switch phase {
        case .listening, .hidden:
            // A gentle breath while silent, growing with the voice.
            let breath = 0.06 * sin(time * 1.6 + Double(index) * 1.3)
            return 0.5 + breath + 0.6 * level
        case .processing:
            return 0.6
        case .failed:
            return 0.8
        }
    }

    private func blobOpacity(_ index: Int) -> Double {
        switch phase {
        case .listening, .hidden:
            return 0.4 + 0.35 * level
        case .processing:
            return 0.4 + 0.1 * sin(time * 2 + Double(index))
        case .failed:
            return 0.7
        }
    }
}
