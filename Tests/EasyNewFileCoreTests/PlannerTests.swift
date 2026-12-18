import XCTest
@testable import EasyNewFileCore

final class PlannerTests: XCTestCase {
    private var tmp: URL!

    override func setUpWithError() throws {
        tmp = FileManager.default.temporaryDirectory.appendingPathComponent("EasyNewFileTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmp.appendingPathComponent("Sub"), withIntermediateDirectories: true)
        try Data().write(to: tmp.appendingPathComponent("a.txt"))
        try Data().write(to: tmp.appendingPathComponent("b.txt"))
    }

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: tmp) }

    private var sub: URL { tmp.appendingPathComponent("Sub", isDirectory: true) }
    private var fileA: URL { tmp.appendingPathComponent("a.txt") }
    private var fileB: URL { tmp.appendingPathComponent("b.txt") }

    // MARK: Visibility

    func testBackgroundShowsEverythingButCopyPath() {
        let context = Context(folder: tmp, items: [])
        let shown = Config.defaults.actions.filter { Planner.isShown($0, in: context) }.map(\.kind)
        XCTAssertFalse(shown.contains(.copyPath))
        XCTAssertTrue(shown.contains(.newFile))
        XCTAssertTrue(shown.contains(.copyFolderPath))
        XCTAssertTrue(shown.contains(.openTerminal))
    }

    func testNewFileOnItemsOnlyForOneFolder() {
        let action = Action(kind: .newFile, fileExtension: "txt")
        XCTAssertTrue(Planner.isShown(action, in: Context(folder: tmp, items: [sub])))
        XCTAssertFalse(Planner.isShown(action, in: Context(folder: tmp, items: [fileA])))
        XCTAssertFalse(Planner.isShown(action, in: Context(folder: tmp, items: [sub, fileA])))
    }

    func testDisabledAndUncheckedContextsAreHidden() {
        var action = Action(kind: .copyFolderPath)
        action.enabled = false
        XCTAssertFalse(Planner.isShown(action, in: Context(folder: tmp, items: [])))
        action.enabled = true
        action.showOnBackground = false
        XCTAssertFalse(Planner.isShown(action, in: Context(folder: tmp, items: [])))
        XCTAssertTrue(Planner.isShown(action, in: Context(folder: tmp, items: [fileA])))
        action.showOnItems = false
        XCTAssertFalse(Planner.isShown(action, in: Context(folder: tmp, items: [fileA])))
    }

    func testBackgroundWithoutFolderShowsNothing() {
        XCTAssertFalse(Planner.isShown(Action(kind: .newFile, fileExtension: "md"), in: Context(folder: nil, items: [])))
    }

    // MARK: Plans

    func testNewFileGoesIntoOpenFolderOrSelectedFolder() {
        let action = Action(kind: .newFile, fileExtension: ".md ", fileName: "Notes")
        XCTAssertEqual(Planner.plan(action, in: Context(folder: tmp, items: []), templates: nil),
                       .create(folder: tmp, baseName: "Notes", fileExtension: "md", template: nil))
        XCTAssertEqual(Planner.plan(action, in: Context(folder: tmp, items: [sub]), templates: nil),
                       .create(folder: sub, baseName: "Notes", fileExtension: "md", template: nil))
    }

    func testTemplates() {
        let templates = URL(fileURLWithPath: "/Templates", isDirectory: true)
        var action = Action(kind: .newFile, fileExtension: "docx", bundledTemplate: "Empty.docx")
        guard case let .create(_, _, _, template)? = Planner.plan(action, in: Context(folder: tmp, items: []), templates: templates) else {
            return XCTFail("expected a create plan")
        }
        XCTAssertEqual(template?.path, "/Templates/Empty.docx")
        action.templatePath = "/Users/me/Mine.docx"
        guard case let .create(_, _, _, own)? = Planner.plan(action, in: Context(folder: tmp, items: []), templates: templates) else {
            return XCTFail("expected a create plan")
        }
        XCTAssertEqual(own?.path, "/Users/me/Mine.docx")
    }

    func testCopyPaths() {
        XCTAssertEqual(Planner.plan(Action(kind: .copyPath), in: Context(folder: tmp, items: [fileA, fileB]), templates: nil),
                       .copy([fileA, fileB]))
        XCTAssertNil(Planner.plan(Action(kind: .copyPath), in: Context(folder: tmp, items: []), templates: nil))
        XCTAssertEqual(Planner.plan(Action(kind: .copyFolderPath), in: Context(folder: tmp, items: []), templates: nil), .copy([tmp]))
        XCTAssertEqual(Planner.plan(Action(kind: .copyFolderPath), in: Context(folder: tmp, items: [fileA]), templates: nil)?.copiedPaths,
                       [tmp.standardizedFileURL.path])
        XCTAssertEqual(Planner.clipboardText(for: [fileA, fileB]), "\(fileA.path)\n\(fileB.path)")
    }

    func testTerminalOpensTheWorkingFolder() {
        let terminal = URL(fileURLWithPath: Action.terminalPath)
        let action = Action(kind: .openTerminal)
        XCTAssertEqual(Planner.plan(action, in: Context(folder: tmp, items: []), templates: nil), .open([tmp], app: terminal))
        XCTAssertEqual(Planner.plan(action, in: Context(folder: tmp, items: [sub]), templates: nil), .open([sub], app: terminal))
        guard case let .open(urls, _)? = Planner.plan(action, in: Context(folder: tmp, items: [fileA]), templates: nil) else {
            return XCTFail("expected an open plan")
        }
        XCTAssertEqual(urls.map(\.standardizedFileURL.path), [tmp.standardizedFileURL.path])
    }

    func testOpenWithTargets() {
        let app = "/Applications/Some Editor.app"
        var action = Action(kind: .openWith, appPath: app, target: .selection)
        XCTAssertEqual(Planner.plan(action, in: Context(folder: tmp, items: [fileA, fileB]), templates: nil),
                       .open([fileA, fileB], app: URL(fileURLWithPath: app)))
        XCTAssertEqual(Planner.plan(action, in: Context(folder: tmp, items: []), templates: nil),
                       .open([tmp], app: URL(fileURLWithPath: app)))
        action.target = .folder
        XCTAssertEqual(Planner.plan(action, in: Context(folder: tmp, items: [sub]), templates: nil),
                       .open([sub], app: URL(fileURLWithPath: app)))
        action.appPath = ""
        XCTAssertNil(Planner.plan(action, in: Context(folder: tmp, items: [sub]), templates: nil))
    }

    func testChooser() {
        let action = Action(kind: .openWithChooser, target: .selection)
        XCTAssertEqual(Planner.plan(action, in: Context(folder: tmp, items: [fileA]), templates: nil), .chooseApp([fileA]))
    }

    // MARK: Names

    func testUniqueNames() {
        var taken: Set<String> = []
        let exists: (URL) -> Bool = { taken.contains($0.lastPathComponent) }
        XCTAssertEqual(Planner.uniqueURL(in: tmp, baseName: "New", fileExtension: "txt", exists: exists).lastPathComponent, "New.txt")
        taken = ["New.txt"]
        XCTAssertEqual(Planner.uniqueURL(in: tmp, baseName: "New", fileExtension: "txt", exists: exists).lastPathComponent, "New 2.txt")
        taken = ["New.txt", "New 2.txt", "New 3.txt"]
        XCTAssertEqual(Planner.uniqueURL(in: tmp, baseName: "New", fileExtension: "txt", exists: exists).lastPathComponent, "New 4.txt")
        XCTAssertEqual(Planner.uniqueURL(in: tmp, baseName: "Makefile", fileExtension: "", exists: { _ in false }).lastPathComponent, "Makefile")
    }

    func testTitlesFollowTheLanguage() {
        let action = Action(kind: .newFile, fileExtension: "txt")
        Language.$override.withValue("de") {
            XCTAssertEqual(action.displayTitle, "Textdatei")
            XCTAssertEqual(action.baseFileName, "Neue Textdatei")
        }
        Language.$override.withValue("en") {
            XCTAssertEqual(action.displayTitle, "Text File")
            XCTAssertEqual(Action(kind: .newFile, fileExtension: "yaml").displayTitle, "YAML File")
            XCTAssertEqual(Action(kind: .openWith, appPath: "/Applications/Some Editor.app").displayTitle, "Open with Some Editor")
        }
        var custom = action
        custom.title = "  Notiz  "
        XCTAssertEqual(custom.displayTitle, "Notiz")
    }

    // MARK: Requests and settings

    func testRequestRoundTrip() throws {
        let request = Request(token: "secret", actionID: UUID(),
                              context: Context(folder: URL(fileURLWithPath: "/Volumes/Work/A & B", isDirectory: true),
                                               items: [URL(fileURLWithPath: "/tmp/x?y=1#z"), URL(fileURLWithPath: "/tmp/ä ö.txt")]))
        let url = try XCTUnwrap(request.url)
        XCTAssertEqual(Request(url: url), request)
        XCTAssertNil(Request(url: URL(string: "https://run?token=a&action=\(UUID().uuidString)")!))
        XCTAssertNil(Request(url: URL(string: "easynewfile://run?action=\(UUID().uuidString)")!))
    }

    func testRequestWithoutFolder() throws {
        let request = Request(token: "t", actionID: UUID(), context: Context(folder: nil, items: []))
        let decoded = try XCTUnwrap(Request(url: try XCTUnwrap(request.url)))
        XCTAssertNil(decoded.context.folder)
        XCTAssertTrue(decoded.context.items.isEmpty)
    }

    func testConfigToleratesMissingKeys() throws {
        let id = UUID()
        let json = #"{"actions":[{"id":"\#(id.uuidString)","kind":"openTerminal"}]}"#
        let config = try JSONDecoder().decode(Config.self, from: Data(json.utf8))
        XCTAssertEqual(config.actions.count, 1)
        XCTAssertEqual(config.actions[0].id, id)
        XCTAssertTrue(config.actions[0].enabled)
        XCTAssertTrue(config.groupNewFiles)
        XCTAssertEqual(config.actions[0].resolvedAppPath, Action.terminalPath)
    }

    func testConfigRoundTripKeepsShortcuts() throws {
        var config = Config.defaults
        config.actions[0].shortcut = Shortcut(keyCode: 45, modifiers: Shortcut.command | Shortcut.option, key: "N")
        let decoded = try JSONDecoder().decode(Config.self, from: JSONEncoder().encode(config))
        XCTAssertEqual(decoded, config)
        XCTAssertEqual(decoded.actions[0].shortcut?.display, "⌥⌘N")
    }

    func testStoreDefaultsWhenEmpty() {
        let defaults = UserDefaults(suiteName: "EasyNewFileTests-\(UUID().uuidString)")!
        let store = SharedStore(defaults: defaults)
        XCTAssertFalse(store.hasConfig)
        XCTAssertEqual(store.watchedFolders, ["/"])
        store.config = Config(actions: [Action(kind: .copyPath)])
        XCTAssertTrue(store.hasConfig)
        XCTAssertEqual(store.config.actions.map(\.kind), [.copyPath])
    }

    func testWatchListSkipsVolumeRootsAndHiddenFolders() {
        let volumes = [URL(fileURLWithPath: "/"), URL(fileURLWithPath: "/Volumes/Work")]
        let folders = WatchList.folders(volumes: volumes) { volume in
            XCTAssertNotEqual(volume.path, "/")
            return ["Docs", ".Trashes", "Code"].map { volume.appendingPathComponent($0) }
        }
        XCTAssertEqual(folders, ["/", "/Volumes/Work/Docs", "/Volumes/Work/Code"])
    }
}

private extension Plan {
    var copiedPaths: [String]? {
        if case let .copy(urls) = self { return urls.map(\.standardizedFileURL.path) }
        return nil
    }
}
