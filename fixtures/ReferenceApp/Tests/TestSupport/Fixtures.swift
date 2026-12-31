import Core
import Foundation

package extension BasketItem {
    static func fixture(id: String = "mug", price: Decimal = 12.50, quantity: Int = 1) -> BasketItem {
        BasketItem(id: id, name: "Mug", price: price, quantity: quantity)
    }
}

package extension Basket {
    static func fixture(items: [BasketItem] = [.fixture()], currencyCode: String = "EUR") -> Basket {
        Basket(items: items, currencyCode: currencyCode)
    }
}

package extension LoadedBasket {
    static func fixture(basket: Basket = .fixture(), freshness: Freshness = .current) -> LoadedBasket {
        LoadedBasket(basket: basket, freshness: freshness)
    }
}
