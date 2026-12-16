import SwiftUI

/// What follows a dictation: the capsule with Undo, Correct and Changes, and above it the
/// card with what cleanup or a correction changed. Sits in a panel that takes clicks but never
/// keyboard focus.
struct DictationReviewOverlayView: View {
    let controller: DictationReviewController
    /// Called with the size the content needs, so the panel is no larger than it.
    var onSize: (CGSize) -> Void = { _ in }

    var body: some View {
        VStack(spacing: 10) {
            if controller.showsChanges, let changes = controller.changes {
                DictationChangesCard(changes: changes) {
                    controller.closeChanges()
                }
            }
            if let text = DictationReviewLabel.text(for: controller.state, message: controller.message) {
                QuickActionCapsuleView(
                    text: text,
                    buttons: controller.buttons,
                    card: controller.showsChanges ? .changes : nil,
                    showsOrb: !controller.showsChanges,
                    isBusy: controller.state == .correcting,
                    isListening: controller.state == .listening,
                    onButton: press)
            }
        }
        .padding(ClickOverlay.padding)
        .fixedSize()
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { size in
            onSize(size)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .tint(GlassColor.blue)
    }

    private func press(_ button: QuickActionButton) {
        switch button {
        case .undo: Task { await controller.undo() }
        case .redo: Task { await controller.redo() }
        case .correct: Task { await controller.correct() }
        case .changes: controller.toggleChanges()
        case .again: break
        }
    }
}
