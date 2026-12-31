import Foundation

public struct BasketItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let price: Decimal
    public let quantity: Int

    public init(id: String, name: String, price: Decimal, quantity: Int) {
        self.id = id
        self.name = name
        self.price = price
        self.quantity = quantity
    }

    public var lineTotal: Decimal { price * Decimal(quantity) }
}

public struct Basket: Equatable, Sendable {
    public let items: [BasketItem]
    public let currencyCode: String

    public init(items: [BasketItem], currencyCode: String) {
        self.items = items
        self.currencyCode = currencyCode
    }

    public var total: Decimal { items.reduce(0) { $0 + $1.lineTotal } }
}
