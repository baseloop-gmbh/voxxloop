import KeyboardShortcuts
import SwiftUI

/// The shortcut recorder of KeyboardShortcuts at a width that fits its placeholder in
/// every language. The library's recorder is 130 points wide whatever it is offered,
/// which cuts the German "Kurzbefehl aufnehmen" short; its class is final and the width
/// private, so this wraps the same field and gives SwiftUI another size.
struct ShortcutRecorder: NSViewRepresentable {
    /// "Kurzbefehl aufnehmen" is 137 points wide, and the field keeps about 22 points
    /// free on either side for its buttons.
    static let width: CGFloat = 190

    private enum Source {
        case name(KeyboardShortcuts.Name)
        case binding(Binding<KeyboardShortcuts.Shortcut?>)
    }

    private let source: Source
    private let onChange: ((KeyboardShortcuts.Shortcut?) -> Void)?
    private var validate: ((KeyboardShortcuts.Shortcut) -> KeyboardShortcuts.ValidationResult)?

    /// Stores the shortcut under its name, as `KeyboardShortcuts.Recorder(for:)` does.
    init(for name: KeyboardShortcuts.Name, onChange: ((KeyboardShortcuts.Shortcut?) -> Void)? = nil) {
        source = .name(name)
        self.onChange = onChange
    }

    /// Reads and writes the shortcut through the binding, without registering it.
    init(shortcut: Binding<KeyboardShortcuts.Shortcut?>) {
        source = .binding(shortcut)
        onChange = nil
    }

    /// Checks a shortcut before it is saved, as `Recorder.shortcutValidation` does.
    func shortcutValidation(
        _ validate: @escaping (KeyboardShortcuts.Shortcut) -> KeyboardShortcuts.ValidationResult
    ) -> Self {
        var copy = self
        copy.validate = validate
        return copy
    }

    final class Coordinator {
        var binding: Binding<KeyboardShortcuts.Shortcut?>?
        var onChange: ((KeyboardShortcuts.Shortcut?) -> Void)?

        func handle(_ shortcut: KeyboardShortcuts.Shortcut?) {
            binding?.wrappedValue = shortcut
            onChange?(shortcut)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> KeyboardShortcuts.RecorderCocoa {
        let coordinator = context.coordinator
        coordinator.onChange = onChange
        let recorder: KeyboardShortcuts.RecorderCocoa
        switch source {
        case .name(let name):
            recorder = .init(for: name) { coordinator.handle($0) }
        case .binding(let binding):
            coordinator.binding = binding
            recorder = .init(shortcut: binding.wrappedValue) { coordinator.handle($0) }
        }
        recorder.validateShortcut = validate
        return recorder
    }

    func updateNSView(_ recorder: KeyboardShortcuts.RecorderCocoa, context: Context) {
        context.coordinator.onChange = onChange
        recorder.validateShortcut = validate
        switch source {
        case .name(let name):
            recorder.shortcutName = name
        case .binding(let binding):
            context.coordinator.binding = binding
            if recorder.shortcut != binding.wrappedValue {
                recorder.shortcut = binding.wrappedValue
            }
        }
    }

    func sizeThatFits(
        _ proposal: ProposedViewSize, nsView recorder: KeyboardShortcuts.RecorderCocoa, context: Context
    ) -> CGSize? {
        CGSize(width: Self.width, height: recorder.intrinsicContentSize.height)
    }
}
