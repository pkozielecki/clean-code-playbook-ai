import Foundation

/// Answers one question: what's in the shopper's basket?
public protocol BasketLoading: Sendable {
    /// Returns the basket and says how fresh it is.
    /// - Throws: `BasketLoadError`, or `CancellationError` when the task is cancelled. Never anything else,
    ///   so callers don't have to know where the basket comes from.
    func loadBasket() async throws -> LoadedBasket
}

public struct LoadedBasket: Equatable, Sendable {
    public enum Freshness: Equatable, Sendable {
        case current
        case saved(Date)
    }

    public let basket: Basket
    public let freshness: Freshness

    public init(basket: Basket, freshness: Freshness) {
        self.basket = basket
        self.freshness = freshness
    }
}

public enum BasketLoadError: Error {
    /// The device has no usable connection.
    case offline
    /// The shop can't give us a basket right now. Trying again may help.
    case unavailable
}

/// Tells developers about a problem the shopper doesn't see in detail.
public typealias ErrorReport = @Sendable (any Error) -> Void
