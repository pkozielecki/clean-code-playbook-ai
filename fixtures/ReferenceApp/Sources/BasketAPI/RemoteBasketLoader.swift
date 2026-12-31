import Core
import Foundation

struct RemoteBasketLoader: BasketLoading {
    typealias Send = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    let baseURL: URL
    let send: Send
    let report: ErrorReport

    func loadBasket() async throws -> LoadedBasket {
        do {
            let (data, response) = try await send(request)
            try check(response)
            let basket = try JSONDecoder().decode(BasketResponse.self, from: data).basket
            return LoadedBasket(basket: basket, freshness: .current)
        } catch {
            throw translate(error)
        }
    }

    private var request: URLRequest {
        // A cached answer would look current when it isn't. BasketStorage decides what's shown offline.
        URLRequest(
            url: baseURL.appending(path: "basket"),
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: 15
        )
    }

    private func check(_ response: URLResponse) throws {
        guard let status = (response as? HTTPURLResponse)?.statusCode else { throw URLError(.badServerResponse) }
        guard 200 ..< 300 ~= status else { throw UnexpectedStatus(errorCode: status) }
    }

    private func translate(_ error: any Error) -> any Error {
        if Task.isCancelled {
            return CancellationError()
        }
        if let code = (error as? URLError)?.code, Self.offlineCodes.contains(code) {
            return BasketLoadError.offline
        }
        report(error)
        return BasketLoadError.unavailable
    }

    // What counts as offline: docs/adr/002-saved-basket-only-when-offline.md.
    private static let offlineCodes: Set<URLError.Code> = [
        .notConnectedToInternet, .networkConnectionLost, .timedOut,
        .dataNotAllowed, .internationalRoamingOff, .callIsActive,
    ]
}

struct UnexpectedStatus: CustomNSError {
    let errorCode: Int
}
