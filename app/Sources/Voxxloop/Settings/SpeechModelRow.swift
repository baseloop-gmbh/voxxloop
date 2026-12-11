import SwiftUI

/// One model in the Speech Model tab: what it is, and what can be done with it.
struct SpeechModelRow: View {
    let model: SpeechModel
    let isSelected: Bool
    let isInstalled: Bool
    let status: TranscriberStatus
    let use: () -> Void
    let delete: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: model.name)
                Text(model.summary)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                if isSelected, status == .loading {
                    // macOS compiles a model for the Neural Engine the first time it is
                    // loaded, which takes minutes and shows no progress of its own.
                    Text("Optimizing for this Mac. The first time takes a few minutes; dictation is ready after that.")
                        .font(.callout)
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            Text(
                Measurement(value: Double(model.megabytes), unit: UnitInformationStorage.megabytes),
                format: .byteCount(style: .file)
            )
            .font(.callout)
            .foregroundStyle(.secondary)
            .monospacedDigit()
            trailing
                .frame(minWidth: 110, alignment: .trailing)
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private var trailing: some View {
        if isSelected {
            switch status {
            case .ready:
                Label("In Use", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            case .downloading(let fraction):
                ProgressView(value: fraction)
                    .frame(width: 90)
            case .notPrepared, .loading:
                ProgressView()
                    .controlSize(.small)
            case .failed:
                Button("Try Again", action: use)
            }
        } else {
            HStack(spacing: 6) {
                if isInstalled {
                    Button("Delete", systemImage: "trash", role: .destructive, action: delete)
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderless)
                        .help(String(localized: "Delete"))
                }
                Button(isInstalled ? "Use" : "Download", action: use)
            }
        }
    }
}
