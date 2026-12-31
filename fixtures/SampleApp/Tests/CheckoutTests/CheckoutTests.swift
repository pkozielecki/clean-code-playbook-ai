import Testing
@testable import Checkout

// Planted: Mock prefix instead of the Fake convention.
struct MockBasketService: BasketLoading {
    let items: [Item]

    func loadItems() async throws -> [Item] {
        items
    }
}

// Planted (tip 14): a test name that says nothing about the behaviour.
@MainActor
@Test func testCheckout2() async {
    let sut = CheckoutViewModel(basket: MockBasketService(items: [Item(id: "1", name: "Mug", price: 10)]))
    await sut.load()
    #expect(sut.total == 10)
}

// Planted: a test that can't fail. With an empty basket the total is 0 whatever load() does,
// so deleting the summing logic still passes. A mutation check exposes it.
@MainActor
@Test func checkout_withEmptyBasket_hasNonNegativeTotal() async {
    let sut = CheckoutViewModel(basket: MockBasketService(items: []))
    await sut.load()
    #expect(sut.total >= 0)
}
