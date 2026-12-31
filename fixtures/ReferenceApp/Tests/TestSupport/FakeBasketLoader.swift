import Core

/// Answers with the given results in order, then keeps repeating the last one.
package actor FakeBasketLoader: BasketLoading {
    private var results: [Result<LoadedBasket, any Error>]
    private let whileLoading: @Sendable () async -> Void

    package init(
        _ results: Result<LoadedBasket, any Error>...,
        whileLoading: @escaping @Sendable () async -> Void = {}
    ) {
        self.results = results
        self.whileLoading = whileLoading
    }

    package func loadBasket() async throws -> LoadedBasket {
        await whileLoading()
        let next = results.count > 1 ? results.removeFirst() : results[0]
        return try next.get()
    }
}
