import Foundation
import Testing
@testable import ShopApp

struct ShopConfigurationTests {
    @Test(arguments: ["http://localhost:8000", "https://shop.test/api", "HTTPS://shop.test"])
    func configuration_withServerAddress_usesIt(address: String) {
        // Given
        let environment = ["SHOP_API_URL": address]

        // When
        let configuration = ShopConfiguration(environment: environment)

        // Then
        #expect(configuration?.apiBaseURL == URL(string: address))
    }

    @Test(arguments: [nil, "", "localhost", "ftp://shop.test", "http:shop.test", "http://:8000"])
    func configuration_withoutUsableAddress_isMissing(address: String?) {
        // Given
        let environment = address.map { ["SHOP_API_URL": $0] } ?? [:]

        // When
        let configuration = ShopConfiguration(environment: environment)

        // Then
        #expect(configuration == nil)
    }
}
