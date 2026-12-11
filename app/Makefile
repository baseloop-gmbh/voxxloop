PROJECT     := Voiceloop.xcodeproj
SCHEME      := Voiceloop
DESTINATION := platform=macOS,arch=arm64
DERIVED     := build/DerivedData
APP         := $(DERIVED)/Build/Products/Debug/Voiceloop.app
SWIFT_DIRS  := Sources Tests

XCODEBUILD := xcodebuild \
	-project $(PROJECT) \
	-scheme $(SCHEME) \
	-destination '$(DESTINATION)' \
	-derivedDataPath $(DERIVED)

.PHONY: gen build test run lint format clean

gen:
	xcodegen generate --quiet

build: gen
	$(XCODEBUILD) build

test: gen
	$(XCODEBUILD) test

run: build
	@pkill -x Voiceloop || true
	open $(APP)

lint:
	xcrun swift-format lint --strict --recursive $(SWIFT_DIRS)

format:
	xcrun swift-format format --in-place --recursive $(SWIFT_DIRS)

clean:
	rm -rf build $(PROJECT)
