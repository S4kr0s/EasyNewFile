import Foundation

/// A keyboard shortcut: a virtual key code plus device-independent modifier flags (NSEvent.ModifierFlags raw values).
public struct Shortcut: Codable, Hashable, Sendable {
    public var keyCode: UInt16
    public var modifiers: UInt
    /// The key as shown to the user, for example "N" or "F5".
    public var key: String

    public init(keyCode: UInt16, modifiers: UInt, key: String) {
        self.keyCode = keyCode; self.modifiers = modifiers; self.key = key
    }

    public static let command: UInt = 1 << 20, option: UInt = 1 << 19, control: UInt = 1 << 18, shift: UInt = 1 << 17

    public var display: String {
        var s = ""
        if modifiers & Self.control != 0 { s += "⌃" }
        if modifiers & Self.option != 0 { s += "⌥" }
        if modifiers & Self.shift != 0 { s += "⇧" }
        if modifiers & Self.command != 0 { s += "⌘" }
        return s + key
    }
}

public struct Action: Codable, Identifiable, Hashable, Sendable {
    public enum Kind: String, Codable, CaseIterable, Sendable {
        /// Creates a file in the folder, empty or copied from a template.
        case newFile
        /// Copies the paths of the selected items.
        case copyPath
        /// Copies the path of the folder: the open folder, or the one holding the selection.
        case copyFolderPath
        /// Opens the folder in a terminal app (Terminal by default).
        case openTerminal
        /// Opens the folder or the selection in a chosen app.
        case openWith
        /// Asks which app to open the selection (or the folder) with.
        case openWithChooser
    }

    /// What an Open With action hands to the app when items are selected.
    public enum Target: String, Codable, Sendable {
        /// The selected folder, or the folder holding the selected files.
        case folder
        /// The selected items themselves.
        case selection
    }

    public var id: UUID
    public var kind: Kind
    /// Shown in the menu. Empty means the automatic title.
    public var title: String
    public var enabled: Bool
    public var shortcut: Shortcut?
    /// newFile: extension without the dot ("txt").
    public var fileExtension: String
    /// newFile: name without the extension. Empty means the automatic name.
    public var fileName: String
    /// newFile: a template bundled with the app ("Empty.docx"). Empty means none.
    public var bundledTemplate: String
    /// newFile: a template file the user picked. Wins over bundledTemplate. Empty means none.
    public var templatePath: String
    /// openWith and openTerminal: the app's path. Empty for openTerminal means Terminal.
    public var appPath: String
    public var target: Target
    /// Shown when right-clicking empty space in a folder.
    public var showOnBackground: Bool
    /// Shown when right-clicking selected items.
    public var showOnItems: Bool

    public init(id: UUID = UUID(), kind: Kind, title: String = "", enabled: Bool = true, shortcut: Shortcut? = nil,
                fileExtension: String = "", fileName: String = "", bundledTemplate: String = "", templatePath: String = "",
                appPath: String = "", target: Target = .folder, showOnBackground: Bool = true, showOnItems: Bool = true) {
        self.id = id; self.kind = kind; self.title = title; self.enabled = enabled; self.shortcut = shortcut
        self.fileExtension = fileExtension; self.fileName = fileName; self.bundledTemplate = bundledTemplate
        self.templatePath = templatePath; self.appPath = appPath; self.target = target
        self.showOnBackground = showOnBackground; self.showOnItems = showOnItems
    }

