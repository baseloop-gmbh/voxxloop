# Menu and settings: planned structure

What the menu bar menu and the settings window contain. M1 to M8 name the milestone of
the plan up to 0.9.0 that brought each item.

Nothing appears before it works: no empty tabs, no disabled "coming soon" items. While
only one settings pane exists, the window shows it without a tab bar.

## Design rules

- Follow the macOS Human Interface Guidelines: a `Settings` scene laid out like System Settings, a sidebar of pages on the left and the selected page on the right. The look is the app's own glass (issue #21, mockups in `docs/design/glass-ui`): a page is a `GlassForm` of `GlassSection`s, which take the same content as `Form` and `Section`. The controls in them stay the system's where they can (pickers, menus, the shortcut recorder), so keyboard and VoiceOver work as everywhere.
- The components of the glass look are in `Sources/Voxxloop/Glass`, its colours in `GlassColor`, each with a value for the light and the dark appearance. Blue marks what is on, in use or open. The main button of a group is white on dark glass and navy on white glass; there is one per group. With "Reduce transparency" on, the window, the sidebar and the overlay are solid.
- Only what is under way moves: the ring while the model loads, the bar while it is optimised, the light around the loop in the overlay. With "Reduce motion" on they stand still.
- A page with a list and a detail area (Modes, Quick Actions) uses one layout, `SettingsListDetail`: the list and its buttons are one glass card, the sections of the selected entry to its right. The selected row is a pill: white on dark glass, brand blue on white glass. A click and the arrow keys select. The first row of the list and the first row of the form stand on one line. The list is 200 points wide. It is not a second sidebar: no sidebar material, no divider to the detail area.
- The page title, the section headers and the text of the rows share one left edge.
- The settings window carries the brand quietly: the title bar is transparent and the window buttons stand in the sidebar, a capsule of brand-blue glass that floats in the window. It starts with the app icon, the name and the version and ends with a card for the speech model: its name, its state and a ring that shows ready, loading or downloading. Each page is a glass pill with an outline symbol; the selected page is a white pill with dark text and a blue symbol, in both appearances.
- Labels are short nouns ("Shortcut", "Language"). Explanations go into a section footer, one sentence, secondary color.
- Every setting that sends data to the Anthropic API has its one-sentence privacy note directly below it (SPEC section 5 and 7). Where text is processed is always named the same way: "On this Mac" (symbol `desktopcomputer`) or "Anthropic API" (symbol `cloud`).
- SF Symbols inside the menu. The menu bar icon is the voxxloop loop in brand blue: dimmed while the model loads, a progress ring while it downloads, pulsing with the voice while recording and breathing while transcribing. State shows there and in the glow along the bottom edge of the screen while a dictation runs.
- The brand name is always written lowercase: voxxloop.
- No confirmation dialogs except for deleting things (modes, quick actions, history, a downloaded model).
- The dictation's label is a capsule of blue glass (white glass in the light appearance) with the loop in a round orb on its left. While the app works, a light runs around the loop; after a failure the capsule is red with an exclamation mark in the orb. The overlay of a quick action is the same capsule, with glass buttons once there is something to click, and cards above it for the list of actions, the preview, the changes and the menu of Again. A card with a header has the orb, and the capsule under it has none. In the list the highlighted action is a pill as in the lists of the settings. After a dictation the same capsule has Undo, Correct and Changes; while a correction is recorded, Correct is brand blue. The most likely next button (Changes, Apply) is the main button; a brand-blue button shows that what it opened is on screen or that it listens. Removed words are orange and struck through, added words blue, in one text after a quick action. After a dictation that cleanup changed, the same capsule says so and offers Undo and Changes; the card above it shows what was said and the cleaned-up text in two columns, with the same marks (SPEC section 5). The overlay takes clicks but never keyboard focus (SPEC section 13).
- Opening Settings activates the app so the window comes to the front. Closing it hands focus back to the previously active app.

## Menu bar menu

```
Ready · Press ⌥Space to dictate              status, disabled         M1
Start Dictation                     ⌥Space                            M1
Write from Instruction              ⌥⇧Space   only while idle         M7
Insert Last Dictation               ⌃⌥V       disabled until one      M7
Show Changes of Last Dictation                disabled unless cleanup  #3
                                             changed the last one
Mode                                     ▸   Automatic (Email) ✓       M4
                                             Raw, Default, Agents & IDEs,
                                             Message, Email
────────────────────────────────────────
Recent                                   ▸   last 5 dictations,       M4, only if
                                             click copies              any are kept
────────────────────────────────────────
voxxloop may not insert text into other …    only while missing       M1
Allow in the Setup Guide…                    opens that page          #2
────────────────────────────────────────
Settings…                               ⌘,                            M1
About voxxloop                              standard About panel,    M1
                                             names the cleanup model  #7
Check for Updates…                          hidden until signed      M8
Quit voxxloop                          ⌘Q                            M1
```

While the speech model downloads or is optimised, the status line shows progress and
"Start Dictation" is hidden. The Mode submenu shows the mode that applies to the
frontmost app, and lets the user override it for the next dictation.

## Settings window

Every page has the same fixed size (`SettingsPage`, 666 × 574 points) under its title, so the
window does not change size when switching pages; longer pages scroll. The sidebar is 224 points
wide and stands 10 points from the edges of the window.

