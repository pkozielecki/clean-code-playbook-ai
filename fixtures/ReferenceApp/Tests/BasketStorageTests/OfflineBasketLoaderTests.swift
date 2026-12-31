import Core
import Foundation
import Testing
import TestSupport
@testable import BasketStorage

final class OfflineBasketLoaderTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    private let log = FakeErrorLog()

    deinit {
        try? FileManager.default.removeItem(at: folder)
    }

    @Test func loadBasket_whenOnline_savesTheBasket() async throws {
        // Given
        let price = try #require(Decimal(string: "19.99"))
        let basket = Basket.fixture(items: [.fixture(price: price, quantity: 2)], currencyCode: "PLN")
        let online = makeSUT(loader: FakeBasketLoader(.success(.fixture(basket: basket))))

        // When
        let loaded = try await online.loadBasket()

        // Then
        let offline = makeSUT(loader: FakeBasketLoader(.failure(BasketLoadError.offline)))
        #expect(loaded == .fixture(basket: basket))
        #expect(try await offline.loadBasket().basket == basket)
    }

    @Test func loadBasket_whenOffline_returnsTheLastBasketWithItsDate() async throws {
        // Given
        let monday = Date(timeIntervalSince1970: 1_800_000_000)
        let tuesday = monday.addingTimeInterval(86400)
        let friday = monday.addingTimeInterval(4 * 86400)
        let teaBasket = Basket.fixture(items: [.fixture(id: "tea")])
        _ = try await makeSUT(loader: FakeBasketLoader(.success(.fixture())), now: monday).loadBasket()
        _ = try await makeSUT(loader: FakeBasketLoader(.success(.fixture(basket: teaBasket))), now: tuesday)
            .loadBasket()

        // When
        let loaded = try await makeSUT(loader: FakeBasketLoader(.failure(BasketLoadError.offline)), now: friday)
            .loadBasket()

        // Then
        #expect(loaded == .fixture(basket: teaBasket, freshness: .saved(tuesday)))
        #expect(log.isEmpty)
    }

    @Test func loadBasket_whenSavedByAnEarlierVersion_stillReadsIt() async throws {
        // Given: the file as version 1 writes it. Don't change it to make this test pass.
        let sut = makeSUT(loader: FakeBasketLoader(.failure(BasketLoadError.offline)))
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("""
        {"savedAt":820497600,"currencyCode":"EUR","items":[{"id":"mug","name":"Mug","price":12.5,"quantity":1}]}
        """.utf8).write(to: sut.file)

        // When
        let loaded = try await sut.loadBasket()

        // Then
        let savedAt = Date(timeIntervalSinceReferenceDate: 820_497_600)
        #expect(loaded == .fixture(freshness: .saved(savedAt)))
    }

    @Test func loadBasket_whenOfflineWithNothingSaved_throwsOffline() async {
        // Given
        let sut = makeSUT(loader: FakeBasketLoader(.failure(BasketLoadError.offline)))

        // When, Then
        await #expect(throws: BasketLoadError.offline) { try await sut.loadBasket() }
        #expect(log.isEmpty)
    }

    @Test func loadBasket_whenServerFails_doesNotHideItBehindTheSavedBasket() async throws {
        // Given
        let sut = makeSUT(loader: FakeBasketLoader(.success(.fixture()), .failure(BasketLoadError.unavailable)))
        _ = try await sut.loadBasket()

        // When, Then
        await #expect(throws: BasketLoadError.unavailable) { try await sut.loadBasket() }
    }

    @Test func loadBasket_whenSavingFails_stillReturnsTheBasketAndReportsIt() async throws {
        // Given: a file where the folder should be.
        try Data().write(to: folder)
        let sut = makeSUT(loader: FakeBasketLoader(.success(.fixture())))

        // When
        let loaded = try await sut.loadBasket()

        // Then
        #expect(loaded == .fixture())
        #expect(log.count == 1)
    }

    @Test func loadBasket_whenSavedFileIsDamaged_throwsOfflineAndReportsIt() async throws {
        // Given
        let sut = makeSUT(loader: FakeBasketLoader(.success(.fixture()), .failure(BasketLoadError.offline)))
        _ = try await sut.loadBasket()
        try Data("{".utf8).write(to: sut.file)

        // When, Then
        await #expect(throws: BasketLoadError.offline) { try await sut.loadBasket() }
        #expect(log.count == 1)
    }

    @Test(arguments: [BasketLoadError.offline, .unavailable])
    func loadBasket_whateverFails_keepsTheContract(failure: BasketLoadError) async {
        // Given
        let sut = makeSUT(loader: FakeBasketLoader(.failure(failure)))

        // When
        let isKept = await keepsBasketLoadingContract(sut)

        // Then
        #expect(isKept)
    }

    private func makeSUT(loader: any BasketLoading, now: Date = .distantPast) -> OfflineBasketLoader {
        OfflineBasketLoader(
            loader: loader,
            file: folder.appending(path: "basket.json"),
            now: { now },
            report: log.report
        )
    }
}
