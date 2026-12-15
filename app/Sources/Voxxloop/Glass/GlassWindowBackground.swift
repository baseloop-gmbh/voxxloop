import SwiftUI

/// The background of a glass window: the blurred desktop under a tint, dark navy in the
/// dark appearance and white fading to a light blue in the light one. With "Reduce
/// transparency" switched on in macOS the tint is solid.
struct GlassWindowBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack {
            if !reduceTransparency {
                GlassBackdrop()
            }
            LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
                .opacity(reduceTransparency ? 1 : opacity)
        }
        .ignoresSafeArea()
    }

    private var opacity: Double { colorScheme == .dark ? 0.82 : 0.78 }

    private var colors: [Color] {
        colorScheme == .dark
            ? [Color(red: 0.03, green: 0.04, blue: 0.1), Color(red: 0.05, green: 0.09, blue: 0.25)]
            : [Color(red: 0.98, green: 0.99, blue: 1), Color(red: 0.86, green: 0.91, blue: 1)]
    }
}
