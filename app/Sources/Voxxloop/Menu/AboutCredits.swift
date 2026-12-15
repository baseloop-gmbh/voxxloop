import AppKit

/// What the About panel says below the version: the cleanup model for this Mac, where
/// it comes from, its licence and our conversion of it.
@MainActor
enum AboutCredits {
    static var text: NSAttributedString {
        guard let model = CleanupModel.qwen else { return NSAttributedString() }
        let upstream = model.manifest.upstream.repository
        let sentence = String(
            localized:
                "\(model.name) by Alibaba Cloud (\(upstream)), Apache 2.0 licence. Converted for this Mac by baseloop: \(model.repository)"
        )
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let text = NSMutableAttributedString(
            string: sentence,
            attributes: [
                .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
                .foregroundColor: NSColor.secondaryLabelColor,
                .paragraphStyle: paragraph,
            ])
        link(upstream, to: model.upstreamURL, in: text)
        link(model.repository, to: model.repositoryURL, in: text)
        return text
    }

    private static func link(_ part: String, to url: URL?, in text: NSMutableAttributedString) {
        let range = (text.string as NSString).range(of: part, options: .backwards)
        guard let url, range.location != NSNotFound else { return }
        text.addAttribute(.link, value: url, range: range)
    }
}
