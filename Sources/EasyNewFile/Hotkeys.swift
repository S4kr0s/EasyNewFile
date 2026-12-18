import AppKit
import Carbon.HIToolbox
import EasyKit
import EasyNewFileCore

/// The actions' keyboard shortcuts. They are registered only while Finder is the active app, so they never
/// take a shortcut away from another app. Carbon hot keys need no Accessibility permission.
@MainActor final class Hotkeys {
    private var refs: [EventHotKeyRef] = []
    private var actionsByID: [UInt32: UUID] = [:]
    private var shortcuts: [(UUID, Shortcut)] = []
    private var handler: EventHandlerRef?
    private let onPress: (UUID) -> Void
    /// While the settings record a shortcut, nothing fires.
    var paused = false { didSet { update() } }

    init(onPress: @escaping (UUID) -> Void) {
        self.onPress = onPress
        installHandler()
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.update() }
        }
    }

    func set(_ actions: [Action]) {
        shortcuts = actions.compactMap { action in action.enabled ? action.shortcut.map { (action.id, $0) } : nil }
        update()
    }

    private func update() {
        unregisterAll()
        guard !paused, FinderBridge.finderIsFrontmost else { return }
        defer { if !refs.isEmpty { Diagnostics.logger.notice("Registered \(self.refs.count, privacy: .public) shortcuts") } }
        for (index, entry) in shortcuts.enumerated() {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: OSType(0x454E_4657), id: UInt32(index + 1)) // "ENFW"
            let status = RegisterEventHotKey(UInt32(entry.1.keyCode), Self.carbonModifiers(entry.1.modifiers), id,
                                             GetApplicationEventTarget(), 0, &ref)
            if status == noErr, let ref {
                refs.append(ref)
                actionsByID[id.id] = entry.0
            } else {
                Diagnostics.logger.error("Shortcut not registered: \(status, privacy: .public)")
            }
        }
    }

    private func unregisterAll() {
        refs.forEach { UnregisterEventHotKey($0) }
        refs = []
        actionsByID = [:]
    }

    static func carbonModifiers(_ flags: UInt) -> UInt32 {
        var out: UInt32 = 0
        if flags & Shortcut.command != 0 { out |= UInt32(cmdKey) }
        if flags & Shortcut.option != 0 { out |= UInt32(optionKey) }
        if flags & Shortcut.control != 0 { out |= UInt32(controlKey) }
        if flags & Shortcut.shift != 0 { out |= UInt32(shiftKey) }
        return out
    }

    private func installHandler() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let me = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, event, userData in
            guard let event, let userData else { return OSStatus(eventNotHandledErr) }
            var hotKeyID = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
            let center = Unmanaged<Hotkeys>.fromOpaque(userData).takeUnretainedValue()
            MainActor.assumeIsolated { center.fire(hotKeyID.id) }
            return noErr
        }, 1, &spec, me, &handler)
    }

    private func fire(_ id: UInt32) {
        Diagnostics.logger.notice("Shortcut pressed")
        guard let action = actionsByID[id] else { return }
        onPress(action)
    }
}
