import AppKit
import EasyKit
import EasyNewFileCore
import EasyUpdater
import SwiftUI
import UniformTypeIdentifiers

@MainActor final class SettingsWindowController: NSObject, NSWindowDelegate {
    let model: SettingsModel
    private let updater: AppUpdater
    private let about: () -> Void
    private var window: NSWindow?
    var onRecording: (Bool) -> Void = { _ in }

    init(model: SettingsModel, updater: AppUpdater, about: @escaping () -> Void) {
        self.model = model; self.updater = updater; self.about = about
    }

    func show(tab: SettingsTab = .actions) {
        model.tab = tab
        if window == nil {
            let view = SettingsView(model: model, updater: updater, about: about, onRecording: { [weak self] in self?.onRecording($0) })
            let w = NSWindow(contentViewController: NSHostingController(rootView: view))
            w.title = UI.settingsTitle.string
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.isReleasedWhenClosed = false
            w.delegate = self
            w.center()
            window = w
        }
        model.refresh()
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    func windowDidBecomeKey(_ notification: Notification) { model.refresh() }
    func windowWillClose(_ notification: Notification) { window = nil }
}

enum SettingsTab: Hashable { case actions, general }

struct SettingsView: View {
    @ObservedObject var model: SettingsModel
    let updater: AppUpdater
    let about: () -> Void
    let onRecording: (Bool) -> Void

    var body: some View {
        TabView(selection: $model.tab) {
            ActionsTab(model: model, onRecording: onRecording)
                .tabItem { Label(UI.actionsTab.string, systemImage: "contextualmenu.and.cursorarrow") }
                .tag(SettingsTab.actions)
            GeneralTab(model: model, updater: updater, about: about)
                .tabItem { Label(UI.generalTab.string, systemImage: "gearshape") }
                .tag(SettingsTab.general)
        }
        .frame(width: 780, height: 560)
    }
}

// MARK: - Actions

struct ActionsTab: View {
    @ObservedObject var model: SettingsModel
    let onRecording: (Bool) -> Void

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                List(selection: $model.selection) {
                    ForEach(model.config.actions) { action in
                        ActionRow(action: action, enabled: Binding(
                            get: { model.binding(for: action.id)?.enabled ?? false },
                            set: { on in if var a = model.binding(for: action.id) { a.enabled = on; model.update(a) } }))
                            .tag(action.id)
                    }
                    .onMove(perform: model.move)
                }
                .listStyle(.bordered)
                HStack(spacing: 0) {
                    Menu {
                        Button(UI.addNewFile.string) { model.add(Action(kind: .newFile, fileExtension: "txt")) }
                        Button(UI.addOpenWith.string) {
                            if let app = AppPicker.choose() { model.add(Action(kind: .openWith, appPath: app.path)) }
                        }
                        Button(UI.addTerminal.string) { model.add(Action(kind: .openTerminal)) }
                        Divider()
                        Button(UI.addCopyPath.string) { model.add(Action(kind: .copyPath, showOnBackground: false)) }
                        Button(UI.addCopyFolderPath.string) { model.add(Action(kind: .copyFolderPath)) }
                        Button(UI.addChooser.string) { model.add(Action(kind: .openWithChooser, target: .selection)) }
                    } label: { Image(systemName: "plus") }
                        .menuStyle(.borderlessButton).menuIndicator(.hidden).frame(width: 28, height: 22)
                        .help(UI.add.string)
                    Button(action: model.removeSelected) { Image(systemName: "minus").frame(width: 22, height: 22) }
                        .buttonStyle(.borderless).disabled(model.selection == nil).help(UI.remove.string)
                    Spacer()
                }
                .padding(.horizontal, 6).padding(.vertical, 4)
                Text(UI.dragToReorder.string).font(.caption).foregroundStyle(.secondary).padding(.bottom, 8)
            }
            .frame(width: 280)
            .padding([.leading, .top], 12)

