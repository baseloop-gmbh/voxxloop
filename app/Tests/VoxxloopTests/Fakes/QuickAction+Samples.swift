import Carbon.HIToolbox

@testable import Voxxloop

/// A small library for tests: four actions that are active from the start, the second
/// of them the default, and one more to add.
extension QuickAction {
    static let translate = QuickAction(
        id: "translate", name: "Translate", instruction: "Translate faithfully and idiomatically.",
        shortcut: .translateDefault, languages: ["de", "en"])
    static let fixSpelling = QuickAction(
        id: "fix-spelling", name: "Fix spelling and grammar",
        instruction: "Correct spelling, grammar and punctuation. Change nothing else.")
    static let shorten = QuickAction(id: "shorten", name: "Shorten", instruction: "Shorten the text to about half.")
    static let makeFormal = QuickAction(
        id: "make-formal", name: "Make formal", instruction: "Rewrite the text in a formal register.")
    static let summarise = QuickAction(
        id: "summarise", name: "Summarise", instruction: "Summarise the text in three bullet points.",
        output: .insertAfter)

    static let samples: [QuickAction] = [.translate, .fixSpelling, .shorten, .makeFormal]
}

extension ActionShortcut {
    static let translateDefault = ActionShortcut(keyCode: kVK_ANSI_T, modifiers: controlKey | optionKey)
}

extension ActionLibrary {
    static let sample = ActionLibrary(
        actions: QuickAction.samples + [.summarise], initial: QuickAction.samples.map(\.id),
        defaultID: QuickAction.fixSpelling.id, language: "en")
}
