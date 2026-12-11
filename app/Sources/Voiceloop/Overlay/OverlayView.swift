import SwiftUI

/// Animates `OverlayGlow` with the live voice level. The animation runs only while the
/// overlay is visible, so it costs nothing when idle.
struct OverlayView: View {
    let model: OverlayModel

    @State private var smoother = LevelSmoother()

    var body: some View {
        TimelineView(.animation(paused: model.phase == .hidden)) { context in
            let level = smoother.next(target: Double(model.levelMeter.level), at: context.date)
            OverlayGlow(
                phase: model.phase,
                level: model.phase == .listening ? level : 0,
                time: context.date.timeIntervalSinceReferenceDate
            )
        }
    }
}
