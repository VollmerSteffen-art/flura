// swift-tools-version:5.9
// Flura – a free, open source writing app for macOS built on Typst.
// Build the finished app with: ./scripts/build_app.sh

import PackageDescription

let package = Package(
    name: "Flura",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Flura",
            path: "Sources/Flura"
        )
    ]
)
