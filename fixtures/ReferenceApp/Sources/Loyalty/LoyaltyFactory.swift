import Foundation
import SwiftUI

/// A number, not a `BasketTotalProviding`: see docs/adr/003-features-talk-through-values.md.
public struct LoyaltyConfiguration: Sendable {
    let basketTotal: Decimal

    public init(basketTotal: Decimal) {
        self.basketTotal = basketTotal
    }
}

public enum LoyaltyResult: Sendable {
    case closed
}

public enum LoyaltyFactory {
    @MainActor
    public static func makeView(
        configuration: LoyaltyConfiguration,
        onFinish: @escaping @MainActor (LoyaltyResult) -> Void
    ) -> some View {
        LoyaltyView(points: LoyaltyPoints.earned(for: configuration.basketTotal), onFinish: onFinish)
    }
}
