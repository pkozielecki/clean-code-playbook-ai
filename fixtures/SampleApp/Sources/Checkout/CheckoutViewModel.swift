import Foundation
import Observation

public struct Item: Decodable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let price: Decimal
}

public protocol BasketLoading: Sendable {
    func loadItems() async throws -> [Item]
}

struct RemoteBasketLoader: BasketLoading {
    func loadItems() async throws -> [Item] {
        // Planted: force unwrap in production code, and the shared session
        // created inside the type instead of injected.
        let url = URL(string: "https://api.example.com/basket")!
        let (data, _) = try await URLSession.shared.data(from: url)
        return try JSONDecoder().decode([Item].self, from: data)
    }
}

@MainActor
@Observable
public final class CheckoutViewModel {
    public private(set) var items: [Item] = []
    public private(set) var total: Decimal = 0

    private let basket: any BasketLoading

    // Planted: a networking dependency gets a production default.
    init(basket: any BasketLoading = RemoteBasketLoader()) {
        self.basket = basket
    }

    func load() async {
        do {
            items = try await basket.loadItems()
            total = items.reduce(0) { $0 + $1.price }
        } catch {
            // TODO: handle offline mode
            items = []
        }
    }
}
