import EasyNewFileCore

/// The app's own text, English and German.
enum UI {
    // Menu bar
    static let settings = Phrase("Settings…", "Einstellungen …")
    static let quit = Phrase("Quit EasyNewFile", "EasyNewFile beenden")
    static let extensionOff = Phrase("Finder Extension Is Off…", "Finder-Erweiterung ist aus …")

    // Window
    static let settingsTitle = Phrase("EasyNewFile Settings", "EasyNewFile-Einstellungen")
    static let actionsTab = Phrase("Actions", "Aktionen")
    static let generalTab = Phrase("General", "Allgemein")

    // Action list
    static let add = Phrase("Add", "Hinzufügen")
    static let remove = Phrase("Remove", "Entfernen")
    static let addNewFile = Phrase("New File Type", "Neuer Dateityp")
    static let addOpenWith = Phrase("Open With an App", "Mit einer App öffnen")
    static let addTerminal = Phrase("Open in Terminal", "Im Terminal öffnen")
    static let addCopyPath = Phrase("Copy Path", "Pfad kopieren")
    static let addCopyFolderPath = Phrase("Copy Folder Path", "Ordnerpfad kopieren")
    static let addChooser = Phrase("Open With… (choose each time)", "Öffnen mit … (jedes Mal wählen)")
    static let noSelection = Phrase("Select an action to edit it.", "Wähle eine Aktion aus, um sie zu bearbeiten.")
    static let dragToReorder = Phrase("Drag to change the order in the menu.", "Ziehen ändert die Reihenfolge im Menü.")

    // Editor
    static let title = Phrase("Title", "Titel")
    static let automatic = Phrase("Automatic: %@", "Automatisch: %@")
    static let fileExtension = Phrase("File extension", "Dateiendung")
    static let fileName = Phrase("File name", "Dateiname")
    static let template = Phrase("Template", "Vorlage")
    static let templateNone = Phrase("None (empty file)", "Keine (leere Datei)")
    static let templateBundled = Phrase("Built-in empty document", "Eingebautes leeres Dokument")
    static let chooseTemplate = Phrase("Choose File…", "Datei wählen …")
    static let clearTemplate = Phrase("Use Empty File", "Leere Datei verwenden")
    static let templateHelp = Phrase("New files are copies of the template. Without one they are empty.",
                                   "Neue Dateien sind Kopien der Vorlage. Ohne Vorlage sind sie leer.")
    static let app = Phrase("App", "App")
    static let chooseApp = Phrase("Choose App…", "App wählen …")
    static let noApp = Phrase("No app chosen", "Keine App gewählt")
    static let useTerminal = Phrase("Use Terminal", "Terminal verwenden")
    static let opens = Phrase("With items selected, open", "Bei Auswahl öffnen")
    static let opensFolder = Phrase("Their folder", "Ihren Ordner")
    static let opensSelection = Phrase("The selected items", "Die ausgewählten Objekte")
    static let showIn = Phrase("Show when right-clicking", "Zeigen beim Rechtsklick auf")
    static let showOnBackground = Phrase("Empty space in a folder", "Leeren Bereich im Ordner")
    static let showOnItems = Phrase("Selected items", "Ausgewählte Objekte")
    static let newFileItemsHelp = Phrase("On a selected folder, the file is created inside it.",
                                       "Bei einem ausgewählten Ordner wird die Datei darin erstellt.")
    static let shortcut = Phrase("Keyboard shortcut", "Tastenkürzel")
    static let shortcutHelp = Phrase("Works while Finder is the active app.", "Funktioniert, solange der Finder aktiv ist.")
    static let shortcutConflict = Phrase("Also used by “%@”.", "Auch von „%@“ verwendet.")
    static let recordShortcut = Phrase("Record Shortcut", "Kürzel aufnehmen")
    static let pressShortcut = Phrase("Press keys…", "Tasten drücken …")
    static let clearShortcut = Phrase("Remove shortcut", "Kürzel entfernen")
    static let space = Phrase("Space", "Leertaste")
    static let enabled = Phrase("Show this action", "Diese Aktion zeigen")

