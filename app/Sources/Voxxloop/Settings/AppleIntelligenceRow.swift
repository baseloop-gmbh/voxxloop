import SwiftUI

/// Apple's model as the basic cleanup: whether it can be used, and where to switch it on.
struct AppleIntelligenceRow: View {
    let issue: AppleIntelligenceIssue?

    var body: some View {
        LabeledContent {
            status
        } label: {
            Text("Basic cleanup (Apple Intelligence)")
            Text("Apple's model, nothing to download. Simpler: it changes less and misses more.")
                .glassSubtitle()
        }
    }

    @ViewBuilder
    private var status: some View {
        switch issue {
        case nil:
            Label("Ready", systemImage: "checkmark.circle.fill")
                .foregroundStyle(GlassColor.positive)
        case .notEnabled:
            hint("Switched off")
        case .modelNotReady:
            hint("Not ready yet")
        case .deviceNotEligible:
            Text("Not supported on this Mac")
                .foregroundStyle(GlassColor.secondaryText)
        case .needsNewerSystem:
            Text("Needs macOS 26 or later")
                .foregroundStyle(GlassColor.secondaryText)
        }
    }

    /// Something the user can change in System Settings > Apple Intelligence & Siri.
    private func hint(_ text: LocalizedStringKey) -> some View {
        HStack(spacing: 8) {
            Text(text)
                .foregroundStyle(GlassColor.secondaryText)
            Button("Open Settings…") {
                if let url = AppleIntelligence.settingsURL { NSWorkspace.shared.open(url) }
            }
        }
    }
}
