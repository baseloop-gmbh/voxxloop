import SwiftUI

/// The symbol, title and explanation at the top of a guide page.
struct StepHeader: View {
    let symbol: String
    let title: LocalizedStringKey
    let text: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 34, weight: .regular))
                .foregroundStyle(Color(nsColor: BrandColor.blue))
                .frame(height: 40)
            Text(title)
                .font(.title.weight(.semibold))
            Text(text)
                .font(.title3)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