    // General
    static let finderExtension = Phrase("Finder extension", "Finder-Erweiterung")
    static let extensionOn = Phrase("On", "Ein")
    static let extensionIsOff = Phrase("Off", "Aus")
    static let extensionHelp = Phrase("Adds the actions to Finder's right-click menu and toolbar. Turn on “EasyNewFile” under File Providers & Finder extensions.",
                                    "Fügt die Aktionen zum Rechtsklick-Menü und zur Symbolleiste des Finders hinzu. Schalte „EasyNewFile“ unter den Finder-Erweiterungen ein.")
    static let openExtensionSettings = Phrase("Open Extension Settings", "Erweiterungseinstellungen öffnen")
    static let drivesHelp = Phrase("On external drives the right-click menu works inside folders, not at the very top of the drive, so the drive keeps its own icon in the sidebar. The toolbar button and the shortcuts work everywhere.",
                                 "Auf externen Laufwerken erscheint das Rechtsklick-Menü in Ordnern, nicht ganz oben auf dem Laufwerk. So behält das Laufwerk in der Seitenleiste sein eigenes Symbol. Symbolleisten-Taste und Tastenkürzel funktionieren überall.")
    static let toolbarHelp = Phrase("Toolbar button: in Finder choose View > Customize Toolbar and drag EasyNewFile into the toolbar.",
                                  "Symbolleisten-Taste: Im Finder Darstellung > Symbolleiste anpassen wählen und EasyNewFile in die Symbolleiste ziehen.")
    static let permissions = Phrase("Permissions", "Berechtigungen")
    static let automation = Phrase("Control Finder", "Finder steuern")
    static let automationHelp = Phrase("Shortcuts and the toolbar button ask Finder which folder is open.",
                                     "Tastenkürzel und Symbolleisten-Taste fragen den Finder, welcher Ordner offen ist.")
    static let accessibility = Phrase("Accessibility", "Bedienungshilfen")
    static let accessibilityHelp = Phrase("Lets EasyNewFile press Return in Finder so a new file's name is ready to edit.",
                                        "Erlaubt EasyNewFile, im Finder Return zu drücken, damit der Name einer neuen Datei gleich bearbeitet werden kann.")
    static let allowed = Phrase("Allowed", "Erlaubt")
    static let notAllowed = Phrase("Not allowed", "Nicht erlaubt")
    static let notAskedYet = Phrase("Not asked yet", "Noch nicht gefragt")
    static let allow = Phrase("Allow…", "Erlauben …")
    static let openPrivacySettings = Phrase("Open Privacy Settings", "Datenschutz-Einstellungen öffnen")
    static let menu = Phrase("Finder menu", "Finder-Menü")
    static let groupNewFiles = Phrase("Put new file types in a “New” submenu", "Neue Dateitypen im Untermenü „Neu“ zeigen")
    static let showIcons = Phrase("Show icons", "Symbole zeigen")
    static let renameAfterCreating = Phrase("Start renaming a new file right away", "Neue Datei gleich umbenennen")
    static let renameNeedsAccessibility = Phrase("Needs Accessibility (above).", "Braucht Bedienungshilfen (oben).")
    static let appSection = Phrase("App", "App")
    static let launchAtLogin = Phrase("Open at login", "Bei der Anmeldung öffnen")
    static let launchAtLoginHelp = Phrase("Needed for the keyboard shortcuts. The Finder menu starts the app by itself.",
                                        "Nötig für die Tastenkürzel. Das Finder-Menü startet die App von selbst.")
    static let updates = Phrase("Updates", "Updates")
    static let about = Phrase("About EasyNewFile", "Über EasyNewFile")
    static let resetActions = Phrase("Reset Actions…", "Aktionen zurücksetzen …")
    static let resetQuestion = Phrase("Reset all actions to the defaults?", "Alle Aktionen auf die Standards zurücksetzen?")
    static let resetInfo = Phrase("Your own actions and shortcuts are removed.", "Eigene Aktionen und Tastenkürzel werden entfernt.")
    static let reset = Phrase("Reset", "Zurücksetzen")
    static let cancel = Phrase("Cancel", "Abbrechen")
    static let finderNoAnswer = Phrase("Finder didn't say which folder is open", "Der Finder hat nicht verraten, welcher Ordner offen ist")
    static let finderNoAnswerInfo = Phrase("Allow EasyNewFile to control Finder in System Settings > Privacy & Security > Automation.",
                                         "Erlaube EasyNewFile, den Finder zu steuern: Systemeinstellungen > Datenschutz & Sicherheit > Automation.")
}
