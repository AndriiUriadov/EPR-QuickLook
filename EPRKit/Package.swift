// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "EPRKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "EPRKit", targets: ["EPRKit"]),
    ],
    targets: [
        .target(name: "EPRKit"),
        .testTarget(name: "EPRKitTests", dependencies: ["EPRKit"]),
    ]
)
