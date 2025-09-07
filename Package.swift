// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "SwiftWebSocketClient",
    platforms: [
        .macOS(.v12),
        .iOS(.v15),
        .tvOS(.v15),
        .watchOS(.v8)
    ],
    products: [
        .library(
            name: "SwiftWebSocketClient",
            targets: ["SwiftWebSocketClient"]
        ),
    ],
    targets: [
        .target(
            name: "SwiftWebSocketClient"
        ),
        .testTarget(
            name: "SwiftWebSocketClientTests",
            dependencies: ["SwiftWebSocketClient"]
        ),
    ]
)
