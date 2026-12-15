import SwiftUI

/// The result of a quick action set to Preview first: the text, its versions, and the
/// buttons that decide what happens with it. Nothing in the app changes before Apply.
struct QuickActionPreviewCard: View {
    static let width: CGFloat = 520
    static let cornerRadius: CGFloat = 24

    let session: QuickActionSession
    /// A correction is being recorded.
    var isListening = false
    /// Another version is being made; the card waits.
    var isBusy = false
    var againMenuOpen = false
    var hasOtherActions = true
    /// Whether a correction can be spoken; not with the model on this Mac.
    var canRefine = true
    var onSelect: (Int) -> Void = { _ in }
    var onDiscard: () -> Void = {}
    var onAgain: () -> Void = {}
    var onAgainMenu: () -> Void = {}
    var onRefine: () -> Void = {}
    var onApply: () -> Void = {}
    /// Whether Apply copies the result instead of putting it into the app.
    var copies = false

    private var applyTitle: LocalizedStringKey { copies ? "Copy" : "Apply" }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            QuickActionCardHeader(name: session.action.name, detail: session.direction?.label, isBusy: isBusy) {
                Group {
                    if session.versions.count > 1 {
                        Text("Version \(session.shown + 1)")
                    } else {
                        Text("Preview")
                    }
                }
                .font(.system(size: 12))
                .foregroundStyle(GlassColor.secondaryText)
            }
            if session.versions.count > 1 {
                versions
            }
            ScrollView {
                Text(session.current?.text ?? "")
                    .font(.system(size: 13.5))
                    .lineSpacing(3)
                    .foregroundStyle(GlassColor.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 16)
                    .padding(.top, 2)
                    .padding(.bottom, 4)
            }
            .frame(maxHeight: 230)
            .opacity(isListening || isBusy ? 0.45 : 1)
            footer
        }
        .frame(width: Self.width)
        .overlaySurface(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous), kind: .card)
    }

    /// While a correction is recorded, the same button ends the recording.
    private var refineTitle: LocalizedStringKey {
        isListening ? "Done" : "Refine"
    }

    private var versions: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 5) {
                ForEach(Array(session.versions.enumerated()), id: \.element.id) { index, version in
                    Button(QuickActionLabel.chip(for: version)) { onSelect(index) }
                        .buttonStyle(
                            OverlayPillButtonStyle(kind: index == session.shown ? .active : .quiet, height: 22))
                }
            }
            .padding(.horizontal, 14)
            // Room for the glow of the version shown.
            .padding(.vertical, 5)
        }
        .padding(.bottom, 5)
        .disabled(isListening || isBusy)
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Button("Discard", action: onDiscard)
                .buttonStyle(OverlayPillButtonStyle())
            Spacer()
            HStack(spacing: 2) {
                Button("Again", action: onAgain)
                    .buttonStyle(OverlayPillButtonStyle())
                if hasOtherActions {
                    Button(action: onAgainMenu) {
                        Image(systemName: "chevron.up")
                            .font(.system(size: 9, weight: .semibold))
                            .padding(.horizontal, -4)
                    }
                    .buttonStyle(OverlayPillButtonStyle(kind: againMenuOpen ? .active : .quiet))
                    .accessibilityLabel(Text("Other actions"))
                }
            }
            .disabled(isListening || isBusy)
            if canRefine {
                Button(action: onRefine) {
                    Label(refineTitle, systemImage: "mic.fill")
                }
                .buttonStyle(OverlayPillButtonStyle(kind: isListening ? .active : .quiet))
                .disabled(isBusy)
            }
            Button(applyTitle, action: onApply)
                .buttonStyle(OverlayPillButtonStyle(kind: .prominent))
                .disabled(isListening || isBusy)
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }
}
