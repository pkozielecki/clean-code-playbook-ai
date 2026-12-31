import Core
import Foundation
import Testing
import TestSupport

struct BasketTests {
    @Test func total_forSeveralItems_addsPriceTimesQuantity() {
        // Given
        let basket = Basket.fixture(items: [
            .fixture(id: "mug", price: 12.50, quantity: 2),
            .fixture(id: "tea", price: 4, quantity: 3),
        ])

        // When
        let total = basket.total

        // Then
        #expect(total == 37)
    }

    @Test func total_forEmptyBasket_isZero() {
        // Given
        let basket = Basket.fixture(items: [])

        // When
        let total = basket.total

        // Then
        #expect(total == 0)
    }

    @Test func total_forFractionalPrices_isExact() throws {
        // Given: 3 × 0.1 isn't 0.3 in binary floating point.
        let price = try #require(Decimal(string: "0.1"))
        let basket = Basket.fixture(items: [.fixture(price: price, quantity: 3)])

        // When
        let total = basket.total

        // Then
        #expect(total == Decimal(string: "0.3"))
    }
}
