import SwiftUI

/// An app in a mode's list, with its icon and a button to take it out.
struct ModeAppRow: View {
    let app: InstalledApp
    let remove: () -> Void

    var body: some View {
        HStack {
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 20, height: 20)
                .opacity(app.isInstalled ? 1 : 0.5)
            Text(verbatim: app.name)
                .foregroundStyle(app.isInstalled ? .primary : .secondary)
            if !app.isInstalled {
                Text("Not installed")
                    .font(.callout)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            Button(action: remove) {
                Image(systemName: "minus.circle")
            }
            .buttonStyle(.borderless)
            .help("Remove")
        }
    }
}
