import SwiftUI

/// A hosting view whose buttons react to the first click, although its window is never
/// key.
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
