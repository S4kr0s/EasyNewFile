<img src="docs/images/icon.png" width="128" alt="EasyNewFile icon">

# EasyNewFile

Create new files from Finder's right-click menu, copy paths and open a folder in Terminal, like you can on Windows.

Finder can make a new folder, but not a new text file. EasyNewFile adds what's missing to the right-click
menu, to a Finder toolbar button and to keyboard shortcuts:

- **New ▸ Text File, Markdown File, Word Document, Excel Workbook, PowerPoint Presentation**: the new file
  is selected and its name is ready to edit.
- **Copy Path** of the selected items, and **Copy Folder Path** of the folder you're in.
- **Open in Terminal** for the folder you're in, or a selected folder.
- **Open With…**: pick an app each time.

Every entry can be changed, reordered, hidden or given a keyboard shortcut, and you can add your own:
another file type (with your own template file), "Open in <any app>" for folders or files (for example
your code editor), or a second terminal app.

### Your drives keep their icons

Some Finder extensions put their own icon on every external drive in the sidebar. EasyNewFile doesn't. On
external drives its menu works inside folders, but not on empty space at the very top of the drive. The
toolbar button and the keyboard shortcuts work everywhere, the top of a drive included.

## Download & install

1. Download `EasyNewFile-<version>.zip` from the [latest release](https://github.com/S4kr0s/EasyNewFile/releases/latest).
2. Unzip it, move **EasyNewFile.app** to `/Applications` and open it. It is signed with an Apple Developer ID
   and notarized, so macOS opens it without warnings.
3. **First launch:** EasyNewFile adds itself to Login Items (needed for the shortcuts; you can turn this off
   in Settings) and opens its Settings. The **General** tab shows what to turn on:
   - **Finder extension:** turn it on, or the right-click menu stays empty. **Open Extension Settings** in
     the General tab takes you to System Settings › General › Login Items & Extensions › File Providers &
     Finder extensions; switch on **EasyNewFile** there.
   - **Control Finder** (Automation): asked the first time you use a shortcut or the toolbar button, so
     EasyNewFile can ask Finder which folder is open.
   - **Accessibility** (optional): lets EasyNewFile press Return in Finder so a new file's name is ready to
     edit. Without it the new file is just selected.
4. **Toolbar button (optional):** in Finder choose View › Customize Toolbar… and drag EasyNewFile into the
   toolbar.

EasyNewFile lives in the menu bar. Its menu has Settings…, Check for Updates…, About and Quit.

### Requirements

- macOS 15 Sequoia or later, Apple Silicon
- English and German

### Updates

EasyNewFile updates itself with [Sparkle](https://sparkle-project.org). **Check for Updates…** is in the
menu bar menu; automatic checks can be turned off in Settings.

### Uninstall

Quit EasyNewFile from its menu bar menu and move the app to the Trash. That also removes the Finder
extension.

## Settings

- **Actions:** the list of menu entries, in menu order (drag to reorder). Each has a title, a keyboard
  shortcut, where it shows (empty space in a folder, selected items) and its own options: file extension,
  file name and template for new files; the app, and whether it opens the folder or the selection, for
  Open With entries. **Add** creates new entries; **Reset Actions…** brings back the defaults.
- **General:** the Finder extension and permissions, a "New" submenu for file types, menu icons,
  renaming new files right away, Open at login, and updates.

Keyboard shortcuts only work while Finder is the active app, so they never take a shortcut away from
another app.

## Privacy

EasyNewFile has no accounts, analytics or telemetry. It reads which folder is open and what is selected in
Finder only when you use one of its entries, and changes nothing but the files it creates.

It contacts only these servers:

| Server | When | Why |
| --- | --- | --- |
| `github.com` | Update check (can be turned off) | Reads `appcast.xml` from the latest release |
| `release-assets.githubusercontent.com` | When you install an update | Downloads the update |

Builds from source have no update feed and make no network connections.

## FAQ

### The right-click menu doesn't show up.

Check that the extension is on (Settings › General shows its state and opens the right System Settings
page). On an external drive, right-click inside a folder, or use the toolbar button or a shortcut at the
top of the drive.

### A shortcut or the toolbar button says Finder didn't answer.

Allow EasyNewFile to control Finder: System Settings › Privacy & Security › Automation › EasyNewFile ›
Finder.

### Can I use my own template for new files?

Yes. Select the entry (or add a new file type) and choose a template file. New files are copies of it.

## Build from source

You need Xcode 26 or later (Swift 6).

```sh
swift build                    # development build
swift test                     # unit tests
./build.sh                     # builds build/EasyNewFile.app with the Finder extension inside
./build.sh --install           # replaces /Applications/EasyNewFile.app, opens it and turns the extension on
./build.sh --release           # Developer ID build: notarized zip and appcast.xml
```

The Finder extension and the app share their settings through the app group `J82ZL7RLSF.de.sakros.EasyNewFile`,
so both must be signed by that team. In an ad-hoc build the extension can't share settings with the app.

- `Sources/EasyNewFileCore`: actions, settings, requests and file naming (unit-tested; used by both)
- `Sources/EasyNewFile`: the menu bar app; runs every action
- `Sources/FinderExtension`: the Finder Sync extension; builds the menu and hands each click to the app
- `Resources/Templates`: the empty Office documents (`scripts/make-templates.py` makes them)

## Contributing

Bug reports, ideas and pull requests are welcome. Open an
[issue](https://github.com/S4kr0s/EasyNewFile/issues) or read [CONTRIBUTING.md](CONTRIBUTING.md) first.
For security issues see [SECURITY.md](SECURITY.md).

## Credits & license

Made by **Sakros** ([sakros.de](https://sakros.de)).
Built with [EasyKit](https://github.com/S4kr0s/EasyKit) and [Sparkle](https://sparkle-project.org); see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Licensed under the [GNU General Public License v3.0](LICENSE).

---

Part of the **Easy apps** by Sakros:
[EasyMove](https://github.com/S4kr0s/EasyMove) · [EasyVolume](https://github.com/S4kr0s/EasyVolume) · [EasyDisplaySwitcher](https://github.com/S4kr0s/EasyDisplaySwitcher) · [EasyVirtualAudio](https://github.com/S4kr0s/EasyVirtualAudio) · [EasyMacDSP](https://github.com/S4kr0s/EasyMacDSP) · [EasyUnquarantine](https://github.com/S4kr0s/EasyUnquarantine) · [EasyNewFile](https://github.com/S4kr0s/EasyNewFile) · [EasyLauncher](https://github.com/S4kr0s/EasyLauncher) · [EasyKit](https://github.com/S4kr0s/EasyKit)
