PROJECT     := Voxxloop.xcodeproj
SCHEME      := Voxxloop
DESTINATION := platform=macOS,arch=arm64
DERIVED     := build/DerivedData
APP         := $(DERIVED)/Build/Products/Debug/voxxloop.app
SWIFT_DIRS  := Sources Tests Tools

# The project is generated and not committed, so the pinned package versions live
# next to project.yml and are copied into the project after every `make gen`.
RESOLVED      := Package.resolved
RESOLVED_PROJ := $(PROJECT)/project.xcworkspace/xcshareddata/swiftpm/Package.resolved

# Optional, not committed. Lets local builds sign with a stable identity so that macOS
# keeps the Microphone and Accessibility grants across rebuilds. Use the generic
# identity name, which the Swift package bundles accept too, and the team ID from the
# certificate's OU field (not the ID in its name):
#   SIGN_IDENTITY := Apple Development
#   TEAM_ID       := ABCDE12345
# For `make release`, the team that owns the Developer ID certificate:
#   RELEASE_TEAM_ID := ABCDE12345
-include Local.mk

ifdef SIGN_IDENTITY
SIGNING := CODE_SIGN_IDENTITY="$(SIGN_IDENTITY)" DEVELOPMENT_TEAM="$(TEAM_ID)"
endif

XCODEBUILD := xcodebuild \
	-project $(PROJECT) \
	-scheme $(SCHEME) \
	-destination '$(DESTINATION)' \
	-derivedDataPath $(DERIVED) \
	-onlyUsePackageVersionsFromResolvedFile

.PHONY: gen resolve build test snapshots cleanup-check eval-cleanup run install lint format clean timings release

gen:
	xcodegen generate --quiet
	@mkdir -p $(dir $(RESOLVED_PROJ))
	@cp $(RESOLVED) $(RESOLVED_PROJ)

# Updates the pinned package versions after a change to the packages in project.yml.
resolve:
	xcodegen generate --quiet
	@rm -f $(RESOLVED_PROJ)
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -derivedDataPath $(DERIVED) -resolvePackageDependencies
	@cp $(RESOLVED_PROJ) $(RESOLVED)

build: gen
	$(XCODEBUILD) $(SIGNING) build

test: gen
	$(XCODEBUILD) $(SIGNING) test

# Renders UI snapshots to build/snapshots for a visual check without screen recording.
snapshots: gen
	@mkdir -p build/snapshots
	TEST_RUNNER_SNAPSHOT_DIR=$(CURDIR)/build/snapshots $(XCODEBUILD) $(SIGNING) test \
		-only-testing:VoxxloopTests/SettingsSnapshotTests -only-testing:VoxxloopTests/OverlaySnapshotTests \
		-only-testing:VoxxloopTests/OnboardingSnapshotTests

# Sends the made-up dictations in Tests/VoxxloopTests/Fixtures through cleanup with the
# real model and checks the fixed rules (SPEC.md section 5): no answered question, no
# carried-out instruction, no lost negation. Then checks that a spoken correction changes
# only what was asked for. Uses the API key from the Keychain and
# costs a few cents.
cleanup-check: gen
	TEST_RUNNER_CLEANUP_LIVE=1 $(XCODEBUILD) $(SIGNING) test -only-testing:VoxxloopTests/CleanupRulesLiveTests \
		-only-testing:VoxxloopTests/CorrectionLiveTests

# Runs cleanup on this Mac over the history on this Mac and the made-up edge cases in
# Tools/CleanupEval, and prints better/same/worse than the raw transcript, vocabulary
# leaks, language flips and timings (SPEC.md section 5). Nothing leaves this Mac; the
# outputs go to build/cleanup-eval and stay out of the repository. Built for release:
# a debug build of MLX is about half as fast and its timings say nothing.
#   make eval-cleanup                      the downloaded cleanup model
#   make eval-cleanup MODEL=/path/to/model another MLX model folder
#   make eval-cleanup BACKEND=apple        Apple's model
#   make eval-cleanup LIMIT=50             only the first 50 dictations of the history
eval-cleanup: gen
	@mkdir -p build/cleanup-eval
	TEST_RUNNER_CLEANUP_EVAL=1 TEST_RUNNER_CLEANUP_EVAL_OUT=$(CURDIR)/build/cleanup-eval \
	TEST_RUNNER_CLEANUP_EVAL_BACKEND=$(BACKEND) TEST_RUNNER_CLEANUP_EVAL_MODEL=$(MODEL) \
	TEST_RUNNER_CLEANUP_EVAL_LIMIT=$(LIMIT) \
		$(XCODEBUILD) $(SIGNING) -configuration Release ENABLE_TESTABILITY=YES test \
		-only-testing:VoxxloopTests/CleanupEvalTests -only-testing:VoxxloopTests/QuickActionEvalTests
	@cat build/cleanup-eval/summary-$(if $(filter apple,$(BACKEND)),apple,qwen).txt
ifneq ($(BACKEND),apple)
	@uv run --quiet Tools/CleanupEval/check-tokens.py build/cleanup-eval/prompts-qwen.jsonl
	@cat build/cleanup-eval/summary-quick-actions.txt
	@uv run --quiet Tools/CleanupEval/check-tokens.py build/cleanup-eval/prompts-quick-actions.jsonl
endif

# Puts the debug build in place of /Applications/voxxloop.app and starts it. One path
# and one signature, so macOS keeps the permissions and the prepared speech model
# between builds. Needs SIGN_IDENTITY in Local.mk: an ad-hoc signature changes with
# every build and macOS would ask for the permissions again.
install: build
ifndef SIGN_IDENTITY
	$(error Set SIGN_IDENTITY and TEAM_ID in Local.mk first)
endif
	@pkill -x voxxloop && while pgrep -x voxxloop >/dev/null; do sleep 0.1; done || true
	rm -rf /Applications/voxxloop.app
	ditto $(APP) /Applications/voxxloop.app
	open /Applications/voxxloop.app

run: build
	@pkill -x voxxloop && while pgrep -x voxxloop >/dev/null; do sleep 0.1; done || true
	open $(APP)

lint:
	xcrun swift-format lint --strict --recursive $(SWIFT_DIRS)

format:
	xcrun swift-format format --in-place --recursive $(SWIFT_DIRS)

clean:
	rm -rf build $(PROJECT)

# Step timings of the last hour against the targets in SPEC.md section 9.
# `make timings SINCE=30m` for another period.
timings:
	@scripts/timings.sh $(or $(SINCE),1h)

# Signed, notarized DMG plus appcast and Homebrew cask in build/release. Publishes
# nothing. See docs/RELEASING.md. `make release VERSION=1.0.0`
release:
	@RELEASE_TEAM_ID="$(RELEASE_TEAM_ID)" scripts/release.sh "$(VERSION)"
