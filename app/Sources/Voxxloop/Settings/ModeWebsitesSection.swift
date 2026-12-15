import SwiftUI

/// The websites a mode applies to in a browser, by host name.
struct ModeWebsitesSection: View {
    @Binding var websites: [String]
    @State private var draft = ""

    var body: some View {
        GlassSection {
            if !websites.isEmpty {
                FlowLayout {
                    ForEach(websites, id: \.self) { website in
                        GlassTag(website) {
                            websites.removeAll { $0 == website }
                        }
                    }
                }
                .glassRow()
            }
            HStack {
                TextField("Website", text: $draft, prompt: Text("Add a website, such as app.slack.com"))
                    .labelsHidden()
                    .textFieldStyle(.plain)
                    .onSubmit(add)
                Button("Add", action: add)
                    .disabled(WebsiteHost.normalized(draft) == nil)
            }
            .glassRow()
        } header: {
            Text("Websites")
        } footer: {
            Text(
                "In Safari, Chrome, Edge, Arc and Brave. Subdomains count too. A website added here leaves the mode it was in before."
            )
            .settingsFooter()
        }
    }

    private func add() {
        guard let host = WebsiteHost.normalized(draft) else { return }
        if !websites.contains(host) {
            websites.append(host)
        }
        draft = ""
    }
}
