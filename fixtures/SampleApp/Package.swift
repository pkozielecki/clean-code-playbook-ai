// swift-tools-version: 6.0
// A small package with planted problems, used to test the kit's configs and skills.
// See ../EXPECTED.md for what each tool and skill should find.
// Tip numbers refer to Clean Code Playbook: https://swiftandmemes.com/clean-code-playbook/

import PackageDescription

let package = Package(
    name: "SampleApp",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Checkout", targets: ["Checkout"]),
        .library(name: "Loyalty", targets: ["Loyalty"]),
    ],
    targets: [
        .target(name: "Core"),
        .target(name: "Storage", dependencies: ["Core"]),
        .target(name: "Checkout", dependencies: ["Core", "Storage"]),
        // Planted (tip 25): a feature module depending on another feature module.
        .target(name: "Loyalty", dependencies: ["Core", "Checkout"]),
        .testTarget(name: "CheckoutTests", dependencies: ["Checkout"]),
    ]
)
