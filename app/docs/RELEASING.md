# Releasing voxxloop

`make release VERSION=x.y.z` builds a signed and notarized DMG, the Sparkle appcast and
the Homebrew cask in `build/release/`. It publishes nothing. The commands to publish are
printed at the end.

## One-time setup on the release Mac

All of this stays on the Mac. Nothing below goes into the repository.

### 0. Metal Toolchain

MLX, which runs the cleanup model, compiles Metal shaders. Xcode does not bring the
compiler for them by itself:

```
xcodebuild -downloadComponent MetalToolchain
```

### 1. Developer ID certificate

Needs the Apple Developer Program membership of baseloop GmbH.

1. Xcode > Settings > Accounts: add the Apple Account that is in the baseloop GmbH team.
2. Select the team, Manage Certificates…, + > **Developer ID Application**.
3. Check: `security find-identity -v -p codesigning` lists
   `Developer ID Application: baseloop GmbH (TEAMID)`.
4. Put the team ID into `app/Local.mk`:

   ```
   RELEASE_TEAM_ID := TEAMID
   ```

Changing the team later resets every user's Microphone and Accessibility grants and makes
the saved API key unreadable, so the first public release must already use this team.

### 2. Notarization credentials

Create an app-specific password at account.apple.com (Sign-In and Security > App-Specific
Passwords), then:

```
xcrun notarytool store-credentials voxxloop-notary --apple-id <apple-account> --team-id TEAMID
```

It asks for the password and keeps it in the Keychain.

### 3. Sparkle signing key

Once, and only once. A second key would lock every installed copy out of updates.

```
app/build/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys
```

It keeps the private key in the login Keychain and prints the public key. Put the public
key into `app/project.yml` as `SPARKLE_PUBLIC_KEY` and commit it; that turns the updater
on. Back up the private key somewhere safe outside the repository:

```
generate_keys -x voxxloop-sparkle-private-key   # store in the password manager, then delete the file
```

### 4. Homebrew tap

Create the public repository `baseloop-gmbh/homebrew-tap` with a `Casks/` folder. Users then
install with `brew install baseloop-gmbh/tap/voxxloop`.

## Every release

1. In `CHANGELOG.md`, turn "Unreleased" into `## x.y.z (YYYY-MM-DD)` and start a new,
   empty "Unreleased" section above it. Commit everything; the build number is the commit
   count, so it always grows.
   The animation in the README names the version and shows the settings: after the release,
   render it again with `docs/design/readme-gif/render.mjs`, which says where its pictures
   come from.
2. If the release changes the cleanup prompt, a built-in mode or the default model:
   `make cleanup-check`. It sends the fixture dictations through the real model with the
   API key from the Keychain (60 requests) and fails if cleanup answers a question, follows
   an instruction or drops a negation.
   If it changes the cleanup model, the prompt for small models or the MLX packages:
   `make eval-cleanup`. It runs cleanup on this Mac over the history on this Mac and the
   edge cases in `Tools/CleanupEval`, runs the shipped quick actions over the made-up texts
   there, and checks the prompt tokens against the model's own template. A new model is converted and published first, see
   `Tools/ModelConversion/README.md`.
3. Optional: release notes for the update dialog as Markdown in
   `app/build/release/updates/voxxloop-x.y.z.md`, taken from the changelog entry. They are
   embedded in the appcast.
4. `make release VERSION=x.y.z` (takes a few minutes, mostly notarization).
5. Install the DMG from `app/build/release/x.y.z/` on the Mac and try what the release changes, and one dictation into the app you use most.
6. Run the printed commands: tag, GitHub release with the three DMGs, the delta files the
   appcast links and `appcast.xml`,
   cask into the tap.

The appcast is read from `releases/latest/download/appcast.xml`. Every release must carry
it and be the latest release on GitHub.

## Download numbers

Every release carries the same DMG under three names, one per way in, so that GitHub's
download counts tell them apart without any tracking in the app or on the website:

| File | Downloaded by | Counts |
|---|---|---|
| `voxxloop.dmg` | the website's download button (`releases/latest/download/voxxloop.dmg`) | new downloads from the website |
| `voxxloop-x.y.z.dmg` | the Homebrew cask | installs and upgrades through Homebrew |
| `voxxloop-x.y.z-update.dmg` | Sparkle, through the appcast | updates installed from the app |
| `voxxloopN-M.delta` | Sparkle, instead of the update DMG for a copy at build M | updates installed from the app |
| `appcast.xml` | every running copy, about once a day | update checks: roughly how many copies are in use |

The counts are totals per file and release, without dates:

```
gh api repos/baseloop-gmbh/voxxloop/releases --jq '.[] | {tag: .tag_name, assets: [.assets[] | {name, download_count}]}'
```

A count is of downloads, not people: one person can download twice, and a Mac that is off
does not check for updates.

Versions below 1.0 are betas, starting with 0.9.0. The release title says "(Beta)", but
never tick "Set as a pre-release" on GitHub: `releases/latest` skips pre-releases, so the
update check and the website's download link would miss the new version.

## When something fails

- **No Developer ID certificate**: step 1. Debug builds sign with Apple Development and
  are not affected.
- **Notarization not accepted**: `xcrun notarytool log <id> --keychain-profile voxxloop-notary`
  shows which file failed and why.
- **No Sparkle key**: step 3. Never generate a new key if one was used for a release
  before; import the backup with `generate_keys -f <file>`.
