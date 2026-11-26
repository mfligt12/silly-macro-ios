# Silly Macro for iOS (look-only)

A SwiftUI copy of the Silly Macro Android app's look: Home dashboard, Hive, Red Hive, Music, Statistics, Settings and the sign-in screen, with all five themes. **Nothing works**: there's no macro, screen capture, Shizuku or sign-in. Buttons that would do real work show a toast. The real app is the Android one (`mfligt12/silly-macro`).

## Build (no Mac needed)
Every push runs `.github/workflows/ios.yml` on a GitHub macOS runner. It runs XcodeGen (`project.yml`) and an unsigned `xcodebuild`, then uploads **SillyMacro-ipa** as an artifact.
Each run also uploads **SillyMacro-sim** (a simulator build: upload `SillyMacro-sim.zip` to appetize.io to use the app in a browser, no iPhone needed) and **SillyMacro-screenshots** (every screen, from a cloud iPhone simulator).

```powershell
gh run watch
gh run download --name SillyMacro-ipa
```

## Install on an iPhone from Windows
1. Install **iTunes** and **iCloud** from apple.com (not the Microsoft Store versions), then **Sideloadly** from sideloadly.io.
2. Connect the iPhone by USB, unlock it and tap Trust.
3. In Sideloadly, drop in `SillyMacro.ipa`, enter your Apple ID and press Start.
4. On the iPhone, go to Settings → Privacy & Security → Developer Mode → On (it restarts). Then go to Settings → General → VPN & Device Management → your Apple ID → Trust.

With a free Apple ID the app works for 7 days (then do step 3 again), and you can have at most 3 sideloaded apps.

## Files
- `SillyMacro/Theme.swift`: the palette (a port of `Ui.java`) and the card, pill, bar, chart and background pieces.
- `SillyMacro/App.swift`: the app, sign-in, side rail and drawer.
- `SillyMacro/Screens.swift`: the pages, with demo data.
- `tools/icon.svg`: the app icon, copied from the Android vector icon and rendered to `Assets.xcassets`.
