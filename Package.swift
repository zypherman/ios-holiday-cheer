// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ChristmasTheme",
    platforms: [.iOS("26.0")],
    products: [
        .library(name: "ChristmasTheme", targets: ["ChristmasTheme"])
    ],
    targets: [
        .target(name: "ChristmasTheme", resources: [.process("Resources")]),
        .testTarget(name: "ChristmasThemeTests", dependencies: ["ChristmasTheme"])
    ]
)
