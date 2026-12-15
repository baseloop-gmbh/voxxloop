import SwiftUI

/// Names the cleanup model, where it comes from, its licence and our conversion.
struct CleanupModelCredits: View {
    let model: CleanupModel

    var body: some View {
        Text(
            "\(model.name) by Alibaba Cloud (\(model.manifest.upstream.repository)), Apache 2.0 licence. Converted for this Mac by baseloop: \(link)"
        )
    }

    private var link: AttributedString {
        var text = AttributedString(model.repository)
        text.link = model.repositoryURL
        return text
    }
}
