import Core
import SwiftUI

struct BasketView: View {
    let basket: Basket
    let notice: CheckoutViewModel.Notice?
    let onShowLoyalty: () -> Void

    var body: some View {
        List {
            if let notice {
                Section { NoticeRow(notice: notice) }
            }
            if basket.items.isEmpty {
                ContentUnavailableView("Your basket is empty", systemImage: "basket")
                    .listRowBackground(Color.clear)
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
                .font(.title2.bold())
            Button("Loyalty points", systemImage: "star", action: onShowLoyalty)
        }
    }

    private func formatted(_ amount: Decimal) -> String {
        amount.formatted(.currency(code: basket.currencyCode))
    }
}

private struct NoticeRow: View {
    let notice: CheckoutViewModel.Notice

    var body: some View {
        Label {
            Text(notice.text)
        } icon: {
            Image(systemName: symbol).foregroundStyle(color)
        }
        .listRowBackground(color.opacity(0.2))
    }

    private var symbol: String {
        switch notice {
        case .offline: "wifi.slash"
        case .refreshFailed: "exclamationmark.triangle.fill"
        }
    }

    private var color: Color {
        switch notice {
        case .offline: .gray
        case .refreshFailed: .orange
        }
    }
}

private struct PriceRow: View {
    let title: String
    let detail: String?
    let price: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) {
                text
                Spacer()
                Text(price).monospacedDigit()
            }
            VStack(alignment: .leading) { // Large text: the price moves below the name.
                text
                Text(price).monospacedDigit()
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var text: some View {
        VStack(alignment: .leading) {
            Text(title)
            if let detail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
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
