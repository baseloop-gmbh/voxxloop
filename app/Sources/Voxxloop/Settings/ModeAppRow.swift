import SwiftUI

/// An app in a mode's list, with its icon and a button to take it out.
struct ModeAppRow: View {
    let app: InstalledApp
    let remove: () -> Void

    var body: some View {
        HStack {
            if let icon = app.icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 20, height: 20)
            } else {
                Image(systemName: "app.dashed")
                    .frame(width: 20, height: 20)
            }
            Text(app.name)
            Spacer()
            Button(action: remove) {
                Image(systemName: "minus.circle")
            }
            .buttonStyle(.borderless)
            .help("Remove")
        }
    }
}
