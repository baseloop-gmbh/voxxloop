import SwiftUI

/// A mode in the list: its name, and where its dictations are processed.
struct ModeListRow: View {
    let mode: Mode
    /// The backend that cleans up in this mode; `nil` if nothing does.
    let backend: CleanupBackend?

    var body: some View {
        HStack(spacing: 4) {
            Text(mode.name)
                .lineLimit(1)
            Spacer(minLength: 0)
            if let backend {
                Image(systemName: backend.locationSymbol)
                    .imageScale(.small)
                    .foregroundStyle(.secondary)
                    .help(backend.location)
                    .accessibilityLabel(Text(verbatim: backend.location))
            }
        }
    }
}
