// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "macos-control-center",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "ControlCore",
            targets: ["ControlCore"]
        ),
        .executable(
            name: "macos-control-center",
            targets: ["macos-control-center"]
        ),
        .executable(
            name: "macos-control-center-ui",
            targets: ["macos-control-center-ui"]
        ),
    ],
    targets: [
        .target(
            name: "ControlCore",
            swiftSettings: [
                .unsafeFlags(["-cross-module-optimization"], .when(configuration: .release))
            ]
        ),
        .executableTarget(
            name: "macos-control-center",
            dependencies: ["ControlCore"],
            swiftSettings: [
                .unsafeFlags(["-cross-module-optimization"], .when(configuration: .release))
            ]
        ),
        .executableTarget(
            name: "macos-control-center-ui",
            dependencies: ["ControlCore"],
            swiftSettings: [
                .unsafeFlags(["-cross-module-optimization"], .when(configuration: .release))
            ]
        ),
    ]
)
