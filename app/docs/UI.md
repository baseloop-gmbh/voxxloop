# Menu and settings: planned structure

What the menu bar menu and the settings window contain. M1 to M8 name the milestone of
the plan up to 0.9.0 that brought each item.

Nothing appears before it works: no empty tabs, no disabled "coming soon" items. While
only one settings pane exists, the window shows it without a tab bar.

## Design rules

- Follow the macOS Human Interface Guidelines: a `Settings` scene laid out like System Settings, a sidebar of pages on the left and each page a grouped `Form` (`.formStyle(.grouped)`) on the right.
- A page with a list and a detail area (Modes, Quick Actions) uses one layout, `SettingsListDetail`: the list and its buttons are one box that looks like a section of the form and stands 20 points from the left, the top and the bottom of the page, the form of the selected entry to its right. The first row of the list and the first row of the form stand on one line. The list is 200 points wide. It is not a second sidebar: no sidebar material, no divider to the detail area.
- The page title, the section headers and the text of the rows share one left edge, 30 points from the sidebar.
- The settings window carries the brand quietly: the title bar is transparent and the sidebar runs to the top edge, starting with the app icon, the name, the version and the speech model status. Pages have plain symbols; the selected page is filled in brand blue with white text, and all controls use brand blue as their accent.
- Labels are short nouns ("Shortcut", "Language"). Explanations go into a section footer, one sentence, secondary color.
- Every setting that sends data to the Anthropic API has its one-sentence privacy note directly below it (SPEC section 5 and 7). Where text is processed is always named the same way: "On this Mac" (symbol `desktopcomputer`) or "Anthropic API" (symbol `cloud`).
- SF Symbols inside the menu. The menu bar icon is the voxxloop loop in brand blue: dimmed while the model loads, a progress ring while it downloads, pulsing with the voice while recording and breathing while transcribing. State shows there and in the glow along the bottom edge of the screen while a dictation runs.
- The brand name is always written lowercase: voxxloop.
- No confirmation dialogs except for deleting things (modes, quick actions, history, a downloaded model).
- The overlay of a quick action is the dictation's label grown: the same capsule, with small rounded buttons once there is something to click, and cards of the same material above it for the list of actions, the preview, the changes and the menu of Again. In the list the highlighted action is filled in brand blue, as the selected page in the settings is. A filled brand-blue button is the main choice or shows that what it opened is on screen. Removed words are orange and struck through, added words blue. After a dictation that cleanup changed, the same capsule says so and offers Undo and Changes; the card above it shows what was said and the cleaned-up text in two columns, with the same marks (SPEC section 5). The overlay takes clicks but never keyboard focus (SPEC section 13).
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
⚠ Accessibility access is needed …           only while missing       M1
Allow Accessibility Access…                                           M1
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

Every page has the same fixed size (`SettingsPage`, 680 × 560 points) under its title, so the
window does not change size when switching pages; longer pages scroll. The sidebar is 220 points wide.

| Page | Symbol | Sections and items | Milestone |
|---|---|---|---|
| General | `gearshape.fill` | **Dictation:** shortcut recorder (M1), Globe key (fn) on/off in addition to the shortcut, with hints for Input Monitoring and the macOS 🌐 key setting (M2). Write-from-instruction shortcut, default ⌥⇧Space, and Insert Last Dictation, default ⌃⌥V (M7). Sound at start and stop on/off (M7). Tap and hold both work for either key, so there is no push-to-talk switch. **Speech:** language Automatic / Deutsch / English (M4), microphone (M6). **Startup:** open at login (M4) | M1 |
| Modes | `rectangle.stack.fill` | List of modes on the left with add and delete under it, each with a symbol for where its text is processed (#7); detail on the right: name, apps (picker of installed apps), insert by pasting or typing, cleanup on/off, cleaned up by (as in Cleanup settings, Claude, On this Mac, On this Mac basic) with the line "Processed" below it (#7), instructions, context use reference / instruction, writing model (M7), websites (M7), output language (#14). In a mode that is cleaned up on this Mac the fields only Claude uses are not shown | M4, M5, #7 |
| Quick Actions | `bolt.fill` | On top, across the page, the quick action key in a box like a form section: its recorder, and under the box a note on pressing it (default action) and holding it (list of actions). Below it, in the list on the left, the user's actions in the order of the action list, moved by dragging, the default marked with a star; under them the section Library with the shipped actions the user does not have, each with a plus button that adds it. Under the list: add (New Action, New Translation), delete, and a menu for Import… and Export…. Detail on the right: name with a note on running it by voice; whether it is the default action, or Make Default; a recorder for a shortcut of its own, output (replace selection, insert after selection, copy to clipboard), apply (directly, preview first), model; for a translation the first and the second language; the instruction with a note on where the selected text goes (the Anthropic API, or nowhere with the model on this Mac, then with its limit of 3,000 characters and a word on what it does less well) and, for an edited shipped action, Reset to Original. With the model on this Mac the field for the model is disabled. A selected library action shows its name, output, apply and instruction read-only, and Add to My Actions | #14 |
| Vocabulary | `character.book.closed.fill` | **Hints:** one term per line, with a note that short lists work best. **Replacements:** two-column table, spoken form → written form | M4 |
| Cleanup | `text.badge.checkmark` | **Cleanup:** on/off, cleaned up by (Claude, On this Mac (Qwen3.5 4B), On this Mac, basic (Apple)), show changes after dictating on/off (#3), Local only on/off with a hint when no cleanup on this Mac is chosen (#7); the footer says what needs Claude (writing) and where quick actions run. **On this Mac:** the cleanup model with its size and Download / stop / Delete, a warning below 16 GB of memory, and the state of Apple Intelligence with a button to System Settings when it is switched off; the footer names the model, its source, its licence and our conversion (#7). **Claude:** API key (stored in the Keychain, shown masked, with a test button), model ID for cleanup and for writing (M7), with the privacy note. **Context:** use selected text, always include the clipboard, each with its privacy note. The page scrolls | M3, M5, #7 |
| Speech Model | `waveform` | Four Whisper models (large-v3 turbo, its compressed version, small, base) with download size and a one-line trade-off; Download / Use / Delete, which one is in use, storage location with Show in Finder | M6 |
| History | `clock.arrow.circlepath` | Keep recent dictations on/off (off by default; off stops recording and keeps what is there), the kept dictations with date, mode, the model that cleaned up or wrote the text (#7) and a copy button (with cleanup: what was spoken and the cleaned-up text, and a button that shows the difference between them instead), a search field, a period menu (any time, today, last 7 or 30 days, or a date range picked in a popover) and a filter (all, cleaned up, per model and per mode, the last two under their headings), both of fixed width so the search field never moves; 100 at a time with Show More; Clear History | M4 |

Updates (automatic checks on/off) is in General, shown only in builds that can update (M8).

## Notes

Choosing a model in the Speech Model tab downloads it if needed and loads it in place of
the current one; only one model is kept in memory, and dictation waits while it loads.
The chosen model cannot be deleted.

There is no debug logging switch: the project rule is that transcript text
is never logged (CLAUDE.md), so there is nothing such a switch could turn on.