| Page | Symbol | Sections and items | Milestone |
|---|---|---|---|
| General | `slider.horizontal.3` | **Dictation:** shortcut recorder (M1), Globe key (fn) on/off in addition to the shortcut, with hints for Input Monitoring and the macOS 🌐 key setting (M2). Write-from-instruction shortcut, default ⌥⇧Space, and Insert Last Dictation, default ⌃⌥V (M7). Sound at start and stop on/off (M7). Tap and hold both work for either key, so there is no push-to-talk switch. **Speech:** language Automatic / Deutsch / English (M4), microphone (M6). **Startup:** open at login (M4) | M1 |
| Modes | `square.2.layers.3d` | List of modes on the left with add and delete under it, each with a symbol for where its text is processed (#7); detail on the right: name, apps as tags (picker of installed apps), insert by pasting or typing, cleanup on/off, cleaned up by (as in Cleanup settings, Claude, On this Mac, On this Mac basic) with the line "Processed" below it (#7), instructions, model for cleanup and the longest wait (#13), context use reference / instruction, writing model (M7), websites as tags (M7), output language (#14). In a mode that is cleaned up on this Mac the fields only Claude uses are not shown | M4, M5, #7 |
| Quick Actions | `bolt` | On top, across the page, the quick action key in a section of its own: its recorder, and under it a note on pressing it (default action) and holding it (list of actions). Below it, in the list on the left, the user's actions in the order of the action list, moved by dragging, the default marked with a star; under them the section Library with the shipped actions the user does not have, each with a plus button that adds it. Under the list: add (New Action, New Translation), delete, and a menu for Import… and Export…. Detail on the right: name with a note on running it by voice; whether it is the default action, or Make Default; a recorder for a shortcut of its own, output (replace selection, insert after selection, copy to clipboard), apply (directly, preview first), model; for a translation the first and the second language; the instruction with a note on where the selected text goes (the Anthropic API, or nowhere with the model on this Mac, then with its limit of 3,000 characters and a word on what it does less well) and, for an edited shipped action, Reset to Original. With the model on this Mac the menu for the model is disabled. A selected library action shows its name, output, apply and instruction read-only, and Add to My Actions | #14 |
| Vocabulary | `character.book.closed` | **Hints:** a tag per term, with a field after the last one that adds a term with Return or a comma, and a note that short lists work best. **Replacements:** a row of two fields each, heard → written | M4 |
| Cleanup | `text.badge.checkmark` | **Cleanup:** on/off, cleaned up by (Claude, On this Mac (Qwen3.5 4B), On this Mac, basic (Apple)), show changes after dictating on/off (#3), Local only on/off with a hint when no cleanup on this Mac is chosen (#7); the footer says what needs Claude (writing) and where quick actions run. **On this Mac:** the cleanup model with its size and Download / stop / Delete, a warning below 16 GB of memory, and the state of Apple Intelligence with a button to System Settings when it is switched off; the footer names the model, its source, its licence and our conversion (#7). **Claude:** API key (stored in the Keychain, shown masked, with a test button), model for cleanup and for writing, each a menu of the models the key can use with Other… for a model ID (#13), with the privacy note. **Context:** use selected text, always include the clipboard, each with its privacy note. The page scrolls | M3, M5, #7 |
| Speech Model | `waveform` | Four Whisper models (large-v3 turbo, its compressed version, small, base) with download size and a one-line trade-off; Download / Use / Delete, which one is in use, storage location with Show in Finder | M6 |
| History | `clock.arrow.circlepath` | Keep recent dictations on/off (off by default; off stops recording and keeps what is there), Keep app and window title on/off below it while the history is on (on by default), the kept dictations with date, mode, the model that cleaned up or wrote the text (#7), under these the app and window title, and a copy button (with cleanup: what was spoken and the cleaned-up text, and a button that shows the difference between them instead), a search field, a period menu (any time, today, last 7 or 30 days, or a date range picked in a popover) and a filter (all, cleaned up, per model and per mode, the last two under their headings), both of fixed width so the search field never moves; 100 at a time with Show More; Clear History. **Audio (#4):** Keep audio on/off (off by default), Delete automatically (never by default, or after a number of days), the number and size of the recordings with Delete Audio…, which opens a popover to pick them by age and mode. An entry with audio also shows its length and a play button; a menu on every entry has Transcribe Again and Process with Mode (with audio), Delete Audio and Delete Dictation…. A new text is shown in a card below the entry with Close, Copy and Replace. A dictation that failed says why in place of its text. | M4, #4 |
| MCP | `point.3.connected.trianglepath.dotted` | A section for each kind of data AI agents may get, then how they are connected (SPEC section 14). **History:** Let AI agents read the history on/off (off by default); while on, how many modes they can read with Choose…, which opens a popover with a check mark per mode, and a hint with Open History when the history is off; the footer says what they can do and that an agent in the cloud sends what it reads to its provider. **Connect:** Copy Command for Claude Code and Copy Configuration for other apps, and Open Website for the step-by-step guide (voxxloop.com/mcp, voxxloop.de/mcp) | After 0.12.1 |

Updates (automatic checks on/off) is in General, shown only in builds that can update (M8).

## Notes

Choosing a model in the Speech Model tab downloads it if needed and loads it in place of
the current one; only one model is kept in memory, and dictation waits while it loads.
The chosen model cannot be deleted.

There is no debug logging switch: the project rule is that transcript text
is never logged (CLAUDE.md), so there is nothing such a switch could turn on.
