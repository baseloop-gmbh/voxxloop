import AppKit
import SwiftUI

/// The two ways to clean up on this Mac: the model voxxloop downloads, and Apple's own.
struct LocalCleanupSection: View {
    let models: CleanupModelStore

    @State private var appleIssue = AppleIntelligence.issue

    var body: some View {
        GlassSection {
            CleanupModelRow(store: models)
            AppleIntelligenceRow(issue: appleIssue)
        } header: {
            Text("On this Mac")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text("Nothing you say leaves this Mac. Selected text and the clipboard are not used.")
                if let model = models.model {
                    CleanupModelCredits(model: model)
                }
            }
            .settingsFooter()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            // Coming back from System Settings, where Apple Intelligence is switched on.
            appleIssue = AppleIntelligence.issue
            models.refresh()
        }
    }
}
