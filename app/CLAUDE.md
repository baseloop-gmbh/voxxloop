# voiceloop

macOS menu bar dictation app. Local speech-to-text, optional cleanup by Claude,
inserts text into the frontmost app. Full specification: `SPEC.md`. Read it before
making architectural decisions.

## Commands

```
make gen      # regenerate the Xcode project from project.yml (XcodeGen)
make build    # debug build via xcodebuild
make test     # unit tests
make run      # build and launch
make lint     # swift-format lint
```

Never edit `*.xcodeproj` by hand. Change `project.yml` and run `make gen`.

## The one scenario that must always work

Paste an error into the Claude Code prompt in Ghostty, tap Fn, speak, tap Fn: the spoken
text appears after the pasted text and nothing is submitted. Check this by hand after any
change to hotkeys, recording or insertion.

## Rules

- Work milestone by milestone as listed in `SPEC.md` section 10. Do not start a later milestone before the current one builds, passes tests and is committed.
- Before using any third-party or Apple API, check its current documentation. Do not rely on remembered signatures for WhisperKit, Sparkle, event taps or the Anthropic API.
- Do not copy code from other dictation apps. Several are GPL-licensed and this project is MIT. Reading them to understand an approach is fine, reusing their code is not.
- Keep the pipeline units (`AudioRecorder`, `Transcriber`, `ContextCapture`, `Polisher`, `TextInserter`, `ModeResolver`) behind protocols with fakes for tests. Only `DictationController` knows the whole pipeline.
- No new dependency without a reason written in the commit message. Current allowed set: WhisperKit, a hotkey library, Sparkle.
- Never log transcript text, captured context (selection, clipboard) or the API key. Log states and timings.
- The API key lives in the Keychain only.
- The model ID for cleanup comes from settings. No hardcoded model IDs outside the settings default.
- Swift 6 strict concurrency. UI on the main actor, audio and inference off it.
- The overlay window must never become key or activate the app. If focus moves away from the target app, insertion breaks.

## Things that cannot be verified from the command line

Microphone capture, global hotkeys, the overlay and insertion into other apps need
a human at the machine. When a change touches them:

1. Build and run the unit tests.
2. State exactly what to try by hand and what the expected result is.
3. Do not report the change as working until the user has confirmed it.

## Conventions

- One type per file, file named after the type.
- Errors are typed enums per component, surfaced to the user as one short sentence.
- User-facing strings go through the string catalog, English and German from the start.
- Commit messages: imperative, one line, optional body explaining why.
