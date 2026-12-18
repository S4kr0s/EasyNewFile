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

## Tickets (tix)
Work is tracked in tix. Your ticket id is in your prompt.
- Start: `tix claim <id>`. Never work on a ticket you have not claimed.
- Plan gate: if `tix claim` says so, post your plan (Markdown checklist) with `tix plan <id> -f plan.md` before editing code and wait for approval (`tix plan <id> --wait` keeps waiting).
- Stuck on a question for Philipp: `tix status <id> "needs input" -m "<question>"`, then stop.
- Questions or information for Philipp go through `tix ask <id> "<question>"` (it waits for his answer; `--fyi` when none is needed), never only in the chat. For a decision between options add `--choice key:Label` per option and `--default key --timeout 3m`, so you never stall. When it says Philipp is in quiet hours, use a default or `--fyi` and keep going. Use "needs input" only when you cannot go on at all.
- Scope: finish the job properly. Fix the bugs and gaps you find in the code your ticket touches, and make nearby improvements that clearly help the product, as long as together they add less than about 30 minutes or 20% to the diff; list them in the PR under "Also fixed".
- Bug in another area, or bigger than that: `tix bug <id> "<short title>" -b "<what, where>"`.
- Idea you did not do: `tix suggest "<short title>" -b "<details>"`. Do not create tickets otherwise.
- Bugs and suggestions: keep the title short (one line, at most 80 characters) and put the details in the body (`-b`, or after a newline in the text).
- Acceptance criteria: before `tix done`, tick each one you met with `tix check <id> <n> -m "<evidence>"` (`tix check <id>` lists them).
- Finished: push, open a PR, `tix done <id> --pr <url>`. If it prints review findings, fix them, push, answer each blocking finding by its number (`tix respond <id> <n> fixed -m "<commit, evidence>"`, or `disputed -m "<reason, evidence>"`, or `asked <inbox-id>` after a `tix ask` about it), and run `tix done` again.
- Handoff: add `--handoff "## Done … ## Left … ## Gotchas … ## Commands that worked …"` to `tix done` or `tix release` (or run `tix handoff <id> -f <file>`), so the next run starts where you stopped.
- Philipp may message you from the dashboard: it arrives on your next `tix` call (on stderr, `Philipp (message): …`). Run `tix answers` at milestones (after planning, before a big refactor, before `tix done`) to pick up his answers and messages, and follow them.
- Other live runs in this project: `tix peers` (tickets, branches, areas they touch). Avoid duplicate work and edits to the same files.
- Durable project knowledge future agents need (general, not about this ticket): propose it with `tix note --project <K> "<note>"`.
- Cloud runs only: at each milestone `tix progress <id> "<one line, e.g. 3/5 tests pass>"`; before finishing, `tix usage <id> --in <n> --out <n>`.
