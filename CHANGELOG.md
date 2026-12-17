# Changelog

User-facing changes per version. Planned work is in [ROADMAP.md](ROADMAP.md).

## Unreleased

## 0.13.0 (2026-12-17)

Claude and other AI agents on your Mac can read your dictations, if you let them, and the
history says where each one went.

- Cleanup no longer puts a line such as "Here is the cleaned text:" above a dictation, which
  happened mostly in the Terminal and Agents & IDEs modes. A dictated request to write an
  email stays a request more reliably.
- The history names the app and the window title of every new dictation, so you can tell later
  which project or document it was for. Search finds both. "Keep app and window title" in
  Settings > History switches it off. Like the rest of the history, it stays on this Mac.
- AI agents on this Mac can read the history, if you let them: switch it on in Settings > MCP
  and connect Claude Code, Claude Desktop or another app that supports MCP. They can list and
  search your dictations, for example for a log of your day or your open points, but not
  change them, and they get no audio. Modes can be kept from them. It is off by default: an
  agent in the cloud sends what it reads to its provider.

## 0.12.1 (2026-12-17)

Support for macOS 27.3, which changed how an app is allowed to control other apps. A copy
that was allowed before the update of macOS keeps its access.

- Setup on macOS 27.3: macOS no longer shows a prompt for controlling other apps, so the
  button in the setup guide did nothing. It now opens the right page in System Settings,
  and the guide shows both ways macOS offers, for every app or only for chosen ones, and
  which warnings to expect.
- Inserting now also works with "Choose Apps" in System Settings, for the apps you chose.
- With "Choose Apps", a dictation into an app you did not choose is no longer lost: the
  text is left on the clipboard and voxxloop says why.
- With "Choose Apps", the fn key needs Input Monitoring as well. Settings and the last page
  of the setup guide say so and offer it, and the guide names the key that works.
- Settings > General shows whether voxxloop may insert into all apps, only into chosen ones
  or into none, with a button to the page in System Settings.
- A quick action in an app voxxloop may not read says so, instead of asking you to select
  some text.
- The corners of the sidebar in Settings follow those of the window.

## 0.12.0 (2026-12-16)

- Correct a dictation by voice: while the capsule is there after a dictation, press ⌥C or
  click Correct and say what should be different, such as "Tuesday, not Monday" or "make it
  shorter". The corrected text takes the place of the inserted one; Undo goes back one
  version at a time. It needs Claude, and is also offered in modes without cleanup, where a
  small capsule now appears after a dictation. It sends the text to the Anthropic API only
  when you use it.
- The history now holds the text that is in the app in the end, also after Undo.
- Audio in the history: switch on Keep audio in Settings > History, and the recording of
  every dictation is kept on this Mac, in lossless quality at about 0.8 MB per minute. Play
  it, transcribe it again, or process it with another mode; the new text is shown first and
  replaces the old one only if you say so. It is off by default; the setup guide has a new
  page for it, and voxxloop mentions it once when a dictation is lost without it.
- With audio kept, a dictation that failed is no longer lost: it is in the history and can
  be transcribed again, also when voxxloop quit in the middle of it.
- Kept audio stays until you delete it: for one dictation, by age and mode with Delete
  Audio…, or automatically after a number of days you choose. The texts stay. With less
  than 5 GB of free disk space no new audio is kept, and voxxloop says so.
- A single dictation can be deleted from the history.
- Choose Claude models from a menu instead of typing their ID: it lists the models your API
  key can use, and "Other…" still takes any ID. For cleanup it offers the models that can
  answer without thinking first; replies and rewrites ("Model for writing" until now) have
  them all. A mode can have its own model for cleanup too, and can give it more time than
  4 seconds (Settings > Modes).
- If a chosen model no longer exists, the default model cleans up instead and voxxloop says
  so once.
- Cleanup with Claude Sonnet 5.5 no longer thinks before it writes, and requests to models
  without effort levels, such as Claude Haiku 4.5, leave that setting out.

## 0.11.0 (2026-12-15)

- Cleanup on the Mac itself, without an API key: Settings > Cleanup (the former Claude
  page) has "Cleaned up by" with Claude, On this Mac (Qwen3.5 4B) and On this Mac, basic
  (Apple). The Qwen model is downloaded once (2.4 GB, for Macs with 16 GB of memory) and
  keeps your wording; Apple's model needs macOS 26 with Apple Intelligence and no
  download. Nothing you say leaves the Mac with either. A mode can name its own cleanup,
  and the list of modes shows where each mode's text is processed. Writing and replies
  still need Claude. When the model on the Mac returns another text than
  what you said, a translation for example, what you said is inserted and the overlay
  says so.
- Quick actions on the Mac: with cleanup set to Qwen3.5 4B, quick actions run there too,
  on selections of up to 3,000 characters, and the capsule says "On this Mac". It
  translates and corrects well and rewords less well than Claude; a correction by voice
  stays with Claude.
- "Local only" in Settings > Cleanup: while it is on, nothing is ever sent to the
  Anthropic API, whatever a mode asks for. Writing is off and says so; quick actions run
  with the model on the Mac.
- The history names the model that cleaned up each dictation and can be filtered by it.
- The setup guide offers the choice of cleanup: Claude with an API key, on this Mac, the
  basic one where Apple Intelligence is ready, or none.
- With cleanup on this Mac, a vocabulary term the speech model misheard is written as in
  your vocabulary before the text is cleaned up.
- Cleanup shows what it did and can be taken back: after a dictation that Claude cleaned
  up, the overlay says "Cleaned up" and shows what you said next to the cleaned-up text,
  with the words taken out and put in marked. Undo (⌃⌥Z) puts what you said in place of
  the cleaned-up text, in a terminal too; Redo brings the cleaned-up text back. Changes
  (⌃⌥D) closes and opens the comparison; Settings > Cleanup has a switch for showing it by
  itself. The menu has Show Changes of Last Dictation, and an entry in the history can
  show the difference too. When cleanup found nothing to change, the overlay says so.
- New look: the settings window and the overlay are made of glass in the brand blue, in
  the light and the dark appearance. The sidebar floats in the window and shows at its
  bottom whether the speech model is ready. In the overlay a light runs around the loop
  while the app works, and the capsule turns red when something failed. With "Reduce
  transparency" on in macOS the layers are solid.
- Vocabulary hints are tags: type a word and press Return to add it, click its x to
  remove it. The apps and websites of a mode are tags too.
- Changes after a quick action shows one text with the words taken out struck through and
  the words put in marked. A translation shows the text before and after next to each
  other.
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
