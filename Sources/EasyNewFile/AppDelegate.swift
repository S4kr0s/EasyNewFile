import AppKit
import EasyKit
import EasyNewFileCore
import EasyUpdater

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = SharedStore()
    lazy var runner = ActionRunner(store: store)
    private lazy var volumes = VolumeWatcher(store: store)
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if store.token == nil { store.token = UUID().uuidString }
        if !store.hasConfig { store.config = .defaults }
        volumes.start()
        SharedStore.postChanged()
        setUpStatusItem()
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls where url.scheme == Request.scheme { runner.handle(url) }
    }

    private func setUpStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: "EasyNewFile")
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        item.menu = menu
        statusItem = item
    }
}
