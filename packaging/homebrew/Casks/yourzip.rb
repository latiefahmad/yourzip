# The desktop app from the release dmg, for the tap latiefahmad/homebrew-tap.
# The dmg also carries the command line tool and its man page inside the app
# (see packaging/macos/build-dmg.sh), so they are linked onto PATH too.
cask "yourzip" do
  arch arm: "aarch64", intel: "x86_64"

  version "1.0.0"
  sha256 arm:   "b654b64da202d061a807e9ae7588f12486f36c51b5dbe524a8de020dd93cb12f",
         intel: "d7dcf526a2860967f3b321b413e7d6ae2f87b34df2623deea4adf786396205ad"

  url "https://github.com/latiefahmad/yourzip/releases/download/yourzip-v#{version}/YourZip-#{arch}.dmg"
  name "YourZip"
  desc "Extract huge archives in place, needing free space only for the contents"
  homepage "https://yourzip.dev/"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: :big_sur

  app "YourZip.app"
  binary "#{appdir}/YourZip.app/Contents/MacOS/yourzip"
  binary "#{appdir}/YourZip.app/Contents/MacOS/yourzip", target: "yz"
  manpage "#{appdir}/YourZip.app/Contents/Resources/man/man1/yourzip.1"

  zap trash: [
    "~/Library/Application Support/YourZip",
    "~/Library/Preferences/io.github.latiefahmad.yourzip.plist",
    "~/Library/Saved Application State/io.github.latiefahmad.yourzip.savedState",
  ]

  caveats <<~EOS
    YourZip is signed ad hoc, not with a Developer ID, so macOS asks before
    the first launch. On macOS 15 and later, open YourZip once, then click
    "Open Anyway" in System Settings > Privacy & Security. On macOS 14 and
    earlier, Control-click YourZip in Applications and choose Open.
  EOS
end
