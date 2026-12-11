# Menu and settings: planned structure

What the menu bar menu and the settings window will contain once all milestones in
`SPEC.md` section 10 are done. Each item names the milestone that brings it.

Nothing appears before it works: no empty tabs, no disabled "coming soon" items. While
only one settings pane exists, the window shows it without a tab bar.

## Design rules

- Follow the macOS Human Interface Guidelines: a `Settings` scene with toolbar tabs, each tab a grouped `Form` (`.formStyle(.grouped)`), the same look as System Settings.
- Labels are short nouns ("Shortcut", "Language"). Explanations go into a section footer, one sentence, secondary color.
- Every setting that sends data to the Anthropic API has its one-sentence privacy note directly below it (SPEC section 5 and 7).
- SF Symbols inside the menu. The menu bar icon is the voiceloop loop in brand blue: dimmed while the model loads, a progress ring while it downloads, pulsing with the voice while recording and breathing while transcribing. State shows there and in the glow along the bottom edge of the screen while a dictation runs.
- The brand name is always written lowercase: voiceloop.
- No confirmation dialogs except for deleting things (modes, history, a downloaded model).
- Opening Settings activates the app so the window comes to the front. Closing it hands focus back to the previously active app.

## Menu bar menu

```
Ready · Press ⌥Space to dictate              status, disabled         M1
Start Dictation                     ⌥Space                            M1
Mode                                     ▸   Automatic (Email) ✓       M4
                                             Raw, Default, Agent prompt,
                                             Message, Email
────────────────────────────────────────
Recent                                   ▸   last 5 dictations,       M4, only if
                                             click copies              history is on
────────────────────────────────────────
⚠ Accessibility access is needed …           only while missing       M1
Allow Accessibility Access…                                           M1
────────────────────────────────────────
Settings…                               ⌘,                            M1
About voiceloop                              standard About panel     M1
Check for Updates…                                                    M7
Quit voiceloop                          ⌘Q                            M1
```

While the speech model downloads or is optimised, the status line shows progress and
"Start Dictation" is hidden. The Mode submenu shows the mode that applies to the
frontmost app, and lets the user override it for the next dictation.

## Settings window

| Tab | Symbol | Sections and items | Milestone |
|---|---|---|---|
| General | `gearshape` | **Dictation:** shortcut recorder (M1), Globe key (fn) on/off in addition to the shortcut, with hints for Input Monitoring and the macOS 🌐 key setting (M2). Tap and hold both work for either key, so there is no push-to-talk switch. **Speech:** language Automatic / Deutsch / English (M4), microphone (M6). **Startup:** open at login (M4) | M1 |
| Modes | `rectangle.stack` | List of modes on the left, detail on the right: name, apps (picker of installed apps), cleanup on/off, instructions, context use reference / instruction | M4, M5 |
| Vocabulary | `character.book.closed` | **Hints:** list of terms, with a note that short lists work best. **Replacements:** two-column table, spoken form → written form | M4 |
| Claude | `text.badge.checkmark` | **Cleanup:** on/off with privacy note, API key (stored in the Keychain, shown masked, with a test button), model ID. **Context:** use selected text, always include the clipboard, each with its privacy note | M3, M5 |
| Speech Model | `waveform` | Installed and available models with size and status, download / delete, which one is active, storage location | M6 |
| Privacy | `hand.raised` | Dictation history on/off and Clear History. Debug logging (logs transcript text) on/off, off by default | M4 |

Updates (automatic checks on/off) go into General once Sparkle arrives in M7.

## Until the tabs exist

Until M4 there is one pane, laid out like the future General tab:

- **Dictation:** Shortcut, Globe key (fn), and a hint row with a button when Input Monitoring is missing or the 🌐 key also has a macOS action
- **Cleanup (M3):** Clean up with Claude, API key (entered once, then shown masked with Remove), model ID with the default as placeholder, Test button with the result in the row, and the note that the transcript goes to the Anthropic API
- **Speech model:** model name and status, with the note that audio stays on the Mac
