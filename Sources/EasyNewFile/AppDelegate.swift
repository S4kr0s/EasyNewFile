import AppKit
import EasyKit
import EasyNewFileCore
import EasyUpdater
import FinderSync
import ServiceManagement

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let store = SharedStore()
    private lazy var runner = ActionRunner(store: store)
    private lazy var volumes = VolumeWatcher(store: store)
    private let updater = AppUpdater()
    private lazy var hotkeys = Hotkeys { [unowned self] id in self.runShortcut(id) }
    private lazy var model = SettingsModel(store: store) { [unowned self] config in self.hotkeys.set(config.actions) }
    private lazy var settings: SettingsWindowController = {
        let controller = SettingsWindowController(model: model, updater: updater) { [unowned self] in AboutWindow.show(self.about) }
        controller.onRecording = { [unowned self] recording in self.hotkeys.paused = recording }
        return controller
    }()
    private var statusItem: NSStatusItem?
    private var extensionItem: NSMenuItem?

    private var about: AboutInfo {
        AboutInfo(license: "GPL-3.0",
                  repository: URL(string: "https://github.com/S4kr0s/EasyNewFile")!,
                  support: [],
                  diagnosticsFields: { [unowned self] in
                      [DiagnosticsField("Finder extension", FIFinderSyncController.isExtensionEnabled ? "on" : "off"),
                       DiagnosticsField("Actions", "\(self.store.config.actions.count)"),
                       DiagnosticsField("Watched folders", "\(self.store.watchedFolders.count)")]
                  })
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if store.token == nil { store.token = UUID().uuidString }
        let firstLaunch = !store.hasConfig
        if firstLaunch {
            store.config = .defaults
            try? SMAppService.mainApp.register()
        }
        volumes.start()
        SharedStore.postChanged()
        hotkeys.set(store.config.actions)
        setUpStatusItem()
        // Opened from the Finder menu the app only runs the click; opened by hand it shows what's left to set up.
        let launchedByURL = (NSAppleEventManager.shared().currentAppleEvent?.eventID == AEEventID(kAEGetURL))
        if firstLaunch || (!FIFinderSyncController.isExtensionEnabled && !launchedByURL && !isLoginLaunch) {
            settings.show(tab: .general)
        }
    }

    private var isLoginLaunch: Bool {
        NSAppleEventManager.shared().currentAppleEvent?.paramDescriptor(forKeyword: AEKeyword(keyAELaunchedAsLogInItem)) != nil
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settings.show()
        return false
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme == Request.scheme { runner.handle(url) }
    }

    private func runShortcut(_ id: UUID) {
        guard let action = store.config.actions.first(where: { $0.id == id }) else { return }
        guard var context = FinderBridge.currentContext() else {
            let alert = NSAlert()
            alert.messageText = UI.finderNoAnswer.string
            alert.informativeText = UI.finderNoAnswerInfo.string
            NSApp.activate()
            alert.runModal()
            return
        }
        // Like Windows' New menu, a shortcut for a new file uses the open folder even when something is selected.
        if action.kind == .newFile { context.items = [] }
        runner.run(action, in: context)
    }

    // MARK: Menu bar

    private func setUpStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: "EasyNewFile")
        let menu = NSMenu()
        menu.delegate = self
        let ext = NSMenuItem(title: UI.extensionOff.string, action: #selector(openExtensionSettings), keyEquivalent: "")
        ext.target = self
        ext.image = NSImage(systemSymbolName: "exclamationmark.triangle", accessibilityDescription: nil)
        menu.addItem(ext)
        extensionItem = ext
        let settingsItem = NSMenuItem(title: UI.settings.string, action: #selector(showSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)
        menu.addItem(.separator())
        menu.addItem(AboutWindow.menuItem { [unowned self] in self.about })
        menu.addItem(updater.makeMenuItem())
        menu.addItem(Diagnostics.menuItem())
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: UI.quit.string, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        extensionItem?.isHidden = FIFinderSyncController.isExtensionEnabled
    }

    @objc private func showSettings() { settings.show() }
    @objc private func openExtensionSettings() { FIFinderSyncController.showExtensionManagementInterface() }
}
