# Contributing

Thanks for helping with EasyNewFile. Bug reports, ideas and pull requests are welcome.

- **Bugs and ideas:** open an issue with the template. For bugs, give your macOS version, EasyNewFile version (menu bar icon → About EasyNewFile) and Mac model.
- **Security problems:** report them privately, as SECURITY.md describes, not as an issue.
- **Pull requests:** keep them small and focused, and describe what you tested. Run `swift build`, `swift test` and `./build.sh` first; they must pass with no new warnings.
- **The Finder extension** stays small and sandboxed: it builds menus and hands each click to the app. Keep everything it uses in `EasyNewFileCore` app-extension-safe, and never register a volume root with Finder (README, "Your drives keep their icons").
- **Text in the UI:** every new string is a `Phrase` with English and German text (`Sources/EasyNewFileCore/Strings.swift`, `Sources/EasyNewFile/UIStrings.swift`). If you don't speak German, put the English text in both and say so in the PR.

By contributing you agree that your work is licensed under the GPL-3.0, like the rest of EasyNewFile.
