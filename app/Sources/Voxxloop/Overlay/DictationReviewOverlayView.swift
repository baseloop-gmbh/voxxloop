import SwiftUI

/// What follows a cleaned-up dictation: the capsule with Undo and Changes, and above it
/// the card with what cleanup changed. Sits in a panel that takes clicks but never
/// keyboard focus.
struct DictationReviewOverlayView: View {
    let controller: DictationReviewController
    /// Called with the size the content needs, so the panel is no larger than it.
    var onSize: (CGSize) -> Void = { _ in }

    var body: some View {
        VStack(spacing: 10) {
            if controller.showsChanges, let dictation = controller.dictation {
                DictationChangesCard(dictation: dictation) {
                    controller.closeChanges()
                }
            }
            if let text = DictationReviewLabel.text(for: controller.state) {
                QuickActionCapsuleView(
                    text: text,
                    buttons: DictationReviewLabel.buttons(for: controller.state, canExchange: controller.canExchange),
                    card: controller.showsChanges ? .changes : nil,
                    showsOrb: !controller.showsChanges,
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
        case .changes: controller.toggleChanges()
        case .again: break
        }
    }
}
