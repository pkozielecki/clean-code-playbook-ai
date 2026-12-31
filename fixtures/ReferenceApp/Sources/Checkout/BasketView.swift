import Core
import SwiftUI

struct BasketView: View {
    let basket: Basket
    let notice: CheckoutViewModel.Notice?
    let onShowLoyalty: () -> Void

    var body: some View {
        List {
            if let notice {
                Text(notice.text)
            }
            if basket.items.isEmpty {
                Text("Your basket is empty.")
            } else {
                items
                summary
            }
        }
    }

    private var items: some View {
        Section {
            ForEach(basket.items) { item in
                PriceRow(
                    title: item.name,
                    detail: "\(item.quantity) × \(formatted(item.price))",
                    price: formatted(item.lineTotal)
                )
            }
        }
    }

    private var summary: some View {
        Section {
            PriceRow(title: "Total", detail: nil, price: formatted(basket.total))
                .font(.headline)
            Button("Loyalty points", action: onShowLoyalty)
        }
    }

    private func formatted(_ amount: Decimal) -> String {
        amount.formatted(.currency(code: basket.currencyCode))
    }
}

private struct PriceRow: View {
    let title: String
    let detail: String?
    let price: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                text
                Spacer()
                Text(price)
            }
            VStack(alignment: .leading) { // Large text: the price moves below the name.
                text
                Text(price)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var text: some View {
        VStack(alignment: .leading) {
            Text(title)
            if let detail {
                Text(detail).font(.subheadline)
            }
        }
    }
}

#Preview("Saved basket") {
    BasketView(
        basket: Basket(
            items: [
                BasketItem(id: "mug", name: "Mug", price: 12.5, quantity: 2),
                BasketItem(id: "tea", name: "Loose-leaf tea, 100 g", price: 8, quantity: 1),
            ],
            currencyCode: "EUR"
        ),
        notice: .offline(savedAt: .now),
        onShowLoyalty: {}
    )
}

#Preview("Empty, refresh failed") {
    BasketView(
        basket: Basket(items: [], currencyCode: "EUR"),
        notice: .refreshFailed(savedAt: nil),
        onShowLoyalty: {}
    )
}
