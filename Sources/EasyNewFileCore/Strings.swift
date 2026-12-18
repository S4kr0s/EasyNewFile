import Foundation

/// English and German text without resource files, so the Finder extension and the app share it.
/// The language is the bundle's first preferred localization (both Info.plists declare en and de).
public enum Language {
    @TaskLocal public static var override: String?
    private static let bundleLanguage = Bundle.main.preferredLocalizations.first ?? "en"
    public static var isGerman: Bool { (override ?? bundleLanguage).lowercased().hasPrefix("de") }
}

public struct Phrase: Sendable, Hashable {
    public let en: String, de: String
    public init(_ en: String, _ de: String) { self.en = en; self.de = de }
    public var string: String { Language.isGerman ? de : en }
    public func callAsFunction(_ args: String...) -> String {
        var out = string
        for arg in args {
            guard let range = out.range(of: "%@") else { break }
            out.replaceSubrange(range, with: arg)
        }
        return out
    }
}

public enum Strings {
    // Default action titles
    public static let newTextFile = Phrase("Text File", "Textdatei")
    public static let newMarkdownFile = Phrase("Markdown File", "Markdown-Datei")
    public static let newWord = Phrase("Word Document", "Word-Dokument")
    public static let newExcel = Phrase("Excel Workbook", "Excel-Arbeitsmappe")
    public static let newPowerPoint = Phrase("PowerPoint Presentation", "PowerPoint-Präsentation")
    public static let copyPath = Phrase("Copy Path", "Pfad kopieren")
    public static let copyFolderPath = Phrase("Copy Path to This Folder", "Pfad dieses Ordners kopieren")
    public static let openTerminal = Phrase("Open Terminal Here", "Terminal hier öffnen")
    public static let openWithChooser = Phrase("Open With…", "Öffnen mit …")
    public static let openWithApp = Phrase("Open with %@", "Mit %@ öffnen")
    public static let newFileWithExtension = Phrase("%@ File", "%@-Datei")

    // Default file names (without extension)
    public static let nameText = Phrase("New Text File", "Neue Textdatei")
    public static let nameMarkdown = Phrase("New Markdown File", "Neue Markdown-Datei")
    public static let nameWord = Phrase("New Word Document", "Neues Word-Dokument")
    public static let nameExcel = Phrase("New Excel Workbook", "Neue Excel-Arbeitsmappe")
    public static let namePowerPoint = Phrase("New PowerPoint Presentation", "Neue PowerPoint-Präsentation")
    public static let nameGeneric = Phrase("New File", "Neue Datei")

    // Menu
    public static let newSubmenu = Phrase("New", "Neu")
    // App messages
    public static let createFailed = Phrase("Couldn't create %@", "%@ konnte nicht erstellt werden")
    public static let openFailed = Phrase("Couldn't open with %@", "Öffnen mit %@ fehlgeschlagen")
    public static let chooseAppTitle = Phrase("Open With", "Öffnen mit")
    public static let chooseAppPrompt = Phrase("Open", "Öffnen")
    public static let toolbarTip = Phrase("New file and more for this folder", "Neue Datei und mehr für diesen Ordner")
}
