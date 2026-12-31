import Core
import Foundation

/// The basket as it's saved on disk. It looks like the server's answer in BasketAPI on purpose:
/// see docs/adr/004-server-and-file-formats-are-separate.md.
struct SavedBasket: Codable {
    struct Item: Codable {
        let id: String
        let name: String
        let price: Decimal
        let quantity: Int
    }

    let savedAt: Date
    let currencyCode: String
    let items: [Item]

    init(_ basket: Basket, savedAt: Date) {
        self.savedAt = savedAt
        currencyCode = basket.currencyCode
        items = basket.items.map { Item(id: $0.id, name: $0.name, price: $0.price, quantity: $0.quantity) }
    }

    var basket: Basket {
        Basket(
            items: items.map { BasketItem(id: $0.id, name: $0.name, price: $0.price, quantity: $0.quantity) },
            currencyCode: currencyCode
        )
    }
}
