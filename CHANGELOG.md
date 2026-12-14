# Changelog

User-facing changes per version. Planned work is in [ROADMAP.md](ROADMAP.md).

## Unreleased

- Cleanup shows what it did and can be taken back: after a dictation that Claude cleaned
  up, the overlay says "Cleaned up" and shows what you said next to the cleaned-up text,
  with the words taken out and put in marked. Undo (⌃⌥Z) puts what you said in place of
  the cleaned-up text, in a terminal too; Redo brings the cleaned-up text back. Changes
  (⌃⌥D) closes and opens the comparison; Settings > Claude has a switch for showing it by
  itself. The menu has Show Changes of Last Dictation, and an entry in the history can
  show the difference too. When cleanup found nothing to change, the overlay says so.
- Changes after a quick action shows the text before and after next to each other, like
  the comparison after a dictation.
- When Claude's cleanup comes back much longer than what you said and is discarded, the
  overlay now says that the text is unedited.
- Cleanup is told never to drop a negation ("not", "nicht", "kein").
- In German the feature is called Quick Actions too, instead of Schnellaktionen.
- Settings: empty shortcut fields show their whole German placeholder, “Kurzbefehl
  aufnehmen”, instead of cutting it short.

## 0.10.0 (2026-12-14)

- Quick actions: select text in any app and press the quick action key (⌥A) to rework it
  in place. Press and let go runs the default action, Fix spelling and grammar. Hold the
  key for a moment to open the list of actions; it stays open, and ↑ ↓ with Return or a
  digit picks another action. Seven actions are active from the start, among them Translate
  (also on ⌃⌥T, between two languages you choose), Shorten, Summarise and Agent prompt;
  seven more wait in the library in Settings > Quick Actions. There you also write your own
  actions, drag them into order, choose the default, give an action a shortcut of its own,
  and export and import actions. After an action the overlay offers Undo, Again and
  Changes. With Preview first the result is shown before anything changes, can be refined
  by voice and is kept in versions. With text selected, saying an action's name during a
  dictation runs it too. Actions work on any text you can select, also on a web page: there
  the result is shown or copied instead of inserted.
- Modes have an output language: Claude writes the text in it, whatever language you speak.
- Dictation no longer loses the end of the last word: the recording goes on for a moment
  after the stop key, until the audio up to the key press has arrived. Cleanup is told to
  keep the last sentence even when it is short or trails off.
- Settings: the list in Modes is a box in line with the sections next to it and no longer
  looks like a second sidebar. Quick Actions uses the same layout.

## 0.9.1 (2026-12-13)

- German words that continue a sentence are now lowercased on every Mac. voxxloop asks macOS
  for the German and English word classes at launch if they are missing.
- Dictation into the new Microsoft Teams app is inserted again instead of ending up on the
  clipboard.

## 0.9.0 (2026-12-12)

First public beta.
