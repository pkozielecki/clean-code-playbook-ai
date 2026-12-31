import Core
import Foundation

/// Saves every basket that arrives, and returns the saved one when there's no connection.
/// Only then: see docs/adr/002-saved-basket-only-when-offline.md.
struct OfflineBasketLoader: BasketLoading {
    let loader: any BasketLoading
    let file: URL
    let now: @Sendable () -> Date
    let report: ErrorReport

    func loadBasket() async throws -> LoadedBasket {
        do {
            let loaded = try await loader.loadBasket()
            save(loaded.basket)
            return loaded
        } catch BasketLoadError.offline {
            guard let saved = savedBasket() else { throw BasketLoadError.offline }
            return LoadedBasket(basket: saved.basket, freshness: .saved(saved.savedAt))
        }
    }

    private func save(_ basket: Basket) {
        do {
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try JSONEncoder().encode(SavedBasket(basket, savedAt: now())).write(to: file, options: .atomic)
        } catch {
            report(error) // The shopper still gets the basket. Only the offline copy is missing.
        }
    }

    private func savedBasket() -> SavedBasket? {
        do {
            return try JSONDecoder().decode(SavedBasket.self, from: Data(contentsOf: file))
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        } catch {
            report(error)
            return nil
        }
    }
}
