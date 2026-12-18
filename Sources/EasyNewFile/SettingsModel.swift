import AppKit
import ApplicationServices
import EasyNewFileCore
import FinderSync
import ServiceManagement

enum PermissionState { case allowed, denied, unknown }

/// The settings window's state. Every change is saved at once and the Finder extension is told.
@MainActor final class SettingsModel: ObservableObject {
    private let store: SharedStore
    private let onChange: (Config) -> Void

    @Published var config: Config {
        didSet {
            guard config != oldValue else { return }
            store.config = config
            SharedStore.postChanged()
            onChange(config)
        }
    }
    @Published var selection: UUID?
    @Published var tab = SettingsTab.actions
    @Published private(set) var extensionEnabled = false
    @Published private(set) var accessibility = PermissionState.unknown
    @Published private(set) var automation = PermissionState.unknown
    @Published private(set) var launchAtLogin = false

    init(store: SharedStore, onChange: @escaping (Config) -> Void) {
        self.store = store
        self.onChange = onChange
        config = store.config
        selection = config.actions.first?.id
    }

    func refresh() {
        extensionEnabled = FIFinderSyncController.isExtensionEnabled
        accessibility = AXIsProcessTrusted() ? .allowed : .denied
        launchAtLogin = SMAppService.mainApp.status == .enabled
        Task.detached {
            let state = Self.automationState(ask: false)
            await MainActor.run { self.automation = state }
        }
    }

    // MARK: Actions

    func binding(for id: UUID) -> Action? { config.actions.first { $0.id == id } }

    func update(_ action: Action) {
        guard let index = config.actions.firstIndex(where: { $0.id == action.id }) else { return }
        config.actions[index] = action
    }

    func add(_ action: Action) {
        let index = selection.flatMap { id in config.actions.firstIndex { $0.id == id } }.map { $0 + 1 } ?? config.actions.count
        config.actions.insert(action, at: index)
        selection = action.id
    }

    func removeSelected() {
        guard let id = selection, let index = config.actions.firstIndex(where: { $0.id == id }) else { return }
        config.actions.remove(at: index)
        selection = config.actions.indices.contains(index) ? config.actions[index].id : config.actions.last?.id
    }

    func move(from source: IndexSet, to destination: Int) {
        config.actions.move(fromOffsets: source, toOffset: destination)
    }

    func resetActions() {
        config.actions = Config.defaults.actions
        selection = config.actions.first?.id
    }

    /// Another enabled action with the same shortcut.
    func conflict(for action: Action) -> Action? {
        guard let shortcut = action.shortcut else { return nil }
        return config.actions.first { $0.id != action.id && $0.enabled && $0.shortcut?.keyCode == shortcut.keyCode && $0.shortcut?.modifiers == shortcut.modifiers }
    }

    // MARK: System

    func openExtensionSettings() { FIFinderSyncController.showExtensionManagementInterface() }

    func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        if !AXIsProcessTrustedWithOptions(options) { openPrivacy("Privacy_Accessibility") }
    }

    func requestAutomation() {
        Task.detached {
            let state = Self.automationState(ask: true)
            await MainActor.run {
                self.automation = state
                if state != .allowed { self.openPrivacy("Privacy_Automation") }
            }
        }
    }

    func openPrivacy(_ anchor: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)") { NSWorkspace.shared.open(url) }
    }

    func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            NSAlert(error: error).runModal()
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    /// Whether this app may send Apple events to Finder. Blocks while the system asks, so call it off the main thread.
    nonisolated static func automationState(ask: Bool) -> PermissionState {
        let target = NSAppleEventDescriptor(bundleIdentifier: "com.apple.finder")
        guard let desc = target.aeDesc else { return .unknown }
        let status = AEDeterminePermissionToAutomateTarget(desc, typeWildCard, typeWildCard, ask)
        switch Int(status) {
        case Int(noErr): return .allowed
        case -1743: return .denied   // errAEEventNotPermitted
        default: return .unknown     // -1744 not asked yet, -600 Finder not running
        }
    }
}
