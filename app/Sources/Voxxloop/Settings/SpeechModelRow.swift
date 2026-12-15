import SwiftUI

/// One model in the Speech Model tab: what it is, and what can be done with it. The
/// model in use is marked with a blue pill and a tinted row.
struct SpeechModelRow: View {
    let model: SpeechModel
    let isSelected: Bool
    let isInstalled: Bool
    let status: TranscriberStatus
    let use: () -> Void
    let delete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: model.name)
                        .fontWeight(.medium)
                    Text(model.summary)
                        .glassSubtitle()
                }
                Spacer()
                Text(
                    Measurement(value: Double(model.megabytes), unit: UnitInformationStorage.megabytes),
                    format: .byteCount(style: .file)
                )
                .font(.callout)
                .foregroundStyle(GlassColor.secondaryText)
                .monospacedDigit()
                trailing
                    .frame(minWidth: 96, alignment: .trailing)
            }
            if isSelected, status == .loading || status == .notPrepared {
                GlassProgressBar(value: nil)
                if status == .loading {
                    // macOS compiles a model for the Neural Engine the first time it is
                    // loaded, which takes minutes and shows no progress of its own.
                    Text("Optimizing for this Mac. The first time takes a few minutes; dictation is ready after that.")
                        .glassSubtitle()
                }
            }
        }
        .padding(.vertical, 3)
        .glassRow()
        .background(GlassColor.blue.opacity(isSelected ? 0.1 : 0))
    }

    @ViewBuilder
    private var trailing: some View {
        if isSelected {
            switch status {
            case .ready:
                GlassStatusPill(title: "In Use", symbol: "checkmark")
            case .downloading(let fraction):
                GlassProgressBar(value: fraction)
                    .frame(width: 90)
            case .notPrepared, .loading:
                EmptyView()
            case .failed:
                Button("Try Again", action: use)
            }
        } else {
            HStack(spacing: 8) {
                if isInstalled {
                    Button("Delete", systemImage: "trash", role: .destructive, action: delete)
                        .buttonStyle(GlassIconButtonStyle())
                        .help(String(localized: "Delete"))
                }
                Button(isInstalled ? "Use" : "Download", action: use)
            }
        }
    }
}
