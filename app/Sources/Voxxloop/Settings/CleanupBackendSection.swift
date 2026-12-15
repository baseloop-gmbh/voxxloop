import SwiftUI

/// Whether dictations are cleaned up, by what, and whether anything may leave this Mac.
struct CleanupBackendSection: View {
    let cleanup: CleanupSettings

    var body: some View {
        @Bindable var cleanup = cleanup

        GlassSection {
            Toggle("Clean up dictations", isOn: $cleanup.isEnabled)
            GlassPicker("Cleaned up by", selection: $cleanup.backend) {
                ForEach(CleanupBackend.allCases) { backend in
                    Text(verbatim: backend.title).tag(backend)
                }
            }
            .disabled(!cleanup.isEnabled)
            Toggle("Show changes after dictating", isOn: $cleanup.showsChanges)
                .disabled(!cleanup.isEnabled)
            Toggle(isOn: $cleanup.isLocalOnly) {
                Text("Local only")
                Text("Nothing you dictate or select is sent anywhere. Writing is off; quick actions run on this Mac.")
                    .glassSubtitle()
            }
            if cleanup.isLocalOnly, cleanup.isEnabled, !cleanup.backend.isLocal {
                Label(
                    "Choose a cleanup on this Mac above. Until then, text is inserted as recognised.",
                    systemImage: "exclamationmark.triangle.fill"
                )
                .symbolRenderingMode(.multicolor)
                .foregroundStyle(GlassColor.secondaryText)
                .glassRow()
            }
        } header: {
            Text("Cleanup")
        } footer: {
            Text(
                "Removes filler words and fixes punctuation. A mode can name its own cleanup. Writing (replies, rewrites, texts from an instruction) always needs Claude. Quick actions run with Claude or with Qwen on this Mac, not with Apple's model."
            )
            .settingsFooter()
        }
    }
}
