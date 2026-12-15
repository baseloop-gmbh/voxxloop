import SwiftUI

/// A state worth a glance, as a small pill with a symbol: brand blue with a glow for
/// what is in use, green-tinted for a check that passed.
struct GlassStatusPill: View {
    enum Kind {
        case accent, positive
    }

    let title: LocalizedStringKey
    let symbol: String
    var kind = Kind.accent

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.system(size: 13, weight: .semibold))
            .labelStyle(.titleAndIcon)
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(kind == .accent ? Color.white : GlassColor.positive)
            .padding(.horizontal, 12)
            .frame(height: 28)
            .background {
                Capsule(style: .circular)
                    .fill(kind == .accent ? GlassColor.blue : GlassColor.positive.opacity(0.14))
                    .shadow(color: GlassColor.blue.opacity(kind == .accent ? 0.55 : 0), radius: 6)
            }
            .overlay {
                Capsule(style: .circular).strokeBorder(
                    kind == .accent ? Color.clear : GlassColor.positive.opacity(0.45), lineWidth: 1)
            }
    }
}
