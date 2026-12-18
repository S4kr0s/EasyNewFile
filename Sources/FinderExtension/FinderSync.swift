import Cocoa
import FinderSync
import EasyNewFileCore
import os

private let log = Logger(subsystem: "de.sakros.EasyNewFile", category: "finder")

/// Builds the right-click and toolbar menus from the shared config and forwards each click to the app.
/// It runs sandboxed: it never touches files itself.
@objc(EasyNewFileFinderSync)
final class FinderSync: FIFinderSync {
    private let store = SharedStore()
    /// Menu item tags point into this list, filled each time a menu is built.
    private static var menuActions: [UUID] = []
    /// Whether the last menu was for empty space or the toolbar (so a click ignores any selection).
    private static var menuIsForFolder = false

    override init() {
        super.init()
        updateDirectories()
        let observer = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), observer, { _, observer, _, _, _ in
            guard let observer else { return }
            let me = Unmanaged<FinderSync>.fromOpaque(observer).takeUnretainedValue()
            DispatchQueue.main.async { me.updateDirectories() }
        }, SharedStore.changedNotification as CFString, nil, .deliverImmediately)
    }

    private func updateDirectories() {
        let urls = Set(store.watchedFolders.map { URL(fileURLWithPath: $0, isDirectory: true) })
        FIFinderSyncController.default().directoryURLs = urls
        log.notice("Watching \(urls.count, privacy: .public) folders")
    }

    // MARK: Toolbar button: works in any folder, including the top of an external drive.

    override var toolbarItemName: String { "EasyNewFile" }
    override var toolbarItemToolTip: String { Strings.toolbarTip.string }
    override var toolbarItemImage: NSImage {
        NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: "EasyNewFile") ?? NSImage()
    }

    // MARK: Menus

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        let controller = FIFinderSyncController.default()
        let context: Context
        switch menuKind {
        case .contextualMenuForContainer, .toolbarItemMenu:
            // Outside the watched folders (the top of a drive) Finder doesn't say which folder is open; the
            // app then asks Finder itself. Any folder stands in for deciding what to show.
            context = Context(folder: controller.targetedURL() ?? URL(fileURLWithPath: "/"), items: [])
            Self.menuIsForFolder = true
        case .contextualMenuForItems:
            context = Context(folder: controller.targetedURL(), items: controller.selectedItemURLs() ?? [])
            Self.menuIsForFolder = false
        default:
            return nil
        }
        let config = store.config
        let shown = config.actions.filter { Planner.isShown($0, in: context) }
        Self.menuActions = shown.map(\.id)
        let menu = NSMenu(title: "")
        let newFiles = shown.filter { $0.kind == .newFile }
        let grouped = config.groupNewFiles && newFiles.count > 1
        if grouped {
            let sub = NSMenu(title: Strings.newSubmenu.string)
            for action in newFiles { sub.addItem(item(for: action, tag: shown.firstIndex(of: action)!, icons: config.showIcons)) }
            let parent = NSMenuItem(title: Strings.newSubmenu.string, action: nil, keyEquivalent: "")
            if config.showIcons { parent.image = Self.symbol("doc.badge.plus") }
            parent.submenu = sub
            menu.addItem(parent)
        }
        for (index, action) in shown.enumerated() where !(grouped && action.kind == .newFile) {
            menu.addItem(item(for: action, tag: index, icons: config.showIcons))
        }
        return menu
    }

    private func item(for action: Action, tag: Int, icons: Bool) -> NSMenuItem {
        let item = NSMenuItem(title: action.displayTitle, action: #selector(run(_:)), keyEquivalent: "")
        item.tag = tag
        item.target = self
        if icons { item.image = icon(for: action) }
        return item
    }

    /// Finder draws menu images as templates, so colored file and app icons would turn into black shapes.
    /// SF Symbols marked as templates follow the menu's light or dark look.
    private func icon(for action: Action) -> NSImage? {
        switch action.kind {
        case .newFile:
            switch action.fileExtension.lowercased() {
            case "txt": return Self.symbol("doc.text")
            case "md", "markdown": return Self.symbol("number")
            case "docx", "doc", "rtf", "pages": return Self.symbol("doc.richtext")
            case "xlsx", "xls", "csv", "numbers": return Self.symbol("tablecells")
            case "pptx", "ppt", "key": return Self.symbol("rectangle.on.rectangle")
            case "json", "html", "xml", "swift", "py", "js", "ts", "sh": return Self.symbol("chevron.left.forwardslash.chevron.right")
            default: return Self.symbol("doc")
            }
        case .openTerminal: return Self.symbol("terminal")
        case .openWith: return Self.symbol("arrow.up.forward.app")
        case .copyPath: return Self.symbol("doc.on.clipboard")
        case .copyFolderPath: return Self.symbol("folder")
        case .openWithChooser: return Self.symbol("square.grid.2x2")
        }
    }

    /// Finder gets the menu as a copy and ignores isTemplate, so a template symbol stays black in dark mode.
    /// Draw each symbol as a bitmap in the menu text colour of the current appearance instead.
    private static func symbol(_ name: String) -> NSImage? {
        guard let base = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 13, weight: .regular)) else { return nil }
        let color = isDark ? NSColor(white: 1, alpha: 0.88) : NSColor(white: 0, alpha: 0.8)
        let size = base.size, scale: CGFloat = 2
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale), pixelsHigh: Int(size.height * scale),
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        let rect = NSRect(origin: .zero, size: size)
        base.draw(in: rect)
        color.set()
        rect.fill(using: .sourceAtop)
        NSGraphicsContext.restoreGraphicsState()
        let image = NSImage(size: size)
        image.addRepresentation(rep)
        return image
    }

    private static var isDark: Bool {
        if let app = NSApp { return app.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }
        return UserDefaults.standard.string(forKey: "AppleInterfaceStyle") == "Dark"
    }

    @objc private func run(_ sender: NSMenuItem) {
        let controller = FIFinderSyncController.default()
        guard Self.menuActions.indices.contains(sender.tag) else { return }
        let id = Self.menuActions[sender.tag]
        // A click on empty space or the toolbar works on the folder; Finder may still report a selection.
        let items = Self.menuIsForFolder ? [] : controller.selectedItemURLs() ?? []
        let context = Context(folder: controller.targetedURL(), items: items)
        guard let token = store.token,
              let url = Request(token: token, actionID: id, context: context).url else {
            log.error("No request token; is EasyNewFile installed and opened once?")
            openApp()
            return
        }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        NSWorkspace.shared.open(url, configuration: configuration) { _, error in
            if let error { log.error("Could not hand the click to the app: \(error.localizedDescription, privacy: .public)") }
        }
    }

    private func openApp() {
        let app = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        NSWorkspace.shared.openApplication(at: app, configuration: NSWorkspace.OpenConfiguration())
    }
}
