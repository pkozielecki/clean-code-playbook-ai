import Testing
@testable import ShopApp

@MainActor
struct AppFlowTests {
    @Test func finish_withLoyaltyRequested_opensLoyaltyForThatTotal() {
        // Given
        let sut = AppFlow()

        // When
        sut.finish(.loyaltyRequested(total: 37))

        // Then
        #expect(sut.sheet == .loyalty(total: 37))
    }

    @Test func finish_withLoyaltyClosed_returnsToTheBasket() {
        // Given
        let sut = AppFlow()
        sut.sheet = .loyalty(total: 37)

        // When
        sut.finish(.closed)

        // Then
        #expect(sut.sheet == nil)
    }
}
