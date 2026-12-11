import SwiftUI

/// A guide page that asks for one permission: what it is for, the button to grant it,
/// and a confirmation once it is on.
struct StepPage<Actions: View>: View {
    let symbol: String
    let title: LocalizedStringKey
    let text: LocalizedStringKey
    let isDone: Bool
    let doneText: LocalizedStringKey
    @ViewBuilder let actions: () -> Actions

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            StepHeader(symbol: symbol, title: title, text: text)
            if isDone {
                Label(doneText, systemImage: "checkmark.circle.fill")
                    .symbolRenderingMode(.multicolor)
                    .font(.title3)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    actions()
                }
            }
        }
    }
}
