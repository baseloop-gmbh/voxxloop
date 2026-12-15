import SwiftUI

/// An app of a mode as a tag, with its icon and a button to take it out.
struct ModeAppTag: View {
    let app: InstalledApp
    let remove: () -> Void

    var body: some View {
        GlassTag(app.name, onRemove: remove) {
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 16, height: 16)
        }
        .opacity(app.isInstalled ? 1 : 0.55)
        .help(app.isInstalled ? Text(verbatim: app.name) : Text("Not installed"))
    }
}