            Group {
                if let id = model.selection, let action = model.binding(for: id) {
                    ActionEditor(model: model, action: action, onRecording: onRecording).id(id)
                } else {
                    Text(UI.noSelection.string).foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct ActionRow: View {
    let action: Action
    @Binding var enabled: Bool

    var body: some View {
        HStack(spacing: 8) {
            Toggle("", isOn: $enabled).labelsHidden().toggleStyle(.checkbox)
            Image(systemName: ActionIcon.symbol(for: action)).frame(width: 18).foregroundStyle(.secondary)
            Text(action.displayTitle).lineLimit(1).foregroundStyle(enabled ? .primary : .secondary)
            Spacer(minLength: 4)
            if let shortcut = action.shortcut {
                Text(shortcut.display).font(.callout.monospaced()).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

enum ActionIcon {
    static func symbol(for action: Action) -> String {
        switch action.kind {
        case .newFile:
            switch action.fileExtension.lowercased() {
            case "txt": return "doc.text"
            case "md", "markdown": return "number"
            case "docx", "doc", "rtf", "pages": return "doc.richtext"
            case "xlsx", "xls", "csv", "numbers": return "tablecells"
            case "pptx", "ppt", "key": return "rectangle.on.rectangle"
            case "json", "html", "xml", "swift", "py", "js", "ts", "sh": return "chevron.left.forwardslash.chevron.right"
            default: return "doc"
            }
        case .openTerminal: return "terminal"
        case .openWith: return "arrow.up.forward.app"
        case .copyPath: return "doc.on.clipboard"
        case .copyFolderPath: return "folder"
        case .openWithChooser: return "square.grid.2x2"
        }
    }
}

@MainActor enum AppPicker {
    static func choose() -> URL? {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.canChooseDirectories = false
        panel.prompt = UI.chooseApp.string.replacingOccurrences(of: "…", with: "").trimmingCharacters(in: .whitespaces)
        return panel.runModal() == .OK ? panel.url : nil
    }

    static func chooseFile() -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        return panel.runModal() == .OK ? panel.url : nil
    }
}

struct ActionEditor: View {
    @ObservedObject var model: SettingsModel
    @State var action: Action
    let onRecording: (Bool) -> Void

    private var automaticTitle: String {
        var a = action; a.title = ""; return a.displayTitle
    }

    var body: some View {
        Form {
            Section {
                Toggle(UI.enabled.string, isOn: $action.enabled)
                TextField(UI.title.string, text: $action.title, prompt: Text(UI.automatic(automaticTitle)))
            }
            switch action.kind {
            case .newFile: newFileSection
            case .openWith, .openTerminal: appSection
            case .openWithChooser: targetPicker
            case .copyPath, .copyFolderPath: EmptyView()
            }
            Section(UI.showIn.string) {
                Toggle(UI.showOnBackground.string, isOn: $action.showOnBackground).disabled(!action.worksOnBackground)
                Toggle(UI.showOnItems.string, isOn: $action.showOnItems)
                if action.kind == .newFile {
                    Text(UI.newFileItemsHelp.string).font(.caption).foregroundStyle(.secondary)
                }
            }
            Section {
                LabeledContent(UI.shortcut.string) {
                    ShortcutRecorder(shortcut: $action.shortcut, onRecording: onRecording)
                }
                if let other = model.conflict(for: action) {
                    Label(UI.shortcutConflict(other.displayTitle), systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange).font(.caption)
                }
                Text(UI.shortcutHelp.string).font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onChange(of: action) { _, new in model.update(new) }
    }

    @ViewBuilder private var newFileSection: some View {
        Section {
            TextField(UI.fileExtension.string, text: $action.fileExtension, prompt: Text("txt"))
            TextField(UI.fileName.string, text: $action.fileName, prompt: Text(UI.automatic(action.baseFileName)))
            LabeledContent(UI.template.string) {
                VStack(alignment: .trailing, spacing: 6) {
                    Text(templateLabel).lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                    HStack {
                        if !action.templatePath.isEmpty || !action.bundledTemplate.isEmpty {
                            Button(UI.clearTemplate.string) { action.templatePath = ""; action.bundledTemplate = "" }
                        }
                        Button(UI.chooseTemplate.string) {
                            if let url = AppPicker.chooseFile() {
                                action.templatePath = url.path
                                if action.fileExtension.isEmpty { action.fileExtension = url.pathExtension }
                            }
                        }
                    }
                }
            }
            Text(UI.templateHelp.string).font(.caption).foregroundStyle(.secondary)
        }
    }

    private var templateLabel: String {
        if !action.templatePath.isEmpty { return FileManager.default.displayName(atPath: action.templatePath) }
        if !action.bundledTemplate.isEmpty { return UI.templateBundled.string }
        return UI.templateNone.string
    }

    @ViewBuilder private var appSection: some View {
        Section {
            LabeledContent(UI.app.string) {
                HStack {
                    if !action.resolvedAppPath.isEmpty {
                        Image(nsImage: NSWorkspace.shared.icon(forFile: action.resolvedAppPath)).resizable().frame(width: 20, height: 20)
                        Text(action.appName)
                    } else {
                        Text(UI.noApp.string).foregroundStyle(.secondary)
                    }
                    if action.kind == .openTerminal && !action.appPath.isEmpty {
                        Button(UI.useTerminal.string) { action.appPath = "" }
                    }
                    Button(UI.chooseApp.string) { if let app = AppPicker.choose() { action.appPath = app.path } }
                }
            }
        }
        if action.kind == .openWith { targetPicker }
    }

    private var targetPicker: some View {
        Section {
            Picker(UI.opens.string, selection: $action.target) {
                Text(UI.opensFolder.string).tag(Action.Target.folder)
                Text(UI.opensSelection.string).tag(Action.Target.selection)
            }
        }
    }
}

// MARK: - General

struct GeneralTab: View {
    @ObservedObject var model: SettingsModel
    let updater: AppUpdater
    let about: () -> Void
    @State private var confirmReset = false

    var body: some View {
        Form {
            Section(UI.finderExtension.string) {
                HStack {
                    StatusChip(model.extensionEnabled ? UI.extensionOn.string : UI.extensionIsOff.string,
                               state: model.extensionEnabled ? .live : .warning)
                    Spacer()
                    Button(UI.openExtensionSettings.string, action: model.openExtensionSettings)
                }
                Text(UI.extensionHelp.string).font(.caption).foregroundStyle(.secondary)
                Text(UI.drivesHelp.string).font(.caption).foregroundStyle(.secondary)
                Text(UI.toolbarHelp.string).font(.caption).foregroundStyle(.secondary)
            }
            Section(UI.menu.string) {
                Toggle(UI.groupNewFiles.string, isOn: $model.config.groupNewFiles)
                Toggle(UI.showIcons.string, isOn: $model.config.showIcons)
                Toggle(UI.renameAfterCreating.string, isOn: $model.config.renameAfterCreating)
                if model.config.renameAfterCreating && model.accessibility != .allowed {
                    Text(UI.renameNeedsAccessibility.string).font(.caption).foregroundStyle(.secondary)
                }
            }
            Section(UI.permissions.string) {
                permissionRow(UI.automation, UI.automationHelp, model.automation, action: model.requestAutomation)
                permissionRow(UI.accessibility, UI.accessibilityHelp, model.accessibility, action: model.requestAccessibility)
            }
            Section(UI.appSection.string) {
                Toggle(UI.launchAtLogin.string, isOn: Binding(get: { model.launchAtLogin }, set: { model.setLaunchAtLogin($0) }))
                Text(UI.launchAtLoginHelp.string).font(.caption).foregroundStyle(.secondary)
            }
            Section(UI.updates.string) { UpdateSettings(updater) }
            Section {
                HStack {
                    Button(UI.about.string, action: about)
                    Spacer()
                    Button(UI.resetActions.string) { confirmReset = true }
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(UI.resetQuestion.string, isPresented: $confirmReset) {
            Button(UI.reset.string, role: .destructive, action: model.resetActions)
            Button(UI.cancel.string, role: .cancel) {}
        } message: { Text(UI.resetInfo.string) }
    }

    private func permissionRow(_ title: Phrase, _ help: Phrase, _ state: PermissionState, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title.string)
                Spacer()
                switch state {
                case .allowed: StatusChip(UI.allowed.string, state: .live)
                case .denied: StatusChip(UI.notAllowed.string, state: .warning)
                case .unknown: StatusChip(UI.notAskedYet.string)
                }
                if state != .allowed { Button(UI.allow.string, action: action) }
            }
            Text(help.string).font(.caption).foregroundStyle(.secondary)
        }
    }
}
