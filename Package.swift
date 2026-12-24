// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "SwiftyTerminal",
    platforms: [
        .macOS(.v15)
    ],
    products: [
        .library(name: "SwiftyTerminal", targets: ["SwiftyTerminal"]),
        .library(name: "SwiftyTerminalLineEditor", targets: ["SwiftyTerminalLineEditor"]),
        .library(name: "SwiftyTerminalTesting", targets: ["SwiftyTerminalTesting"]),
    ],
    traits: [
        .trait(name: "LinuxLibedit", description: "Enable libedit history and completion on Linux.")
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-docc-plugin", from: "1.5.0")
    ],
    targets: [
        .target(name: "CSwiftyTerminal"),
        .target(name: "SwiftyTerminal", dependencies: ["CSwiftyTerminal"]),
        .target(
            name: "CSwiftyTerminalLineEditor",
            cSettings: [.define("ST_LINUX_LIBEDIT", .when(platforms: [.linux], traits: ["LinuxLibedit"]))],
            linkerSettings: [
                .linkedLibrary("edit", .when(platforms: [.macOS])),
                .linkedLibrary("edit", .when(platforms: [.linux], traits: ["LinuxLibedit"])),
            ]
        ),
        .target(
            name: "SwiftyTerminalLineEditor",
            dependencies: ["CSwiftyTerminalLineEditor", "SwiftyTerminal"]
        ),
        .target(name: "SwiftyTerminalTesting", dependencies: ["SwiftyTerminal"]),
        .executableTarget(
            name: "swifty-terminal-demo",
            dependencies: ["SwiftyTerminal", "SwiftyTerminalLineEditor"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .executableTarget(
            name: "swifty-terminal-benchmark",
            dependencies: ["SwiftyTerminal"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .executableTarget(
            name: "swifty-terminal-release-check",
            dependencies: ["SwiftyTerminal", "SwiftyTerminalTesting"],
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(
            name: "SwiftyTerminalTests",
            dependencies: ["SwiftyTerminal", "SwiftyTerminalLineEditor", "SwiftyTerminalTesting"]
        ),
    ],
    swiftLanguageModes: [.v6]
)
