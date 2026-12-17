<p align="center">
  <img src="docs/images/voxxloop-icon.png" alt="voxxloop app icon: a light blue loop on a dark blue square" width="128" height="128">
</p>

<h1 align="center">voxxloop</h1>

<p align="center">Local dictation for macOS with per-app cleanup, on your Mac or with Claude.</p>

<p align="center">
  <a href="https://github.com/baseloop-gmbh/voxxloop/releases/latest"><img alt="Latest version" src="https://img.shields.io/github/v/release/baseloop-gmbh/voxxloop?label=version&color=2e7aff"></a>
  <a href="#requirements"><img alt="macOS 14 or later, Apple Silicon" src="https://img.shields.io/badge/macOS-14%2B%20%7C%20Apple%20Silicon-2e7aff?logo=apple&logoColor=white"></a>
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-2e7aff"></a>
  <a href="https://github.com/baseloop-gmbh/voxxloop/actions/workflows/app.yml?query=branch%3Amain"><img alt="Build status of the app workflow on main" src="https://img.shields.io/github/actions/workflow/status/baseloop-gmbh/voxxloop/app.yml?branch=main&label=build"></a>
</p>

<p align="center">
  <a href="https://voxxloop.com">voxxloop.com</a> ·
  <a href="https://voxxloop.de">voxxloop.de</a> ·
  <a href="https://github.com/baseloop-gmbh/voxxloop/releases">Releases</a> ·
  <a href="ROADMAP.md">Roadmap</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

![voxxloop: a mail is dictated, corrected by voice and translated with a quick action; then Claude Code writes a log of the day from the dictations. Next to it the matching pages of the Settings window](docs/design/readme-gif/readme.gif)

Hold a key, speak, release. The text appears where your cursor is. Speech is
transcribed on your Mac. If you add an Anthropic API key, Claude tidies up the
transcript to fit the app you are in: a clear instruction in the terminal, a short
message in Teams, a proper email in Outlook.

Cleanup also works without a key and without a network, on the Mac itself: with Qwen3.5 4B,
downloaded once, which removes filler words, fixes punctuation and keeps your wording, or
with Apple's model on macOS 26 as a basic cleanup without a download. If a model on the
Mac returns another text than what you said, a translation for example, what you said is
inserted. A mode can name its own cleanup. With "Local only" switched on nothing you say
or select ever leaves the Mac.

voxxloop also reworks text that is already there. Select it in any app and press ⌥A: a
quick action corrects, translates, shortens or summarises it in place. You can write your
own actions. With an API key they run with Claude; with cleanup set to Qwen3.5 4B they run
on the Mac, on selections of up to 3,000 characters. There they translate and correct
well and reword less well than Claude.

> Status: beta. Details may still change before 1.0.

## Why another dictation app

- **Open source and free.** MIT-licensed, no account, no subscription.
- **Audio stays on your Mac.** Only text goes to the API, and only if you clean up or run quick actions with Claude. With cleanup on the Mac, the text stays there too.
- **Built for working with AI agents.** Dictated prompts keep file paths, identifiers and technical terms intact.
- **German, English and both mixed.**

## Requirements

- Apple Silicon Mac, macOS 14 or later
- About 1.6 GB of disk for the default speech model, downloaded on first start
- Optional: an Anthropic API key for cleanup with Claude, writing and the best quick actions (billed by Anthropic per use)
- Optional, for cleanup on the Mac: 16 GB of memory and 2.4 GB of disk for the cleanup model (Qwen3.5 4B, downloaded when you ask for it), or macOS 26 with Apple Intelligence for the basic cleanup without a download

While idle, voxxloop uses about 90 MB of memory (Activity Monitor, default speech model
loaded). The cleanup model takes about 2.4 GB more while it is loaded, and up to 3.4 GB while it
works. It is loaded when a dictation that uses it starts, and let go after 15 minutes
without one or when macOS runs short of memory. On a Mac with less than 16 GB, Settings
recommends the basic cleanup by Apple instead.

## Install

```
brew install baseloop-gmbh/tap/voxxloop
```

Or download the DMG from [Releases](https://github.com/baseloop-gmbh/voxxloop/releases), open it
and drag voxxloop to Applications. The app is signed and notarized and updates itself.

On first start voxxloop asks for the microphone and for access to other apps (to insert
text), downloads the speech model and lets you choose the cleanup: Claude with an API
key, the model on the Mac, the basic one by Apple where Apple Intelligence is ready, or
none. Tap Fn to start and stop a dictation.

On macOS 27.3 and later, access to other apps is called System & App Protection Override. Add
voxxloop there with + and click "Override System Protections"; the setup guide leads you
through it. With "Choose Apps" instead, voxxloop inserts only into the apps you add, and
leaves the text on the clipboard everywhere else. macOS shows an icon in the menu bar while
an app uses this access.

## Your dictations in Claude Code and other agents

With the history on, voxxloop can be an MCP server for agents on your Mac. Switch on "Let AI
agents read the history" in Settings > MCP and copy the command for Claude Code or the
configuration for another app. Then ask what you worked on last Tuesday, or use a ready-made
prompt such as `/mcp__voxxloop__daily-log`, `open-points` or
`vocabulary-suggestions`.

## Building from source

```
brew install xcodegen
xcodebuild -downloadComponent MetalToolchain   # once; MLX compiles Metal shaders
cd app
make build
make test
make run
```

Releases are built with `make release`, see [`app/docs/RELEASING.md`](app/docs/RELEASING.md).

The cleanup model for the Mac is Qwen3.5 4B by Alibaba Cloud (Apache 2.0), converted to
MLX by [`app/Tools/ModelConversion/convert-qwen35-4b.sh`](app/Tools/ModelConversion/convert-qwen35-4b.sh)
and published as [baseloop/voxxloop-qwen3.5-4b-mlx-4bit](https://huggingface.co/baseloop/voxxloop-qwen3.5-4b-mlx-4bit).
`make eval-cleanup` measures it on your Mac: on your own dictation history, with what
Claude made of each dictation as the reference, and on made-up cases for cleanup and quick
actions. See [`app/Tools/CleanupEval/README.md`](app/Tools/CleanupEval/README.md).

## Privacy

Audio is processed on your Mac and never uploaded. It is kept only if you switch that on in
Settings > History, to listen to a dictation or transcribe it again, and stays until you
delete it. With cleanup by Claude, the
transcript is sent to the Anthropic API, together with the selected text or the clipboard
if you let voxxloop use them. A quick action then sends the selected text and its instruction.
With cleanup on the Mac, the transcript is processed there and goes nowhere; selected text
and the clipboard are not used for it. A quick action on the Mac processes the selected
text there too. With "Local only" on, voxxloop never calls the API at all, whatever a mode
asks for, and writing is off. The history keeps which model cleaned up each dictation.
There is no telemetry.

AI agents on your Mac can read the history only if you allow it in Settings > MCP, where
you can also keep modes from them. voxxloop sends them nothing over the network, but an agent
in the cloud, such as Claude, sends what it reads to its provider.

## Contributing

Bug reports, app compatibility reports and small fixes are very welcome. Please open an
issue before working on anything larger. See [`CONTRIBUTING.md`](CONTRIBUTING.md).

Security problems: please report them privately, see [`SECURITY.md`](SECURITY.md).

## License

MIT. See `LICENSE`.

Built by [baseloop](https://baseloop.de).
