import Foundation

/// 1 point for every full 10 spent: see docs/features/loyalty-points.md.
enum LoyaltyPoints {
    static func earned(for total: Decimal) -> Int {
        guard total > 0 else { return 0 }
        var points = total / 10
        var fullPoints = Decimal()
        NSDecimalRound(&fullPoints, &points, 0, .down)
        return NSDecimalNumber(decimal: fullPoints).intValue
    }
}
