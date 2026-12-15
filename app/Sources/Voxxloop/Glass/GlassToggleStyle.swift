import SwiftUI

/// A toggle as one row of a glass section: the label on the left, the switch on the
/// right. VoiceOver and the keyboard get the toggle macOS knows.
struct GlassToggleStyle: ToggleStyle {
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
                Button {
                    withAnimation(.snappy(duration: 0.16)) { configuration.isOn.toggle() }
                } label: {
                    GlassSwitch(isOn: configuration.isOn)
                }
                .buttonStyle(.plain)
            }
            .glassRow()
            .accessibilityRepresentation {
                Toggle(isOn: configuration.$isOn) { configuration.label }
            }
        }
    }
}
