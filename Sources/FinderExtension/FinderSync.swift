import Cocoa
import FinderSync
import EasyNewFileCore
import UniformTypeIdentifiers
import os

private let log = Logger(subsystem: "de.sakros.EasyNewFile", category: "finder")

/// Builds the right-click and toolbar menus from the shared config and forwards each click to the app.
/// It runs sandboxed: it never touches files itself.
@objc(EasyNewFileFinderSync)
final class FinderSync: FIFinderSync {
    private let store = SharedStore()
    /// Menu item tags point into this list, filled each time a menu is built.
    private static var menuActions: [UUID] = []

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
            context = Context(folder: controller.targetedURL(), items: [])
        case .contextualMenuForItems:
            context = Context(folder: controller.targetedURL(), items: controller.selectedItemURLs() ?? [])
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
            if config.showIcons { parent.image = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: nil) }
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

    private func icon(for action: Action) -> NSImage? {
        let image: NSImage?
        switch action.kind {
        case .newFile:
            image = NSWorkspace.shared.icon(for: UTType(filenameExtension: action.fileExtension) ?? .data)
        case .openWith, .openTerminal:
            image = NSWorkspace.shared.icon(forFile: action.resolvedAppPath)
        case .copyPath, .copyFolderPath:
            image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: nil)
        case .openWithChooser:
            image = NSImage(systemSymbolName: "arrow.up.forward.app", accessibilityDescription: nil)
        }
        image?.size = NSSize(width: 16, height: 16)
        return image
    }

    @objc private func run(_ sender: NSMenuItem) {
        let controller = FIFinderSyncController.default()
        guard Self.menuActions.indices.contains(sender.tag) else { return }
        let id = Self.menuActions[sender.tag]
        let items = controller.selectedItemURLs() ?? []
        let folder = controller.targetedURL()
        // A click on empty space has no selection; Finder may still report the previously selected items.
        let context = Context(folder: folder, items: items.contains(where: { $0 == folder }) ? [] : items)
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
