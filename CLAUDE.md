# EasyNewFile

SwiftPM macOS app (Apple Silicon, macOS 15+) on EasyKit 1.0. Adds New File (txt, md, Office…), Copy Path,
Open in Terminal and Open With entries to Finder's right-click menu, a Finder toolbar button and keyboard
shortcuts. Every entry is configurable in Settings.

- `Sources/EasyNewFileCore`: no UI, app-extension-safe (no EasyKit, no Sparkle). Model (Action, Config,
  Shortcut), Planner (which entries show, what a click does), Request (the `easynewfile://run` URL), SharedStore
  (settings in the app group defaults), WatchList, en/de text (`Phrase`).
- `Sources/EasyNewFile`: menu bar app (LSUIElement). Runs every action (ActionRunner), asks Finder for the open
  folder and selection by AppleScript (FinderBridge), Carbon hot keys only while Finder is frontmost (Hotkeys),
  Settings (SwiftUI), VolumeWatcher.
- `Sources/FinderExtension`: Finder Sync extension, sandboxed. It only builds menus and opens
  `easynewfile://run?token&action&folder&item…` (without activating the app). `main.swift` calls
  `NSExtensionMain`; build.sh wraps the binary as `Contents/PlugIns/EasyNewFileFinder.appex`.
- `Support/`: Info.plists and entitlements. `Resources/`: icon, en/de InfoPlist strings, `Templates/`
  (`scripts/make-templates.py`).

## Design rules
- **Never register a volume root** in `directoryURLs`: Finder then shows the extension's icon on that drive
  in the sidebar (the reason this app exists). WatchList registers `/` plus each other volume's top-level
  folders; the toolbar button and shortcuts cover the drive tops by asking Finder.
- Settings and the token live in the team-prefixed app group `J82ZL7RLSF.de.sakros.EasyNewFile` (no provisioning
  profile needed). Changes are announced with the Darwin notification `de.sakros.EasyNewFile.changed`.
- Finder ignores `isTemplate` on menu images: the extension draws SF Symbols tinted for the current appearance.
- The app checks the token on every request, so other apps can't trigger actions through the URL scheme.

## Build and test
- `swift test`: unit tests for Core.
- `./build.sh [--install]`: `build/EasyNewFile.app`. Dev builds prefer the Developer ID identity of team
  J82ZL7RLSF (the app group needs it). `--install` replaces /Applications/EasyNewFile.app, registers the
  extension and turns it on (`pluginkit -e use`). Relaunching Finder is never needed for a reinstall; ask
  Philipp before doing it.
- Logs: `/usr/bin/log show --last 5m --style compact --predicate 'process BEGINSWITH "EasyNewFile"'`
  (in zsh, plain `log` is a builtin).
- `./build.sh --release` is the Developer ID build; its header lists the environment it reads. Without notary
  credentials it signs, warns and stops before the zip.
- Version: `VERSION` holds the marketing version; CFBundleVersion is the commit count, so CI checks out with
  `fetch-depth: 0`.
- Updates: EasyKit's `EasyUpdater` (Sparkle). The public key is `sparkle_public_key`; the private key is in
  Philipp's login keychain (account `de.sakros.EasyNewFile`).
- Releases: push tag `v<VERSION>`; `.github/workflows/release.yml` builds in the protected `release`
  environment and publishes the zip and `appcast.xml`. Only Philipp pushes tags.
- Language checks: `build/EasyNewFile.app/Contents/MacOS/EasyNewFile -AppleLanguages "(de)"`.
