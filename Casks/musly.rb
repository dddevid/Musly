cask "musly" do
  version "2.1.0"
  sha256 :no_check

  url "https://github.com/dddevid/Musly/releases/download/v#{version}/musly-macos.dmg"
  name "Musly"
  desc "Universal music streaming player & client"
  homepage "https://musly.devid.lol"

  livecheck do
    url :url
    strategy :github_latest
  end

  app "musly.app"

  zap trash: [
    "~/Library/Application Support/com.devid.musly",
    "~/Library/Caches/com.devid.musly",
    "~/Library/Preferences/com.devid.musly.plist",
    "~/Library/Saved Application State/com.devid.musly.savedState",
  ]
end
