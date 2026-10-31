// swift-tools-version: 6.0

import PackageDescription

// Logic that needs only Foundation lives here, so `swift test` can run it on
// Linux without a phone or the iOS SDK.
let package = Package(
    name: "VignetteCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "VignetteCore",
            targets: ["VignetteCore"]
        ),
    ],
    targets: [
        .target(
            name: "VignetteCore"
        ),
        .testTarget(
            name: "VignetteCoreTests",
            dependencies: ["VignetteCore"]
        ),
    ]
)
