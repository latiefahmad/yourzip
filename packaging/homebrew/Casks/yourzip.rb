# The desktop app from the release dmg, for the tap latiefahmad/homebrew-tap.
# The dmg also carries the command line tool and its man page inside the app
# (see packaging/macos/build-dmg.sh), so they are linked onto PATH too.
cask "yourzip" do
  arch arm: "aarch64", intel: "x86_64"

  version "1.0.0"
  sha256 arm:   "6bed66c4042ed49d307689acf0f538293c539d73774029516e5f9d09792b3606",
         intel: "5041ef66a573f60d3018f9f2273b25074c251cc0ecd21f40f3c359e91e4ac715"

  url "https://github.com/latiefahmad/yourzip/releases/download/yourzip-v.#{version}/YourZip-#{arch}.dmg"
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
