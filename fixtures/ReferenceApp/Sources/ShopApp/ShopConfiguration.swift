import Foundation

struct ShopConfiguration {
    let apiBaseURL: URL

    /// Reads the server's address from `SHOP_API_URL`. Returns `nil` when it's missing or isn't a web address.
    init?(environment: [String: String]) {
        guard
            let address = environment["SHOP_API_URL"],
            let url = URL(string: address),
            let scheme = url.scheme?.lowercased(),
            ["http", "https"].contains(scheme),
            url.host()?.isEmpty == false
        else { return nil }
        apiBaseURL = url
    }
}
