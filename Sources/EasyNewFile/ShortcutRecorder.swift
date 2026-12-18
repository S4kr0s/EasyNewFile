import AppKit
import Carbon.HIToolbox
import EasyNewFileCore
import SwiftUI

/// A button that records a shortcut: click, press the keys. Esc cancels, Delete clears.
struct ShortcutRecorder: View {
    @Binding var shortcut: Shortcut?
    var onRecording: (Bool) -> Void = { _ in }
    @State private var recording = false
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: 6) {
            Button(action: toggle) {
                Text(recording ? UI.pressShortcut.string : shortcut?.display ?? UI.recordShortcut.string)
                    .frame(minWidth: 120)
                    .foregroundStyle(recording || shortcut == nil ? .secondary : .primary)
            }
            if shortcut != nil && !recording {
                Button { shortcut = nil } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.borderless).foregroundStyle(.secondary).help(UI.clearShortcut.string)
            }
        }
        .onDisappear(perform: stop)
    }

    private func toggle() { recording ? stop() : start() }

    private func start() {
        recording = true
        onRecording(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let code = Int(event.keyCode)
            if code == kVK_Escape { stop(); return nil }
            if code == kVK_Delete || code == kVK_ForwardDelete { shortcut = nil; stop(); return nil }
            let flags = event.modifierFlags.intersection([.command, .option, .control, .shift])
            let isFunctionKey = Self.functionKeys[code] != nil
            // Without ⌘, ⌥ or ⌃ a shortcut would block typing in Finder (renaming, search), except F-keys.
            guard isFunctionKey || !flags.intersection([.command, .option, .control]).isEmpty else { NSSound.beep(); return nil }
            shortcut = Shortcut(keyCode: UInt16(code), modifiers: flags.rawValue, key: Self.keyName(event))
            stop()
            return nil
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        if recording { onRecording(false) }
        recording = false
    }

    static let functionKeys: [Int: String] = [
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8",
        kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12", kVK_F13: "F13", kVK_F14: "F14", kVK_F15: "F15",
    ]

    static func keyName(_ event: NSEvent) -> String {
        let code = Int(event.keyCode)
        if let name = functionKeys[code] { return name }
        let special: [Int: String] = [
            kVK_Return: "↩", kVK_Tab: "⇥", kVK_Space: UI.space.string, kVK_LeftArrow: "←", kVK_RightArrow: "→",
            kVK_UpArrow: "↑", kVK_DownArrow: "↓", kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        ]
        if let name = special[code] { return name }
        return (event.charactersIgnoringModifiers ?? "?").uppercased()
    }
}
