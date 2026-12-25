<div align="center">

<img width="720" src="https://art.maximjsx.com/api/banner?title=Musly&font=poppins&layout=split&backdrop=flat&colors=ffffff,ffffff&background=000000,e0342f,2a0a0a&logo=https%3A%2F%2Fraw.githubusercontent.com%2Fdddevid%2FMusly%2Fmaster%2Fassets%2FMusly%2520Icon.png&subtitle=Your%20server,%20the%20web%20and%20your%20files&height=280" alt="Musly">

A free music player and streaming client for self-hosted libraries, web streams and local audio files.

[![Release](https://img.shields.io/github/v/release/dddevid/Musly?color=e0342f)](https://github.com/dddevid/Musly/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/dddevid/Musly/total?color=e0342f)](https://github.com/dddevid/Musly/releases)
[![Stars](https://img.shields.io/github/stars/dddevid/Musly?style=flat&color=111111)](https://github.com/dddevid/Musly/stargazers)
[![Languages](https://img.shields.io/badge/languages-27-111111)](https://crowdin.com/project/musly)
[![License](https://img.shields.io/badge/license-CC%20BY--NC--SA%204.0-111111)](LICENSE)

<a href="https://github.com/dddevid/Musly/releases/latest"><img height="46" src="https://art.maximjsx.com/api/button?text=Download&color=e0342f&icon=play" alt="Download"></a>

[Website](https://musly.devid.lol) | [Releases](https://github.com/dddevid/Musly/releases) | [Discord](https://discord.gg/k9FqpbT65M) | [Translate](https://crowdin.com/project/musly) | [Changelog](CHANGELOG.md)

<img width="24%" src="https://art.maximjsx.com/api/frame?image=https%3A%2F%2Fraw.githubusercontent.com%2Fdddevid%2FMusly%2Fmaster%2Fscreenshots%2FScreenshot_20260101_024726.png&kind=phone&width=300" alt="Home screen">
<img width="24%" src="https://art.maximjsx.com/api/frame?image=https%3A%2F%2Fraw.githubusercontent.com%2Fdddevid%2FMusly%2Fmaster%2Fscreenshots%2FScreenshot_20260101_024746.png&kind=phone&width=300" alt="Now playing">
<img width="24%" src="https://art.maximjsx.com/api/frame?image=https%3A%2F%2Fraw.githubusercontent.com%2Fdddevid%2FMusly%2Fmaster%2Fscreenshots%2FScreenshot_20260101_024751.png&kind=phone&width=300" alt="Synced lyrics">
<img width="24%" src="https://art.maximjsx.com/api/frame?image=https%3A%2F%2Fraw.githubusercontent.com%2Fdddevid%2FMusly%2Fmaster%2Fscreenshots%2FScreenshot_20260101_024803.png&kind=phone&width=300" alt="Connecting to a server">

</div>

## Where your music comes from

| Source | What you need |
|---|---|
| Navidrome, Subsonic, Airsonic, Gonic | Server address, user name and password |
| Jellyfin, Emby | Server address, user name and password |
| Web stream | Nothing, search and play without a server or an account |
| Local files | A folder with MP3, FLAC, AAC, WAV, OGG, OPUS or M4A files |
| Internet radio | Nothing, thousands of stations from Radio Browser, or your own stream address |

You pick one when you first open the app.

- **Self-hosted servers:** browse albums, artists, playlists, genres and favorites.
- **Web stream:** discover tracks, make local playlists, cache songs on your device and get synced lyrics automatically.
- **Internet radio:** find live stations by genre or country.

## Install

Everything is on the [releases page](https://github.com/dddevid/Musly/releases/latest).

| System | File |
|---|---|
| Android | `app-release.apk`, also for tablets, foldables and Android Auto |
| iOS 15 or newer | `musly-ios.ipa`, sideloaded with AltStore, Sideloadly or similar |
| Windows 10 and 11 | `musly-setup.exe`, or `musly-windows.zip` without an installer |
| macOS | `musly-macos.dmg` for Apple Silicon and Intel |
| Debian, Ubuntu, Mint | `.deb` |
| Fedora, RHEL, openSUSE | `.rpm` |
| Arch, Manjaro | `.pkg.tar.zst` |
| Any Linux | `.AppImage` (one file, no installation), `.snap` or `.tar.gz` (portable) |
| Samsung TV with Tizen 4.0 or newer (2018 and later) | `.tpk` |

There is a progressive web client too. On macOS you can also use Homebrew:

```bash
brew tap dddevid/musly https://github.com/dddevid/Musly
brew install --cask musly
```

> [!IMPORTANT]
> Do not redistribute or publish this app to commercial application stores.

## Features

| Area | What it does |
|---|---|
| Playback | Gapless playback, ReplayGain, playback speed, repeat modes, sleep timer, a visualizer and radio queues that refill from tracks and artists you like |
| System controls | Lock screen player, media controls and headphone buttons |
| Lyrics | Time-synced, tap a line to jump to it, inline translation, a fullscreen view with auto-scroll on desktop, and the screen stays on while they are open |
| Offline | Download tracks, albums and playlists in the quality you choose, local playlists that work without a server, cache limits and storage management |
| Playlists | Import public Spotify and YouTube Music playlists from their link, without logging in |
| Casting | From the app to UPnP, DLNA and other cast devices on your network |
| Desktop | Its own layout with a sidebar you can collapse, a player bar with playlist and track options, tray icon, media keys (SMTC on Windows, MPRIS on Linux), Discord Rich Presence and the Spotverlay overlay |
| Look | Material You colors from the album cover or the system, light, dark and OLED black themes |
| Discovery | Lidarr, MusicBrainz and ListenBrainz |
| Statistics | Musly Wrapped with your listening time, top genres and a yearly review |

## Build it yourself

Musly is made with Flutter and runs natively on desktop, mobile and TV.

```bash
git clone https://github.com/dddevid/Musly.git
cd Musly
flutter pub get
flutter run
```

## Help out

Translations are done on [Crowdin](https://crowdin.com/project/musly), where volunteers have brought Musly to 27 languages. Report bugs and ideas in the [issues](https://github.com/dddevid/Musly/issues), or come and talk on [Discord](https://discord.gg/k9FqpbT65M).

## License

[Creative Commons Attribution-NonCommercial-ShareAlike 4.0 International](LICENSE) (CC BY-NC-SA 4.0)

<div align="center">
  <sub>Made with ❤️ in Italy by an Albanian developer</sub>
</div>
