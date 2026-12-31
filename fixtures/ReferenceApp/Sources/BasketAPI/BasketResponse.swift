import Core
import Foundation

/// The basket as the server sends it. It looks like the saved file in BasketStorage on purpose:
/// see docs/adr/004-server-and-file-formats-are-separate.md.
struct BasketResponse: Decodable {
    struct Item: Decodable {
        let id: String
        let name: String
        let price: Decimal
        let quantity: Int
    }

    let currency: String
    let items: [Item]

    var basket: Basket {
        Basket(
            items: items.map { BasketItem(id: $0.id, name: $0.name, price: $0.price, quantity: $0.quantity) },
            currencyCode: currency
        )
    }
}
