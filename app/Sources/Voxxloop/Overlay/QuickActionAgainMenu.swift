import SwiftUI

/// The menu of Again: the same action once more, or another action on the original text.
struct QuickActionAgainMenu: View {
    let actions: [QuickAction]
    var onAgain: () -> Void = {}
    var onRun: (QuickAction) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            row(Text("Again"), action: onAgain)
            Divider()
                .padding(.vertical, 4)
            Text("Run on the original")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
            ForEach(actions) { action in
                row(Text(verbatim: action.name)) { onRun(action) }
            }
        }
        .padding(5)
        .frame(width: 250)
        .overlaySurface(RoundedRectangle(cornerRadius: 12, style: .continuous), isCard: true)
    }

    private func row(_ title: Text, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            title
                .font(.system(size: 13))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(QuickActionMenuRowStyle())
    }
}
