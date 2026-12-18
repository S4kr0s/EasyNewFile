import AppKit
import EasyKit
import EasyNewFileCore
import UniformTypeIdentifiers

/// Runs an action for a Finder context: creates the file, copies the path or opens the app.
@MainActor final class ActionRunner {
    private let store: SharedStore
    private let templates = Bundle.main.resourceURL?.appendingPathComponent("Templates", isDirectory: true)

    init(store: SharedStore) { self.store = store }

    /// A click forwarded by the Finder extension.
    func handle(_ url: URL) {
        guard let request = Request(url: url) else { return }
        guard let token = store.token, request.token == token else {
            Diagnostics.logger.error("Ignored a request with a wrong token")
            return
        }
        guard let action = store.config.actions.first(where: { $0.id == request.actionID }) else {
            Diagnostics.logger.error("Ignored a request for an unknown action")
            return
        }
        var context = request.context
        // The toolbar button outside the watched folders: Finder didn't say which folder is open.
        if context.folder == nil && context.items.isEmpty {
            guard let folder = FinderBridge.currentContext()?.folder else { NSSound.beep(); return }
            context.folder = folder
        }
        run(action, in: context)
    }

    func run(_ action: Action, in context: Context) {
        guard let plan = Planner.plan(action, in: context, templates: templates) else {
            NSSound.beep()
            return
        }
        Diagnostics.logger.notice("Running \(action.kind.rawValue, privacy: .public) on \(context.items.count, privacy: .public) items")
        switch plan {
        case let .create(folder, baseName, fileExtension, template):
            create(in: folder, baseName: baseName, fileExtension: fileExtension, template: template)
        case let .copy(urls):
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(Planner.clipboardText(for: urls), forType: .string)
        case let .open(urls, app):
            open(urls, with: app)
        case let .chooseApp(urls):
            chooseApp(for: urls)
        }
    }

    private func create(in folder: URL, baseName: String, fileExtension: String, template: URL?) {
        let target = Planner.uniqueURL(in: folder, baseName: baseName, fileExtension: fileExtension)
        do {
            if let template {
                try FileManager.default.copyItem(at: template, to: target)
            } else {
                try Data().write(to: target, options: .withoutOverwriting)
            }
        } catch {
            Diagnostics.logger.error("Could not create a file: \((error as NSError).code, privacy: .public)")
            showError(Strings.createFailed(target.lastPathComponent), error)
            return
        }
        FinderBridge.reveal(target, rename: store.config.renameAfterCreating)
    }

    private func open(_ urls: [URL], with app: URL) {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.open(urls, withApplicationAt: app, configuration: configuration) { _, error in
            guard let error else { return }
            Task { @MainActor in self.showError(Strings.openFailed(app.deletingPathExtension().lastPathComponent), error) }
        }
    }

    private func chooseApp(for urls: [URL]) {
        NSApp.activate()
        let panel = NSOpenPanel()
        panel.title = Strings.chooseAppTitle.string
        panel.prompt = Strings.chooseAppPrompt.string
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.canChooseDirectories = false
        panel.treatsFilePackagesAsDirectories = false
        guard panel.runModal() == .OK, let app = panel.url else { return }
        open(urls, with: app)
    }

    private func showError(_ message: String, _ error: Error) {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = error.localizedDescription
        alert.runModal()
    }
}
