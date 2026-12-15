import SwiftUI

/// The result of a quick action set to Preview first: the text, its versions, and the
/// buttons that decide what happens with it. Nothing in the app changes before Apply.
struct QuickActionPreviewCard: View {
    static let width: CGFloat = 520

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
            QuickActionCardHeader(name: session.action.name, detail: session.direction?.label) {
                Group {
                    if session.versions.count > 1 {
                        Text("Version \(session.shown + 1)")
                    } else {
                        Text("Preview")
                    }
                }
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            }
            if session.versions.count > 1 {
                versions
            }
            ScrollView {
                Text(session.current?.text ?? "")
                    .font(.system(size: 13))
                    .lineSpacing(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 4)
            }
            .frame(maxHeight: 230)
            .opacity(isListening || isBusy ? 0.45 : 1)
            footer
        }
        .frame(width: Self.width)
        .overlaySurface(RoundedRectangle(cornerRadius: 18, style: .continuous), isCard: true)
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
                            OverlayPillButtonStyle(kind: index == session.shown ? .active : .quiet, height: 21))
                }
            }
            .padding(.horizontal, 14)
        }
        .padding(.bottom, 9)
        .disabled(isListening || isBusy)
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Button("Discard", action: onDiscard)
                .buttonStyle(OverlayPillButtonStyle(height: 25))
            Spacer()
            HStack(spacing: 1) {
                Button("Again", action: onAgain)
                    .buttonStyle(OverlayPillButtonStyle(height: 25))
                if hasOtherActions {
                    Button(action: onAgainMenu) {
                        Image(systemName: "chevron.up")
                            .font(.system(size: 9, weight: .semibold))
                            .padding(.horizontal, -4)
                    }
                    .buttonStyle(OverlayPillButtonStyle(kind: againMenuOpen ? .active : .quiet, height: 25))
                    .accessibilityLabel(Text("Other actions"))
                }
            }
            .disabled(isListening || isBusy)
            if canRefine {
                Button(action: onRefine) {
                    Label(refineTitle, systemImage: "mic.fill")
                }
                .buttonStyle(OverlayPillButtonStyle(kind: isListening ? .active : .quiet, height: 25))
                .disabled(isBusy)
            }
            Button(applyTitle, action: onApply)
                .buttonStyle(OverlayPillButtonStyle(kind: .prominent, height: 25))
                .disabled(isListening || isBusy)
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }
}