    // Missing keys get defaults, so settings written by an older version still load.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        kind = try c.decode(Kind.self, forKey: .kind)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        shortcut = try c.decodeIfPresent(Shortcut.self, forKey: .shortcut)
        fileExtension = try c.decodeIfPresent(String.self, forKey: .fileExtension) ?? ""
        fileName = try c.decodeIfPresent(String.self, forKey: .fileName) ?? ""
        bundledTemplate = try c.decodeIfPresent(String.self, forKey: .bundledTemplate) ?? ""
        templatePath = try c.decodeIfPresent(String.self, forKey: .templatePath) ?? ""
        appPath = try c.decodeIfPresent(String.self, forKey: .appPath) ?? ""
        target = try c.decodeIfPresent(Target.self, forKey: .target) ?? .folder
        showOnBackground = try c.decodeIfPresent(Bool.self, forKey: .showOnBackground) ?? true
        showOnItems = try c.decodeIfPresent(Bool.self, forKey: .showOnItems) ?? true
    }

    public static let terminalPath = "/System/Applications/Utilities/Terminal.app"

    /// The app an openWith or openTerminal action uses.
    public var resolvedAppPath: String {
        kind == .openTerminal && appPath.isEmpty ? Self.terminalPath : appPath
    }

    public var appName: String {
        let path = resolvedAppPath
        guard !path.isEmpty else { return "?" }
        return FileManager.default.displayName(atPath: path).replacingOccurrences(of: ".app", with: "")
    }

    public var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty { return trimmed }
        switch kind {
        case .newFile:
            switch fileExtension.lowercased() {
            case "txt": return Strings.newTextFile.string
            case "md": return Strings.newMarkdownFile.string
            case "docx": return Strings.newWord.string
            case "xlsx": return Strings.newExcel.string
            case "pptx": return Strings.newPowerPoint.string
            default: return Strings.newFileWithExtension(fileExtension.uppercased())
            }
        case .copyPath: return Strings.copyPath.string
        case .copyFolderPath: return Strings.copyFolderPath.string
        case .openTerminal: return appPath.isEmpty ? Strings.openTerminal.string : Strings.openWithApp(appName)
        case .openWith: return Strings.openWithApp(appName)
        case .openWithChooser: return Strings.openWithChooser.string
        }
    }

    /// The file name without extension a newFile action starts from.
    public var baseFileName: String {
        let trimmed = fileName.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty { return trimmed }
        switch fileExtension.lowercased() {
        case "txt": return Strings.nameText.string
        case "md": return Strings.nameMarkdown.string
        case "docx": return Strings.nameWord.string
        case "xlsx": return Strings.nameExcel.string
        case "pptx": return Strings.namePowerPoint.string
        default: return Strings.nameGeneric.string
        }
    }

    /// copyPath needs a selection; everything else also works on the open folder.
    public var worksOnBackground: Bool { kind != .copyPath }
}

public struct Config: Codable, Equatable, Sendable {
    public var actions: [Action]
    /// Put the newFile actions in a "New" submenu.
    public var groupNewFiles: Bool
    /// Select the new file and start renaming it (needs Accessibility).
    public var renameAfterCreating: Bool
    /// Show file type and app icons in the Finder menu.
    public var showIcons: Bool

    public init(actions: [Action], groupNewFiles: Bool = true, renameAfterCreating: Bool = true, showIcons: Bool = true) {
        self.actions = actions; self.groupNewFiles = groupNewFiles
        self.renameAfterCreating = renameAfterCreating; self.showIcons = showIcons
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        actions = try c.decodeIfPresent([Action].self, forKey: .actions) ?? Config.defaults.actions
        groupNewFiles = try c.decodeIfPresent(Bool.self, forKey: .groupNewFiles) ?? true
        renameAfterCreating = try c.decodeIfPresent(Bool.self, forKey: .renameAfterCreating) ?? true
        showIcons = try c.decodeIfPresent(Bool.self, forKey: .showIcons) ?? true
    }

    public static var defaults: Config {
        Config(actions: [
            Action(kind: .newFile, fileExtension: "txt"),
            Action(kind: .newFile, fileExtension: "md"),
            Action(kind: .newFile, fileExtension: "docx", bundledTemplate: "Empty.docx"),
            Action(kind: .newFile, fileExtension: "xlsx", bundledTemplate: "Empty.xlsx"),
            Action(kind: .newFile, fileExtension: "pptx", bundledTemplate: "Empty.pptx"),
            Action(kind: .copyPath, showOnBackground: false),
            Action(kind: .copyFolderPath),
            Action(kind: .openTerminal),
            Action(kind: .openWithChooser, target: .selection),
        ])
    }
}
