import Core
import Foundation
import Testing
import TestSupport
@testable import BasketAPI

struct RemoteBasketLoaderTests {
    private let log = FakeErrorLog()

    @Test func loadBasket_whenServerAnswers_decodesTheBasket() async throws {
        // Given
        let sut = try makeSUT(body: """
        {"currency": "PLN", "items": [{"id": "mug", "name": "Mug", "price": 19.99, "quantity": 2}]}
        """)

        // When
        let loaded = try await sut.loadBasket()

        // Then
        let price = try #require(Decimal(string: "19.99"))
        #expect(loaded == .fixture(basket: .fixture(items: [.fixture(price: price, quantity: 2)], currencyCode: "PLN")))
    }

    @Test(arguments: [401, 404, 500])
    func loadBasket_whenServerRefuses_throwsUnavailable(status: Int) async throws {
        // Given: a body that would decode, so only the status can give it away.
        let sut = try makeSUT(status: status, body: #"{"currency": "EUR", "items": []}"#)

        // When, Then
        await #expect(throws: BasketLoadError.unavailable) { try await sut.loadBasket() }
        #expect(log.count == 1)
    }

    @Test func loadBasket_whenAnswerIsNotABasket_throwsUnavailable() async throws {
        // Given: the sign-in page of a hotel's Wi-Fi, for example.
        let sut = try makeSUT(body: "<html></html>")

        // When, Then
        await #expect(throws: BasketLoadError.unavailable) { try await sut.loadBasket() }
        #expect(log.count == 1)
    }

    @Test(arguments: [
        URLError.Code.notConnectedToInternet, .networkConnectionLost, .timedOut,
        .dataNotAllowed, .internationalRoamingOff, .callIsActive,
    ])
    func loadBasket_whenConnectionIsMissing_throwsOffline(code: URLError.Code) async throws {
        // Given
        let sut = try makeSUT(failure: URLError(code))

        // When, Then
        await #expect(throws: BasketLoadError.offline) { try await sut.loadBasket() }
        #expect(log.isEmpty)
    }

    @Test(arguments: [URLError.Code.cannotConnectToHost, .secureConnectionFailed, .cancelled])
    func loadBasket_whenServerIsUnreachable_throwsUnavailable(code: URLError.Code) async throws {
        // Given: `.cancelled` is here because a session can refuse a server by itself, with nobody cancelling.
        let sut = try makeSUT(failure: URLError(code))

        // When, Then
        await #expect(throws: BasketLoadError.unavailable) { try await sut.loadBasket() }
        #expect(log.count == 1)
    }

    @Test(arguments: [URLError(.cancelled), URLError(.timedOut), CancellationError()] as [any Error])
    @MainActor // The task can't start before this test waits for it, so it's always cancelled first.
    func loadBasket_whenCancelled_throwsCancellation(failure: any Error) async throws {
        // Given
        let sut = try makeSUT(failure: failure)

        // When
        let task = Task { try await sut.loadBasket() }
        task.cancel()

        // Then
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(log.isEmpty)
    }

    @Test func loadBasket_always_skipsTheCache() async throws {
        // Given: a cached answer would look current when it isn't.
        let baseURL = try #require(URL(string: "https://shop.test/api"))
        let server = FakeServer()
        let sut = RemoteBasketLoader(baseURL: baseURL, send: server.answer, report: log.report)

        // When
        _ = try? await sut.loadBasket()

        // Then
        let request = try #require(await server.requests.first)
        #expect(request.url?.absoluteString == "https://shop.test/api/basket")
        #expect(request.cachePolicy == .reloadIgnoringLocalCacheData)
    }

    @Test(arguments: [URLError(.badURL), URLError(.cancelled), CocoaError(.featureUnsupported)] as [any Error])
    func loadBasket_whateverFails_keepsTheContract(failure: any Error) async throws {
        // Given
        let sut = try makeSUT(failure: failure)

        // When
        let isKept = await keepsBasketLoadingContract(sut)

        // Then
        #expect(isKept)
    }

    private func makeSUT(status: Int = 200, body: String) throws -> RemoteBasketLoader {
        let baseURL = try #require(URL(string: "https://shop.test"))
        let response = try #require(HTTPURLResponse(
            url: baseURL,
            statusCode: status,
            httpVersion: nil,
            headerFields: nil
        ))
        return RemoteBasketLoader(baseURL: baseURL, send: { _ in (Data(body.utf8), response) }, report: log.report)
    }

    private func makeSUT(failure: any Error) throws -> RemoteBasketLoader {
        let baseURL = try #require(URL(string: "https://shop.test"))
        return RemoteBasketLoader(baseURL: baseURL, send: { _ in throw failure }, report: log.report)
    }
}

private actor FakeServer {
    private(set) var requests: [URLRequest] = []

    func answer(_ request: URLRequest) async throws -> (Data, URLResponse) {
        requests.append(request)
        throw URLError(.timedOut)
    }
}
