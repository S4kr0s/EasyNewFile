import AppKit
import EasyKit
import EasyNewFileCore

/// Keeps the extension's folder list current: "/" plus the top-level folders of every other volume, refreshed
/// when a volume mounts or unmounts and when a folder appears at the top of a volume.
@MainActor final class VolumeWatcher {
    private let store: SharedStore
    private var sources: [String: DispatchSourceFileSystemObject] = [:]
    private var pending: DispatchWorkItem?

    init(store: SharedStore) { self.store = store }

    func start() {
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didMountNotification, NSWorkspace.didUnmountNotification, NSWorkspace.didRenameVolumeNotification] {
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.scheduleRefresh() }
            }
        }
        refresh()
    }

    private func scheduleRefresh() {
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.refresh() }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    func refresh() {
        let volumes = FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys: nil, options: [.skipHiddenVolumes]) ?? []
        let folders = WatchList.folders(volumes: volumes) { volume in
            let children = (try? FileManager.default.contentsOfDirectory(
                at: volume, includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey], options: [.skipsHiddenFiles])) ?? []
            return children.filter {
                let values = try? $0.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
                return values?.isDirectory == true && values?.isPackage != true
            }
        }
        watchRoots(volumes.filter { $0.path != "/" })
        guard folders != store.watchedFolders else { return }
        store.watchedFolders = folders
        SharedStore.postChanged()
        Diagnostics.logger.notice("Watching \(folders.count, privacy: .public) folders on \(volumes.count, privacy: .public) volumes")
    }

    /// Notices new or renamed top-level folders on each volume.
    private func watchRoots(_ volumes: [URL]) {
        let paths = Set(volumes.map(\.path))
        for (path, source) in sources where !paths.contains(path) { source.cancel(); sources[path] = nil }
        for path in paths where sources[path] == nil {
            let fd = open(path, O_EVTONLY)
            guard fd >= 0 else { continue }
            let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .rename, .delete], queue: .main)
            source.setEventHandler { [weak self] in MainActor.assumeIsolated { self?.scheduleRefresh() } }
            source.setCancelHandler { close(fd) }
            source.resume()
            sources[path] = source
        }
    }
}
