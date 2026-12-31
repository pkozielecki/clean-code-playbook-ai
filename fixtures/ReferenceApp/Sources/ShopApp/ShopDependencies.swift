import BasketAPI
import BasketStorage
import Core
import Foundation
import os

/// The composition root: the only place that knows which implementation is behind each protocol.
struct ShopDependencies {
    let basketLoader: any BasketLoading

    init(configuration: ShopConfiguration) {
        let logger = Logger(subsystem: "com.swiftandmemes.ReferenceApp", category: "basket")
        let report: ErrorReport = { error in
            // The description can name files in the user's home folder, so it stays private.
            let error = error as NSError
            logger
                .error("\(error.domain, privacy: .public) \(error.code, privacy: .public): \(error, privacy: .private)")
        }

        basketLoader = BasketStorageFactory.makeOfflineBasketLoader(
            wrapping: BasketAPIFactory.makeBasketLoader(
                baseURL: configuration.apiBaseURL,
                session: .shared,
                report: report
            ),
            folder: .cachesDirectory.appending(path: "ReferenceApp"),
            report: report
        )
    }
}
