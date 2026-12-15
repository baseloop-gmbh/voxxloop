import SwiftUI

/// The state of the speech model at the bottom of the settings sidebar: a ring that
/// shows ready, loading or downloading, the state in words and the model's name.
struct SettingsStatusCard: View {
    let status: TranscriberStatus
    let modelName: String

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(spacing: 9) {
            SettingsStatusRing(status: status)
            VStack(alignment: .leading, spacing: 1) {
                Text(status.localizedDescription)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: modelName)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.white.opacity(0.72))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .frame(minHeight: 54)
        .background {
            Capsule(style: .circular)
                .fill(colorScheme == .dark ? Color.black.opacity(0.3) : Color.white.opacity(0.14))
        }
        .overlay {
            Capsule(style: .circular)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }
}
