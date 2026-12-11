# voiceloop

Local dictation for macOS with per-app cleanup by Claude.

Hold a key, speak, release. The text appears where your cursor is. Speech is
transcribed on your Mac. If you add an Anthropic API key, Claude tidies up the
transcript to fit the app you are in: a clear instruction in the terminal, a short
message in Teams, a proper email in Outlook.

> Status: in development. Nothing to install yet. See [`app/SPEC.md`](app/SPEC.md) for the plan.

## Why another dictation app

- **Open source and free.** MIT-licensed, no account, no subscription.
- **Audio stays on your Mac.** Only the transcribed text goes to the API, and only if you turn cleanup on.
- **Built for working with AI agents.** Dictated prompts keep file paths, identifiers and technical terms intact.
- **German, English and both mixed.**

## Requirements

- Apple Silicon Mac, macOS 14 or later
- Optional: an Anthropic API key for cleanup (billed by Anthropic per use)

## Building from source

```
brew install xcodegen
cd app
make build
make test
```

## Privacy

Audio is processed in memory and never stored or uploaded. With cleanup enabled,
the transcript text is sent to the Anthropic API. There is no telemetry.

## License

MIT. See `LICENSE`.

Built by [baseloop](https://baseloop.de).
