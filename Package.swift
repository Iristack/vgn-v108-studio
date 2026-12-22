// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "V108Studio",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/Iristack/SideBarKit.git", exact: "0.3.0")
    ],
    targets: [
        .target(name: "V108Device", path: ".", exclude: ["cache", "docs"], sources: ["Device.c"],
                publicHeadersPath: "include",
                linkerSettings: [.linkedFramework("IOKit"), .linkedFramework("CoreFoundation")]),
        .executableTarget(
            name: "V108Studio",
            dependencies: ["V108Device", .product(name: "SideBarKit", package: "SideBarKit")],
            path: ".",
            exclude: ["cache", "docs", "include", "Info.plist", "Studio.icns", "Device.c",
                      "Icon.swift", "Tests.swift", "build.sh", "icns.py", "LICENSE",
                      "README.md", "README.en.md", "CHANGELOG.md"],
            sources: ["Layout.swift", "Board.swift", "MacLayout.swift", "Battery.swift",
                      "Model.swift", "Desktop.swift", "BatteryUI.swift", "SideBarIntegration.swift",
                      "UI.swift", "Studio.swift"],
            swiftSettings: [.swiftLanguageMode(.v5)])
    ]
)
