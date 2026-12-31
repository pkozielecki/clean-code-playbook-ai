import Core
import Foundation
import SwiftUI

public struct CheckoutConfiguration: Sendable {
    let basketLoader: any BasketLoading

    public init(basketLoader: any BasketLoading) {
        self.basketLoader = basketLoader
    }
}

public enum CheckoutResult: Sendable {
    case loyaltyRequested(total: Decimal)
}

public enum CheckoutFactory {
    @MainActor
    public static func makeView(
        configuration: CheckoutConfiguration,
        onFinish: @escaping @MainActor (CheckoutResult) -> Void
    ) -> some View {
        CheckoutView(loader: configuration.basketLoader, onFinish: onFinish)
    }
}
