import SwiftUI

/// A thin progress bar in brand blue with a glow. Without a value it shows work whose
/// length is not known: a light that runs along the bar, or stands still with "Reduce
/// motion" switched on.
struct GlassProgressBar: View {
    /// From 0 to 1; `nil` while the length of the work is not known.
    let value: Double?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let height: CGFloat = 5
    /// The share of the bar the running light covers, and the seconds one run takes.
    private static let lightShare = 0.35
    private static let period = 1.6

    var body: some View {
        Capsule(style: .circular)
            .fill(GlassColor.controlFill)
            .frame(height: Self.height)
            .overlay {
                GeometryReader { geometry in
                    if let value {
                        light(width: geometry.size.width * min(max(value, 0), 1), offset: 0)
                    } else if reduceMotion {
                        light(width: geometry.size.width * Self.lightShare, offset: 0)
                    } else {
                        TimelineView(.animation) { context in
                            let width = geometry.size.width
                            light(
                                width: width * Self.lightShare,
                                offset: Self.position(at: context.date) * width * (1 + Self.lightShare)
                                    - width * Self.lightShare)
                        }
                    }
                }
            }
            .clipShape(Capsule(style: .circular))
            .shadow(color: GlassColor.blue.opacity(0.45), radius: 4)
            .accessibilityHidden(value == nil)
            .accessibilityValue(Text((value ?? 0).formatted(.percent.precision(.fractionLength(0)))))
    }

    /// Where the running light is in its run, from 0 to 1.
    static func position(at date: Date) -> Double {
        date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period
    }

    private func light(width: CGFloat, offset: CGFloat) -> some View {
        Capsule(style: .circular)
            .fill(
                LinearGradient(
                    colors: [Color(red: 0.16, green: 0.45, blue: 1), Color(red: 0.42, green: 0.68, blue: 1)],
                    startPoint: .leading, endPoint: .trailing)
            )
            .frame(width: max(width, 0), height: Self.height)
            .offset(x: offset)
    }
}
