import Foundation

/// Where the user right-clicked or pressed a shortcut.
public struct Context: Equatable, Sendable {
    /// The folder the Finder window shows (or the Desktop).
    public var folder: URL?
    /// The selected items; empty for a click on empty space.
    public var items: [URL]

    public init(folder: URL?, items: [URL]) { self.folder = folder; self.items = items }

    public var isBackground: Bool { items.isEmpty }

    static func isDirectory(_ url: URL) -> Bool {
        var dir: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &dir) && dir.boolValue
            && url.pathExtension.lowercased() != "app"
    }

    /// The one selected folder, if the selection is exactly one folder.
    public var singleSelectedFolder: URL? {
        items.count == 1 && Self.isDirectory(items[0]) ? items[0] : nil
    }

    /// The folder an action that works "here" uses: a single selected folder, else the folder holding the
    /// selection, else the open folder.
    public var workingFolder: URL? {
        if let folder = singleSelectedFolder { return folder }
        if let first = items.first { return first.deletingLastPathComponent() }
        return folder
    }
}

/// What running an action comes down to.
public enum Plan: Equatable, Sendable {
    case create(folder: URL, baseName: String, fileExtension: String, template: URL?)
    case copy([URL])
    case open([URL], app: URL)
    case chooseApp([URL])
}

public enum Planner {
    /// Whether the Finder menu shows the action in this context.
    public static func isShown(_ action: Action, in context: Context) -> Bool {
        guard action.enabled else { return false }
        if context.isBackground {
            return action.showOnBackground && action.worksOnBackground && context.folder != nil
        }
        guard action.showOnItems else { return false }
        // A new file goes into a selected folder; with files selected it would be a surprise.
        if action.kind == .newFile { return context.singleSelectedFolder != nil }
        return true
    }

    /// What the action does here, or nil when it has nothing to work on. `templates` is the app's folder of
    /// bundled templates.
    public static func plan(_ action: Action, in context: Context, templates: URL?) -> Plan? {
        switch action.kind {
        case .newFile:
            let folder = context.isBackground ? context.folder : context.singleSelectedFolder ?? context.workingFolder
            guard let folder else { return nil }
            var template: URL?
            if !action.templatePath.isEmpty { template = URL(fileURLWithPath: action.templatePath) }
            else if !action.bundledTemplate.isEmpty, let templates { template = templates.appendingPathComponent(action.bundledTemplate) }
            let ext = action.fileExtension.trimmingCharacters(in: CharacterSet(charactersIn: ". "))
            return .create(folder: folder, baseName: action.baseFileName, fileExtension: ext, template: template)
        case .copyPath:
            return context.items.isEmpty ? nil : .copy(context.items)
        case .copyFolderPath:
            let folder = context.isBackground ? context.folder : context.items.first?.deletingLastPathComponent()
            return folder.map { .copy([$0]) }
        case .openTerminal:
            guard let folder = context.workingFolder else { return nil }
            return .open([folder], app: URL(fileURLWithPath: action.resolvedAppPath))
        case .openWith:
            guard !action.appPath.isEmpty, let targets = targets(of: action, in: context) else { return nil }
            return .open(targets, app: URL(fileURLWithPath: action.appPath))
        case .openWithChooser:
            return targets(of: action, in: context).map { .chooseApp($0) }
        }
    }

    private static func targets(of action: Action, in context: Context) -> [URL]? {
        if context.isBackground { return context.folder.map { [$0] } }
        switch action.target {
        case .selection: return context.items
        case .folder: return context.workingFolder.map { [$0] }
        }
    }

    /// "Name.ext", or "Name 2.ext", "Name 3.ext" … when taken. `exists` is injectable for tests.
    public static func uniqueURL(in folder: URL, baseName: String, fileExtension: String,
                                 exists: (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path) }) -> URL {
        func make(_ name: String) -> URL {
            let file = fileExtension.isEmpty ? name : "\(name).\(fileExtension)"
            return folder.appendingPathComponent(file, isDirectory: false)
        }
        let first = make(baseName)
        if !exists(first) { return first }
        var n = 2
        while exists(make("\(baseName) \(n)")) { n += 1 }
        return make("\(baseName) \(n)")
    }

    /// The text Copy Path puts on the clipboard: one path per line.
    public static func clipboardText(for urls: [URL]) -> String {
        urls.map { $0.path }.joined(separator: "\n")
    }
}

/// A click in the Finder menu, handed from the sandboxed extension to the app as an easynewfile:// URL.
public struct Request: Equatable, Sendable {
    public static let scheme = "easynewfile"
    public var token: String
    public var actionID: UUID
    public var context: Context

    public init(token: String, actionID: UUID, context: Context) {
        self.token = token; self.actionID = actionID; self.context = context
    }

    public var url: URL? {
        var c = URLComponents()
        c.scheme = Self.scheme; c.host = "run"
        var query = [URLQueryItem(name: "token", value: token), URLQueryItem(name: "action", value: actionID.uuidString)]
        if let folder = context.folder { query.append(URLQueryItem(name: "folder", value: folder.path)) }
        query += context.items.map { URLQueryItem(name: "item", value: $0.path) }
        c.queryItems = query
        return c.url
    }

    public init?(url: URL) {
        guard url.scheme == Self.scheme, url.host == "run",
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        func values(_ name: String) -> [String] { items.filter { $0.name == name }.compactMap(\.value) }
        guard let token = values("token").first, let id = values("action").first.flatMap(UUID.init(uuidString:)) else { return nil }
        let folder = values("folder").first.map { URL(fileURLWithPath: $0, isDirectory: true) }
        let selected = values("item").map { URL(fileURLWithPath: $0) }
        self.init(token: token, actionID: id, context: Context(folder: folder, items: selected))
    }
}
