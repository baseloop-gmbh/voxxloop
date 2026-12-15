import SwiftUI

/// A label on the left and its control on the right, as one row of a glass section.
struct GlassRowLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        Row(configuration: configuration)
    }

    private struct Row: View {
        let configuration: Configuration

        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    configuration.label
                }
                .opacity(isEnabled ? 1 : 0.5)
                Spacer(minLength: 8)
                configuration.content
            }
            .glassRow()
        }
    }
}
