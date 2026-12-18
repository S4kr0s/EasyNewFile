import Foundation

/// Settings shared by the app and the Finder extension, in the app group's container. Both are signed by the
/// same team, so the team-prefixed group needs no provisioning profile.
public final class SharedStore: @unchecked Sendable {
    public static let groupID = "J82ZL7RLSF.de.sakros.EasyNewFile"
    /// Posted (Darwin notification) when the app changes the config or the list of watched folders.
    public static let changedNotification = "de.sakros.EasyNewFile.changed"

    private enum Key {
        static let config = "config", token = "requestToken", folders = "watchedFolders"
    }

    public let defaults: UserDefaults

    public init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? UserDefaults(suiteName: Self.groupID) ?? .standard
    }

    public var config: Config {
        get {
            guard let data = defaults.data(forKey: Key.config),
                  let config = try? JSONDecoder().decode(Config.self, from: data) else { return .defaults }
            return config
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) { defaults.set(data, forKey: Key.config) }
        }
    }

    /// Whether a config was ever saved (false on first launch).
    public var hasConfig: Bool { defaults.data(forKey: Key.config) != nil }

    /// The secret the extension puts in each request, so only it can make the app act. Created by the app.
    public var token: String? {
        get { defaults.string(forKey: Key.token) }
        set { defaults.set(newValue, forKey: Key.token) }
    }

    /// The folders the extension registers with Finder: "/" plus the top-level folders of other volumes.
    /// The app writes it because the sandboxed extension cannot list a volume.
    public var watchedFolders: [String] {
        get { defaults.stringArray(forKey: Key.folders) ?? ["/"] }
        set { defaults.set(newValue, forKey: Key.folders) }
    }

    public static func postChanged() {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             CFNotificationName(changedNotification as CFString), nil, nil, true)
    }
}

public enum WatchList {
    /// "/" plus, for every other volume, its visible top-level folders. Registering a volume's root itself
    /// would make Finder show the extension's icon for that volume in the sidebar, so the roots are left out.
    public static func folders(volumes: [URL], children: (URL) -> [URL]) -> [String] {
        var out = ["/"]
        for volume in volumes where volume.path != "/" {
            for child in children(volume) where !child.lastPathComponent.hasPrefix(".") {
                out.append(child.path)
            }
        }
        return out
    }
}
