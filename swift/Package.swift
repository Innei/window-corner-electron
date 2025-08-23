// swift-tools-version: 5.7
import PackageDescription

let package = Package(
    name: "WindowCorner",
    platforms: [
        .macOS(.v10_15)
    ],
    products: [
        .library(
            name: "WindowCorner",
            type: .static,
            targets: ["WindowCorner"]
        )
    ],
    targets: [
        .target(
            name: "WindowCorner",
            path: "Sources/WindowCorner",
            publicHeadersPath: "include"
        )
    ]
)