import SwiftUI

/// Everything a quick action shows: the capsule, and above it the preview, the changes
/// or the menu of Again. Sits in a panel that takes clicks but never keyboard focus.
struct QuickActionOverlayView: View {
    /// Room around the content for its shadows.
    static let padding: CGFloat = 14

    let controller: QuickActionController
    /// Called with the size the content needs, so the panel is no larger than it.
    var onSize: (CGSize) -> Void = { _ in }

    var body: some View {
        VStack(spacing: 10) {
            card
            if let text = QuickActionLabel.text(for: controller.state, session: controller.session) {
                QuickActionCapsuleView(
                    text: text,
                    buttons: QuickActionLabel.buttons(for: controller.state),
                    card: controller.card,
                    hasOtherActions: !controller.otherActions.isEmpty,
                    onButton: press,
                    onAgainMenu: { controller.toggleAgainMenu() })
            }
        }
        .padding(Self.padding)
        .fixedSize()
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { size in
            onSize(size)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .tint(Color(nsColor: BrandColor.blue))
    }

    @ViewBuilder private var card: some View {
        if controller.card == .againMenu {
            QuickActionAgainMenu(
                actions: controller.otherActions,
                onAgain: { Task { await controller.again() } },
                onRun: { action in Task { await controller.runOnOriginal(action) } })
        }
        if let session = controller.session {
            if showsPreview(session) {
                QuickActionPreviewCard(
                    session: session,
                    isListening: controller.state == .listening,
                    isBusy: controller.state == .running,
                    againMenuOpen: controller.card == .againMenu,
                    hasOtherActions: !controller.otherActions.isEmpty,
                    onSelect: { controller.show(version: $0) },
                    onDiscard: { controller.discard() },
                    onAgain: { Task { await controller.again() } },
                    onAgainMenu: { controller.toggleAgainMenu() },
                    onRefine: { Task { await controller.refine() } },
                    onApply: { Task { await controller.apply() } })
            } else if controller.card == .changes, let version = session.appliedVersion {
                QuickActionChangesCard(original: session.original, version: version) {
                    controller.closeCard()
                }
            }
        }
    }

    /// The preview stays up while a correction is recorded and while another version is
    /// made for it.
    private func showsPreview(_ session: QuickActionSession) -> Bool {
        switch controller.state {
        case .preview, .listening:
            session.current != nil
        case .running:
            session.current != nil && session.applied == nil
        case .idle, .inserting, .done, .undone, .notice, .failed:
            false
        }
    }

    private func press(_ button: QuickActionButton) {
        switch button {
        case .undo: controller.undo()
        case .redo: controller.redo()
        case .again: Task { await controller.again() }
        case .changes: controller.toggleChanges()
        }
    }
}
