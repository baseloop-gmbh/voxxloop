import SwiftUI

/// The round glass orb at the leading edge of the capsule and of a card's header, which
/// holds the loop. While the app waits, a light runs around the loop as the progress
/// animation. After a failure the orb is red and holds an exclamation mark.
struct OverlayOrb: View {
    enum Content: Equatable {
        case loop
        /// The app waits: the light runs.
        case running
        case failed
    }

    var content = Content.loop
    var diameter: CGFloat = 26

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The share of the loop that is lit, and the seconds the light takes for one round.
    private static let lightShare = 0.3
    private static let period = 1.5

    var body: some View {
        Circle()
            .fill(fill)
            .overlay {
                Circle().strokeBorder(Color.white.opacity(colorScheme == .dark ? 0.5 : 0.7), lineWidth: 1)
            }
            .shadow(color: glow, radius: 4)
            .overlay { symbol }
            .frame(width: diameter, height: diameter)
            .accessibilityHidden(true)
    }

    @ViewBuilder private var symbol: some View {
        let width = diameter * 0.62
        let frame = CGSize(width: width, height: width / LoopGlyph.aspectRatio)
        switch content {
        case .failed:
            Image(systemName: "exclamationmark")
                .font(.system(size: diameter * 0.5, weight: .bold))
                .foregroundStyle(.white)
        case .loop:
            LoopGlyphView()
                .fill(.white)
                .frame(width: frame.width, height: frame.height)
        case .running:
            if reduceMotion {
                LoopGlyphView()
                    .fill(.white)
                    .frame(width: frame.width, height: frame.height)
            } else {
                TimelineView(.animation) { context in
                    runningLoop(at: Self.position(at: context.date), in: frame)
                }
            }
        }
    }

    /// The loop dimmed, and the lit part of it starting at `position` (0 to 1).
    func runningLoop(at position: Double, in frame: CGSize) -> some View {
        let end = position + Self.lightShare
        let style = StrokeStyle(lineWidth: frame.width * LoopCenterline.strokeShare * 1.15, lineCap: .round)
        return ZStack {
            LoopGlyphView()
                .fill(.white.opacity(0.35))
            LoopCenterline()
                .trim(from: position, to: min(end, 1))
                .stroke(.white, style: style)
            if end > 1 {
                // The light crosses the point where the line starts and ends.
                LoopCenterline()
                    .trim(from: 0, to: end - 1)
                    .stroke(.white, style: style)
            }
        }
        .shadow(color: .white.opacity(0.7), radius: 1.5)
        .frame(width: frame.width, height: frame.height)
    }

    /// Where the light is on its round, from 0 to 1.
    static func position(at date: Date) -> Double {
        date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period
    }

    private var fill: LinearGradient {
        let colors: [Color]
        switch (content, colorScheme) {
        case (.failed, _):
            colors = [Color(red: 0.96, green: 0.42, blue: 0.46), Color(red: 0.78, green: 0.2, blue: 0.27)]
        case (_, .dark):
            // Glass: the capsule's blue shows through.
            colors = [.white.opacity(0.42), .white.opacity(0.12)]
        default:
            // Solid, so the white loop stays visible on white glass.
            colors = [Color(red: 0.32, green: 0.6, blue: 1), Color(red: 0.12, green: 0.4, blue: 0.96)]
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private var glow: Color {
        if content == .failed { return .clear }
        return colorScheme == .dark ? .white.opacity(0.2) : GlassColor.blue.opacity(0.4)
    }
}
