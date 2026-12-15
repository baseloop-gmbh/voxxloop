<p align="center">
  <img src="docs/images/voxxloop-icon.png" alt="voxxloop app icon: a light blue loop on a dark blue square" width="128" height="128">
</p>

<h1 align="center">voxxloop</h1>

<p align="center">Local dictation for macOS with per-app cleanup by Claude.</p>

<p align="center">
  <a href="https://github.com/baseloop-gmbh/voxxloop/releases/latest"><img alt="Latest version" src="https://img.shields.io/github/v/release/baseloop-gmbh/voxxloop?label=version&color=2e7aff"></a>
  <a href="#requirements"><img alt="macOS 14 or later, Apple Silicon" src="https://img.shields.io/badge/macOS-14%2B%20%7C%20Apple%20Silicon-2e7aff?logo=apple&logoColor=white"></a>
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-2e7aff"></a>
  <a href="https://github.com/baseloop-gmbh/voxxloop/actions/workflows/app.yml?query=branch%3Amain"><img alt="Build status of the app workflow on main" src="https://img.shields.io/github/actions/workflow/status/baseloop-gmbh/voxxloop/app.yml?branch=main&label=build"></a>
</p>

<p align="center">
  <a href="https://voxxloop.com">Website</a> ·
  <a href="https://voxxloop.de">Auf Deutsch</a> ·
  <a href="https://github.com/baseloop-gmbh/voxxloop/releases">Releases</a> ·
  <a href="ROADMAP.md">Roadmap</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

![voxxloop: the Settings window with the speech model and the cleanup on this Mac, and a dictation into a mail that is cleaned up and inserted](docs/design/glass-ui/readme-overview.gif)

Hold a key, speak, release. The text appears where your cursor is. Speech is
transcribed on your Mac. If you add an Anthropic API key, Claude tidies up the
transcript to fit the app you are in: a clear instruction in the terminal, a short
message in Teams, a proper email in Outlook.

Cleanup also works without a key and without a network: a model on the Mac itself
removes filler words and fixes punctuation, and runs quick actions on shorter texts. With
"Local only" switched on nothing you say or select ever leaves the Mac.

With an API key, voxxloop also reworks text that is already there. Select it in any app
and press ⌥A: a quick action corrects, translates, shortens or summarises it in place. You
can write your own actions.

> Status: beta. Details may still change before 1.0.

[`app/SPEC.md`](app/SPEC.md) describes how the app works.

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
works; it is loaded with the first dictation that uses it and let go after 15 minutes
without one.

## Install

```
brew install baseloop-gmbh/tap/voxxloop
```

Or download the DMG from [Releases](https://github.com/baseloop-gmbh/voxxloop/releases), open it
and drag voxxloop to Applications. The app is signed and notarized and updates itself.

On first start voxxloop asks for the microphone and for Accessibility (to insert text into
other apps) and downloads the speech model. Tap Fn to start and stop a dictation.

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
`make eval-cleanup` measures it on your own dictation history, on your Mac.

## Privacy

Audio is processed in memory and never stored or uploaded. With cleanup by Claude, the
transcript is sent to the Anthropic API, together with the selected text or the clipboard
if you let voxxloop use them. A quick action then sends the selected text and its instruction.
With cleanup on the Mac, transcript and selected text are processed there and go nowhere; with "Local
only" on, voxxloop never calls the API at all. There is no telemetry.

## Contributing

Bug reports, app compatibility reports and small fixes are very welcome. Please open an
issue before working on anything larger. See [`CONTRIBUTING.md`](CONTRIBUTING.md).

Security problems: please report them privately, see [`SECURITY.md`](SECURITY.md).

## License

MIT. See `LICENSE`.

Built by [baseloop](https://baseloop.de).
