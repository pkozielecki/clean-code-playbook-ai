import Foundation
import Testing
@testable import Loyalty

struct LoyaltyPointsTests {
    @Test(arguments: [(10, 1), (19.5, 1), (20, 2), (1234, 123)] as [(Decimal, Int)])
    func points_forEveryFullTenSpent_isOne(total: Decimal, expected: Int) {
        // Given a basket total

        // When
        let points = LoyaltyPoints.earned(for: total)

        // Then
        #expect(points == expected)
    }

    @Test(arguments: [0, 9.75] as [Decimal])
    func points_belowTen_isZero(total: Decimal) {
        // Given a basket total

        // When
        let points = LoyaltyPoints.earned(for: total)

        // Then
        #expect(points == 0)
    }

    @Test func points_forNegativeTotal_isZero() {
        // Given: a refund can be worth more than the rest of the basket.
        let total: Decimal = -25

        // When
        let points = LoyaltyPoints.earned(for: total)

        // Then
        #expect(points == 0)
    }
}
