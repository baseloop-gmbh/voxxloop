import SwiftUI

/// Everything a quick action shows: the capsule, and above it the list of actions, the
/// preview, the changes or the menu of Again. Sits in a panel that takes clicks but never keyboard focus.
struct QuickActionOverlayView: View {
    /// Room around the content for its shadows.
    static let padding = ClickOverlay.padding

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
                    showsOrb: !showsCard,
                    isBusy: controller.state == .running || controller.state == .inserting,
                    isFailure: isFailure,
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
        .tint(GlassColor.blue)
    }

    @ViewBuilder private var card: some View {
        if controller.state == .choosing {
            QuickActionListCard(actions: controller.listed, highlighted: controller.highlighted) { index in
                Task { await controller.choose(index) }
            }
        }
        if controller.card == .againMenu {
            // The same list, for the original text. Digits and shortcuts belong to the
            // list of the quick action key and to a new selection, so they are not shown.
            QuickActionListCard(actions: controller.store.actions, header: "Run on the original", showsKeys: false) {
                index in
                let action = controller.store.actions[index]
                Task { await controller.runOnOriginal(action) }
            }
        }
        if let session = controller.session {
            if showsPreview(session) {
                QuickActionPreviewCard(
                    session: session,
                    isListening: controller.state == .listening,
                    isBusy: controller.state == .running,
                    againMenuOpen: controller.card == .againMenu,
                    hasOtherActions: !controller.otherActions.isEmpty,
                    canRefine: controller.canRefine,
                    onSelect: { controller.show(version: $0) },
                    onDiscard: { controller.discard() },
                    onAgain: { Task { await controller.again() } },
                    onAgainMenu: { controller.toggleAgainMenu() },
                    onRefine: { Task { await controller.refine() } },
                    onApply: { Task { await controller.apply() } },
                    copies: controller.appliesToClipboard)
            } else if controller.card == .changes, let version = session.appliedVersion {
                ChangesCard(
                    name: version.action.name, detail: version.direction?.label, before: session.original,
                    after: version.text, isTranslation: version.action.isTranslation
                ) {
                    controller.closeCard()
                }
            }
        }
    }

    /// Whether a card with a header stands above the capsule. It has the orb then, and
    /// the capsule under it is text and buttons only.
    private var showsCard: Bool {
        guard let session = controller.session else { return false }
        return showsPreview(session) || (controller.card == .changes && session.appliedVersion != nil)
    }

    private var isFailure: Bool {
        if case .failed = controller.state { return true }
        return false
    }

    /// The preview stays up while a correction is recorded and while another version is
    /// made for it.
    private func showsPreview(_ session: QuickActionSession) -> Bool {
        switch controller.state {
        case .preview, .listening:
            session.current != nil
        case .running:
            session.current != nil && session.applied == nil
        case .idle, .choosing, .inserting, .done, .undone, .notice, .failed:
            false
        }
    }

    private func press(_ button: QuickActionButton) {
        switch button {
        case .undo: controller.undo()
        case .redo: controller.redo()
        case .again: Task { await controller.again() }
        case .changes: controller.toggleChanges()
        case .correct: break
        }
    }
}
