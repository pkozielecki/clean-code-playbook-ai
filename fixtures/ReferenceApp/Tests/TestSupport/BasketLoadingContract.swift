import Core

/// The promise every `BasketLoading` makes. Each conformer's tests call this, with something broken underneath.
package func keepsBasketLoadingContract(_ loader: any BasketLoading) async -> Bool {
    do {
        _ = try await loader.loadBasket()
        return true
    } catch {
        return error is BasketLoadError || (error is CancellationError && Task.isCancelled)
    }
}
