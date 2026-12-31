// swift-tools-version: 6.0
import PackageDescription

// Dependencies point down: App → Features → Services → Core. See docs/adr/001-modules-point-down.md.
let package = Package(
    name: "ReferenceApp",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Checkout", targets: ["Checkout"]),
        .library(name: "Loyalty", targets: ["Loyalty"]),
        .library(name: "BasketAPI", targets: ["BasketAPI"]),
        .library(name: "BasketStorage", targets: ["BasketStorage"]),
        .library(name: "Core", targets: ["Core"]),
    ],
    targets: [
        // App
        .executableTarget(name: "ShopApp", dependencies: ["Checkout", "Loyalty", "BasketAPI", "BasketStorage", "Core"]),

        // Features
        .target(name: "Checkout", dependencies: ["Core"]),
        .target(name: "Loyalty"),

        // Services
        .target(name: "BasketAPI", dependencies: ["Core"]),
        .target(name: "BasketStorage", dependencies: ["Core"]),

        // Core
        .target(name: "Core"),

        // Tests
        .target(name: "TestSupport", dependencies: ["Core"], path: "Tests/TestSupport"),
        .testTarget(name: "CoreTests", dependencies: ["Core", "TestSupport"]),
        .testTarget(name: "BasketAPITests", dependencies: ["BasketAPI", "Core", "TestSupport"]),
        .testTarget(name: "BasketStorageTests", dependencies: ["BasketStorage", "Core", "TestSupport"]),
        .testTarget(name: "CheckoutTests", dependencies: ["Checkout", "Core", "TestSupport"]),
        .testTarget(name: "LoyaltyTests", dependencies: ["Loyalty"]),
        .testTarget(name: "ShopAppTests", dependencies: ["ShopApp"]),
    ]
)
