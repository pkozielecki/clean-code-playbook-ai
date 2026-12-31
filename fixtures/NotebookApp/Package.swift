// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Notebook",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Notes", targets: ["Notes"]),
        .library(name: "Sync", targets: ["Sync"]),
    ],
    targets: [
        .target(name: "Core"),
        .target(name: "Analytics", dependencies: ["Core"]),
        // Planted (tip 25): a service depending on another service.
        .target(name: "Sync", dependencies: ["Core", "Analytics"]),
        .target(name: "Notes", dependencies: ["Core"]),
        .testTarget(name: "NotesTests", dependencies: ["Notes", "Core"]),
    ]
)
