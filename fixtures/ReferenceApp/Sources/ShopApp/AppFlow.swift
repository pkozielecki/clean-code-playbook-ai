import Checkout
import Foundation
import Loyalty
import Observation

/// Decides which screen is on show. The features only report what happened.
@MainActor
@Observable
final class AppFlow {
    enum Sheet: Hashable, Identifiable {
        case loyalty(total: Decimal)

        var id: Self { self }
    }

    var sheet: Sheet?

    func finish(_ result: CheckoutResult) {
        switch result {
        case let .loyaltyRequested(total): sheet = .loyalty(total: total)
        }
    }

    func finish(_ result: LoyaltyResult) {
        switch result {
        case .closed: sheet = nil
        }
    }
}
