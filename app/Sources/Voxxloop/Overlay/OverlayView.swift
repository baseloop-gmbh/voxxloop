import SwiftUI

/// Animates `OverlayGlow` with the live voice level and shows the label above it. The
/// animation runs only while the overlay is visible, so it costs nothing when idle.
struct OverlayView: View {
    let model: OverlayModel

    @State private var smoother = LevelSmoother()

    var body: some View {
        ZStack(alignment: .bottom) {
            TimelineView(.animation(paused: model.phase == .hidden)) { context in
                let level = smoother.next(target: Double(model.levelMeter.level), at: context.date)
                OverlayGlow(
                    phase: model.phase,
                    level: model.phase == .listening ? level : 0,
                    time: context.date.timeIntervalSinceReferenceDate
                )
            }

            if let label = model.label {
                OverlayLabelView(text: label, phase: model.phase)
                    .padding(.bottom, 28)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: model.label)
    }
}
