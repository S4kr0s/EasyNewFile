// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "EasyNewFile",
    platforms: [.macOS(.v15)],
    dependencies: [
        .package(url: "https://github.com/S4kr0s/EasyKit.git", from: "1.0.0")
    ],
    targets: [
        // Actions, settings storage, requests and file naming. No UI; shared by the app and the Finder extension,
        // so it must stay app-extension-safe (no EasyKit, no Sparkle).
        .target(
            name: "EasyNewFileCore",
            path: "Sources/EasyNewFileCore",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        // The menu bar app: settings, shortcuts, runs every action.
        .executableTarget(
            name: "EasyNewFile",
            dependencies: [
                "EasyNewFileCore",
                .product(name: "EasyKit", package: "EasyKit"),
                .product(name: "EasyUpdater", package: "EasyKit")
            ],
            path: "Sources/EasyNewFile",
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        // The Finder Sync extension: builds the right-click menu and hands each click to the app.
        // build.sh wraps the binary into Contents/PlugIns/EasyNewFileFinder.appex.
        .executableTarget(
            name: "EasyNewFileFinder",
            dependencies: ["EasyNewFileCore"],
            path: "Sources/FinderExtension",
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [.unsafeFlags(["-Xlinker", "-application_extension"])]
        ),
        .testTarget(
            name: "EasyNewFileCoreTests",
            dependencies: ["EasyNewFileCore"],
            path: "Tests/EasyNewFileCoreTests",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
