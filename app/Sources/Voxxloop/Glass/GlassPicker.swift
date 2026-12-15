import SwiftUI

/// A choice as one row of a glass section: the label on the left, a pop-up pill on the
/// right.
struct GlassPicker<Selection: Hashable, Options: View>: View {
    private let title: LocalizedStringKey
    @Binding private var selection: Selection
    private let options: Options

    init(_ title: LocalizedStringKey, selection: Binding<Selection>, @ViewBuilder options: () -> Options) {
        self.title = title
        _selection = selection
        self.options = options()
    }

    var body: some View {
        LabeledContent(title) {
            Picker(title, selection: $selection) {
                options
            }
            .glassPopUp()
        }
    }
}
