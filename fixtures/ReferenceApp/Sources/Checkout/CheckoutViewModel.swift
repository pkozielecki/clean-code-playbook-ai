import Core
import Foundation
import Observation

@MainActor
@Observable
final class CheckoutViewModel {
    enum Phase: Equatable {
        case loading
        case failed(BasketLoadError)
        case loaded(LoadedBasket)
    }

    /// Why the basket on screen may not be the current one.
    enum Notice: Equatable {
        case offline(savedAt: Date)
        case refreshFailed(savedAt: Date?)
    }

    private(set) var isLoading = true
    /// The view loads the basket whenever this changes.
    private(set) var loadRequest = 0

    private var loaded: LoadedBasket?
    private var failure: BasketLoadError?
    @ObservationIgnored private var pull: AsyncStream<Void>.Continuation?
    @ObservationIgnored private let loader: any BasketLoading

    init(loader: any BasketLoading) {
        self.loader = loader
    }

    var phase: Phase {
        if let loaded { return .loaded(loaded) }
        if let failure, !isLoading { return .failed(failure) }
        return .loading
    }

    var notice: Notice? {
        guard let loaded else { return nil }
        switch (loaded.freshness, failure) {
        case (.current, nil): return nil
        case let (.saved(date), nil): return .offline(savedAt: date)
        case (.current, _?): return .refreshFailed(savedAt: nil)
        case let (.saved(date), _?): return .refreshFailed(savedAt: date)
        }
    }

    func reload() {
        loadRequest += 1
    }

    /// For pull to refresh, whose spinner stays until this returns. It only waits: `.task(id:)` still owns the load,
    /// so SwiftUI can cancel a pull without leaving a load half done.
    func refresh() async {
        let (loadEnd, continuation) = AsyncStream.makeStream(of: Void.self)
        pull = continuation
        reload()
        for await _ in loadEnd {}
    }

    func load() async {
        isLoading = true
        do {
            let loaded = try await loader.loadBasket()
            guard !Task.isCancelled else { return }
            self.loaded = loaded
            failure = nil
        } catch {
            // Cancelled: the view is gone, or a newer load has replaced this one.
            guard !Task.isCancelled else { return }
            failure = error as? BasketLoadError ?? .unavailable
        }
        isLoading = false
        pull?.finish()
    }
}
