# Template for the cask in the Homebrew tap; scripts/release.sh fills in version and
# checksum. Install: brew install baseloop-gmbh/tap/voxxloop
cask "voxxloop" do
  version "@VERSION@"
  sha256 "@SHA256@"

  url "https://github.com/baseloop-gmbh/voxxloop/releases/download/v#{version}/voxxloop-#{version}.dmg"
  name "voxxloop"
  desc "Local dictation with per-app cleanup, on the Mac or with Claude"
  homepage "https://github.com/baseloop-gmbh/voxxloop"

  livecheck do
    url :url
    strategy :github_latest
  end

  # Sparkle updates the app itself.
  auto_updates true
  depends_on arch: :arm64
  depends_on macos: ">= :sonoma"

  app "voxxloop.app"

  zap trash: [
    "~/Library/Application Support/voxxloop",
    "~/Library/Caches/de.baseloop.voxxloop",
    "~/Library/HTTPStorages/de.baseloop.voxxloop",
    "~/Library/Preferences/de.baseloop.voxxloop.plist",
  ]
end
