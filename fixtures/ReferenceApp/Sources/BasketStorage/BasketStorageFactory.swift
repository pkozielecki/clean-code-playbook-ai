import Core
import Foundation

public enum BasketStorageFactory {
    /// Wraps a loader, so its last basket is still there without a connection.
    /// - Parameter report: Called when the basket can't be saved or read back.
    public static func makeOfflineBasketLoader(
        wrapping loader: any BasketLoading,
        folder: URL,
        report: @escaping ErrorReport
    ) -> any BasketLoading {
        OfflineBasketLoader(
            loader: loader,
            file: folder.appending(path: "basket.json"),
            now: { Date() },
            report: report
        )
    }
}
