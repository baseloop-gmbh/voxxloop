import SwiftUI

/// The cleanup model for this Mac: what it is, its size, and downloading or deleting it.
struct CleanupModelRow: View {
    let store: CleanupModelStore

    @State private var isConfirmingDelete = false

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: store.model?.name ?? "Qwen3.5 4B")
                Text("Keeps your wording, in German and English. Downloaded once.")
                    .glassSubtitle()
                if !store.hasRecommendedMemory {
                    Text("This Mac has less than 16 GB of memory. The basic cleanup by Apple suits it better.")
                        .font(.callout)
                        .foregroundStyle(GlassColor.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if case .failed(let message) = store.state {
                    Text(verbatim: message)
                        .font(.callout)
                        .foregroundStyle(GlassColor.destructive)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            Text(store.bytes, format: .byteCount(style: .file))
                .font(.callout)
                .foregroundStyle(GlassColor.secondaryText)
                .monospacedDigit()
            trailing
                .frame(minWidth: 96, alignment: .trailing)
        }
        .glassRow()
        .confirmationDialog("Delete the cleanup model?", isPresented: $isConfirmingDelete) {
            Button("Delete", role: .destructive, action: store.delete)
        } message: {
            Text("Dictations are inserted as recognised until it is downloaded again.")
        }
    }

    @ViewBuilder
    private var trailing: some View {
        switch store.state {
        case .ready:
            HStack(spacing: 8) {
                Label("Downloaded", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(GlassColor.positive)
                Button("Delete", systemImage: "trash", role: .destructive) { isConfirmingDelete = true }
                    .buttonStyle(GlassIconButtonStyle())
                    .help(String(localized: "Delete"))
            }
        case .downloading(let fraction):
            HStack(spacing: 8) {
                GlassProgressBar(value: fraction)
                    .frame(width: 80)
                Button("Stop", systemImage: "xmark", action: store.cancelDownload)
                    .buttonStyle(GlassIconButtonStyle())
                    .help(String(localized: "Stop"))
            }
        case .notDownloaded:
            Button("Download", action: store.download)
        case .failed:
            Button("Try Again", action: store.download)
        }
    }
}
