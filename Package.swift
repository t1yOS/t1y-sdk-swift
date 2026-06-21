// swift-tools-version:5.7
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "T1YOS",
    platforms: [
        .iOS(.v15),
        .macOS(.v12),
        .watchOS(.v8),
        .tvOS(.v15),
    ],
    products: [
        .library(
            name: "T1YOS",
            targets: ["T1YOS"]
        ),
        .executable(
            name: "T1YOSExample",
            targets: ["T1YOSExample"]
        ),
    ],
    dependencies: [],
    targets: [
        .target(
            name: "T1YOS",
            dependencies: []
        ),
        .executableTarget(
            name: "T1YOSExample",
            dependencies: ["T1YOS"],
            path: "Examples"
        ),
        .testTarget(
            name: "T1YOSTests",
            dependencies: ["T1YOS"]
        ),
    ]
)
