import AppKit
import ApplicationServices
import EasyKit
import EasyNewFileCore

/// Talks to Finder for the keyboard shortcuts (which folder and selection) and after creating a file
/// (select it and start renaming).
@MainActor enum FinderBridge {
    static let finderID = "com.apple.finder"

    static var finderIsFrontmost: Bool {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier == finderID
    }

    /// The front Finder window's folder (or the Desktop) and its selection. Needs the Automation permission
    /// for Finder; nil when it was refused or Finder has no answer.
    static func currentContext() -> Context? {
        let source = """
        tell application "Finder"
            set out to {}
            try
                set end of out to POSIX path of (insertion location as alias)
            on error
                set end of out to ""
            end try
            try
                repeat with anItem in (selection as alias list)
                    set end of out to POSIX path of anItem
                end repeat
            end try
            return out
        end tell
        """
        var error: NSDictionary?
        guard let result = NSAppleScript(source: source)?.executeAndReturnError(&error) else {
            let code = (error?[NSAppleScript.errorNumber] as? Int) ?? 0
            Diagnostics.logger.error("Finder did not answer: \(code, privacy: .public)")
            return nil
        }
        var paths: [String] = []
        if result.numberOfItems > 0 {
            for i in 1...result.numberOfItems { paths.append(result.atIndex(i)?.stringValue ?? "") }
        }
        guard let first = paths.first else { return nil }
        let folder = first.isEmpty ? nil : URL(fileURLWithPath: first, isDirectory: true)
        let items = paths.dropFirst().filter { !$0.isEmpty }.map { URL(fileURLWithPath: $0) }
        return Context(folder: folder, items: items)
    }

    /// Selects the new file in Finder and, with Accessibility allowed, presses Return so its name is editable.
    static func reveal(_ url: URL, rename: Bool) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
        guard rename, AXIsProcessTrusted() else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: finderID).first,
                  finder.isActive else { return }
            let returnKey: CGKeyCode = 36
            for down in [true, false] {
                CGEvent(keyboardEventSource: nil, virtualKey: returnKey, keyDown: down)?.postToPid(finder.processIdentifier)
            }
        }
    }
}
