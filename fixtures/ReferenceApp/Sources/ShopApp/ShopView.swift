import Checkout
import Loyalty
import SwiftUI

struct ShopView: View {
    let dependencies: ShopDependencies

    @State private var flow = AppFlow()

    var body: some View {
        NavigationStack {
            CheckoutFactory.makeView(
                configuration: CheckoutConfiguration(basketLoader: dependencies.basketLoader),
                onFinish: flow.finish
            )
        }
        .sheet(item: $flow.sheet) { sheet in
            switch sheet {
            case let .loyalty(total):
                LoyaltyFactory.makeView(
                    configuration: LoyaltyConfiguration(basketTotal: total),
                    onFinish: flow.finish
                )
                .presentationDetents([.medium, .large])
            }
        }
    }
}
