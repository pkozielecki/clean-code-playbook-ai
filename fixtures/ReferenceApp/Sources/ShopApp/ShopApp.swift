import SwiftUI

#if os(macOS)
    import AppKit
#endif

@main
struct ShopApp: App {
    private let dependencies = ShopConfiguration(environment: ProcessInfo.processInfo.environment)
        .map(ShopDependencies.init)

    init() {
        #if os(macOS)
            // `swift run` starts a program without an app bundle, so macOS gives it no Dock icon or menu bar.
            NSApplication.shared.setActivationPolicy(.regular)
        #endif
    }

    var body: some Scene {
        WindowGroup("Shop") {
            if let dependencies {
                ShopView(dependencies: dependencies)
            } else {
                ContentUnavailableView(
                    "No server address",
                    systemImage: "network.slash",
                    description: Text("Set SHOP_API_URL to your server's address, then start the app again.")
                )
            }
        }
    }
}
