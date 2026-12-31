import Checkout // Planted (tip 25): a feature module importing another feature module.
import SwiftUI

public struct LoyaltyView: View {
    let viewModel: CheckoutViewModel

    public init(viewModel: CheckoutViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        Text("Points: \(points)")
    }

    private var points: Int {
        NSDecimalNumber(decimal: viewModel.total).intValue / 10
    }
}
