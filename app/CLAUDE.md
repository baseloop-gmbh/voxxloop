# voxxloop

macOS menu bar dictation app. Local speech-to-text, optional cleanup by Claude
or a model on the Mac, inserts text into the frontmost app. Full specification:
`SPEC.md`. Read it before making architectural decisions.

## Commands

```
make gen      # regenerate the Xcode project from project.yml (XcodeGen)
make build    # debug build via xcodebuild
make test     # unit tests
make run      # build and launch from the build folder
make install  # build, replace /Applications/voxxloop.app with it and launch
make lint     # swift-format lint
make eval-cleanup  # cleanup and quick actions on this Mac over the local history and made-up cases (Tools/CleanupEval)
```

Never edit `*.xcodeproj` by hand. Change `project.yml` and run `make gen`.

## Rules

- Planned work is in `ROADMAP.md` in the repository root, one GitHub issue per feature. Work on one issue at a time per branch or worktree; commits reference it (`Closes #N` when it is done).
- `main` is always releasable. Push only what builds, passes `make test` and `make lint`, and, for changes to hotkeys, recording, the overlay or insertion, has been tried by hand where the change shows (`docs/TESTING.md` has the cases). Unfinished features stay on their branch.
- Pushing to `main` is not a release. Releases bundle what has collected on `main` and are made deliberately (`docs/RELEASING.md`): fixes soon as a patch version, features batched into the next minor version.
- Every user-facing change adds a line under "Unreleased" in `CHANGELOG.md` in the same commit.
- A feature that changes how the app works updates the matching section of `SPEC.md` in the same change.
- Before using any third-party or Apple API, check its current documentation. Do not rely on remembered signatures for WhisperKit, Sparkle, event taps or the Anthropic API.
- Do not copy code from other dictation apps. Several are GPL-licensed and this project is MIT. Reading them to understand an approach is fine, reusing their code is not.
- Keep the pipeline units (`AudioRecorder`, `Transcriber`, `ContextCapture`, `Polisher`, `TextInserter`, `ModeResolver`) behind protocols with fakes for tests. Only `DictationController` knows the whole pipeline.
- Cleanup backends sit behind `PolisherRouter`. Only the router decides whether a request may reach the API; with "Local only" on, none does. For a dictation, a backend on this Mac never gets selection or clipboard; a quick action there gets the selected text and nothing leaves the Mac.
- No new dependency without a reason written in the commit message. Current allowed set: WhisperKit, a hotkey library, Sparkle, mlx-swift-lm (with what it brings: mlx-swift, swift-numerics, swift-syntax).
- Never log transcript text, captured context (selection, clipboard) or the API key. Log states and timings.
- The API key lives in the Keychain only.
- The model ID for cleanup comes from settings. No hardcoded model IDs outside the settings default. The model on this Mac is pinned in `CleanupModel` with the manifest in `Resources/cleanup-model.json`; a new one needs a new conversion (`Tools/ModelConversion`) and `make eval-cleanup`.
- Swift 6 strict concurrency. UI on the main actor, audio and inference off it.
- The overlay window must never become key or activate the app. If focus moves away from the target app, insertion breaks.

## Things that cannot be verified from the command line

Microphone capture, global hotkeys, the overlay and insertion into other apps need
a human at the machine. When a change touches them:

1. Build and run the unit tests.
2. Run `make install`, so the user can test right away in the app they always use, with
   the same path and signature and so the same permissions.
3. State exactly what to try by hand and what the expected result is.
4. Do not report the change as working until the user has confirmed it.

## Conventions

- One type per file, file named after the type.
- Errors are typed enums per component, surfaced to the user as one short sentence.
- User-facing strings go through the string catalog, English and German from the start.
- Commit messages: imperative, one line, optional body explaining why.
