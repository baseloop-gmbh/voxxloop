import SwiftUI

/// The ring in the sidebar's status card: closed and green with a checkmark when the
/// speech model is ready, filling while it downloads, turning while it loads, red when
/// it failed.
struct SettingsStatusRing: View {
    static let diameter: CGFloat = 30

    let status: TranscriberStatus

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let green = Color(red: 0.38, green: 0.88, blue: 0.64)
    private static let red = Color(red: 1, green: 0.45, blue: 0.48)
    private static let lineWidth: CGFloat = 2.5

    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.18), lineWidth: Self.lineWidth)
            switch status {
            case .ready:
                Circle().stroke(Self.green, lineWidth: Self.lineWidth)
                symbol("checkmark")
            case .failed:
                Circle().stroke(Self.red, lineWidth: Self.lineWidth)
                symbol("exclamationmark")
            case .downloading(let fraction):
                arc(from: 0, to: max(0.03, min(fraction, 1)))
            case .notPrepared, .loading:
                if reduceMotion {
                    arc(from: 0, to: 0.3)
                } else {
                    TimelineView(.animation) { context in
                        arc(from: 0, to: 0.3)
                            .rotationEffect(.degrees(Self.angle(at: context.date)))
                    }
                }
            }
        }
        .padding(Self.lineWidth / 2)
        .frame(width: Self.diameter, height: Self.diameter)
        .accessibilityHidden(true)
    }

    /// One turn in 1.2 seconds.
    static func angle(at date: Date) -> Double {
        date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.2) / 1.2 * 360
    }

    private func arc(from start: Double, to end: Double) -> some View {
        Circle()
            .trim(from: start, to: end)
            .stroke(Color.white, style: StrokeStyle(lineWidth: Self.lineWidth, lineCap: .round))
            .rotationEffect(.degrees(-90))
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.white)
    }
}
