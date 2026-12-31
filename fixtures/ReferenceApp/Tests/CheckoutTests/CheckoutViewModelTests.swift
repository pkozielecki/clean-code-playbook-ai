import Core
import Foundation
import Testing
import TestSupport
@testable import Checkout

@MainActor
struct CheckoutViewModelTests {
    private let date = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func load_whenBasketArrives_showsIt() async {
        // Given
        let sut = CheckoutViewModel(loader: FakeBasketLoader(.success(.fixture())))

        // When
        await sut.load()

        // Then
        #expect(sut.phase == .loaded(.fixture()))
        #expect(sut.notice == nil)
        #expect(!sut.isLoading)
    }

    @Test(arguments: [BasketLoadError.offline, .unavailable])
    func load_whenFirstLoadFails_saysWhy(error: BasketLoadError) async {
        // Given
        let sut = CheckoutViewModel(loader: FakeBasketLoader(.failure(error)))

        // When
        await sut.load()

        // Then
        #expect(sut.phase == .failed(error))
        #expect(!sut.isLoading)
    }

    @Test func load_whenLoaderBreaksItsPromise_stillEnds() async {
        // Given: an error that `BasketLoading` doesn't allow.
        let sut = CheckoutViewModel(loader: FakeBasketLoader(.failure(CocoaError(.fileReadUnknown))))

        // When
        await sut.load()

        // Then
        #expect(sut.phase == .failed(.unavailable))
        #expect(!sut.isLoading)
    }

    @Test func load_whenOffline_showsSavedBasketAndItsDate() async {
        // Given
        let saved = LoadedBasket.fixture(freshness: .saved(date))
        let sut = CheckoutViewModel(loader: FakeBasketLoader(.success(saved)))

        // When
        await sut.load()

        // Then
        #expect(sut.phase == .loaded(saved))
        #expect(sut.notice == .offline(savedAt: date))
        #expect(sut.announcement.contains(date.formatted(date: .abbreviated, time: .shortened)))
    }

    @Test func refresh_whenItSucceeds_showsTheNewBasket() async {
        // Given
        let new = LoadedBasket.fixture(basket: .fixture(items: [.fixture(id: "tea")]))
        let loader = FakeBasketLoader(.success(.fixture(freshness: .saved(date))), .success(new))
        let sut = CheckoutViewModel(loader: loader)
        await sut.load()

        // When
        await sut.load()

        // Then
        #expect(sut.phase == .loaded(new))
        #expect(sut.notice == nil)
    }

    @Test func refresh_whenItFails_keepsTheBasketAndSaysSo() async {
        // Given
        let loader = FakeBasketLoader(.success(.fixture()), .failure(BasketLoadError.unavailable))
        let sut = CheckoutViewModel(loader: loader)
        await sut.load()

        // When
        await sut.load()

        // Then
        #expect(sut.phase == .loaded(.fixture()))
        #expect(sut.notice == .refreshFailed(savedAt: nil))
    }

    @Test func refresh_whenItFailsOnSavedBasket_stillShowsItsDate() async {
        // Given
        let saved = LoadedBasket.fixture(freshness: .saved(date))
        let sut = CheckoutViewModel(loader: FakeBasketLoader(.success(saved), .failure(BasketLoadError.unavailable)))
        await sut.load()

        // When
        await sut.load()

        // Then
        #expect(sut.notice == .refreshFailed(savedAt: date))
        #expect(sut.announcement.contains(date.formatted(date: .abbreviated, time: .shortened)))
    }

    @Test func refresh_afterFailedOne_clearsTheNotice() async {
        // Given
        let loader = FakeBasketLoader(
            .success(.fixture()),
            .failure(BasketLoadError.unavailable),
            .success(.fixture())
        )
        let sut = CheckoutViewModel(loader: loader)
        await sut.load()
        await sut.load()

        // When
        await sut.load()

        // Then
        #expect(sut.notice == nil)
    }

    @Test(arguments: [.success(.fixture()), .failure(BasketLoadError.offline)] as [Result<LoadedBasket, any Error>])
    func load_whenCancelled_changesNothing(result: Result<LoadedBasket, any Error>) async {
        // Given: a loader that answers even though nobody is waiting any more.
        let sut = CheckoutViewModel(loader: FakeBasketLoader(result))

        // When
        let task = Task { await sut.load() }
        task.cancel()
        await task.value

        // Then
        #expect(sut.phase == .loading)
        #expect(sut.isLoading)
    }

    @Test func reload_always_asksTheViewToLoadAgain() {
        // Given
        let sut = CheckoutViewModel(loader: FakeBasketLoader(.success(.fixture())))
        let firstRequest = sut.loadRequest

        // When
        sut.reload()

        // Then
        #expect(sut.loadRequest != firstRequest)
    }

    @Test func refresh_whenPulled_lastsUntilTheLoadEnds() async {
        // Given
        let sut = CheckoutViewModel(loader: FakeBasketLoader(.success(.fixture())))
        let firstRequest = sut.loadRequest
        let deadline = ContinuousClock.now + .seconds(10)
        var hasEnded = false

        // When: the shopper pulls the list, which asks the view for a load.
        Task {
            await sut.refresh()
            hasEnded = true
        }
        while sut.loadRequest == firstRequest, ContinuousClock.now < deadline { await Task.yield() }
        let endedBeforeTheLoad = hasEnded
        await sut.load()

        while !hasEnded, ContinuousClock.now < deadline { await Task.yield() }

        // Then
        #expect(!endedBeforeTheLoad)
        #expect(hasEnded)
    }

    @Test func load_whileRetrying_showsLoadingInsteadOfTheFailure() async {
        // Given
        let phases = PhaseLog()
        let loader = FakeBasketLoader(
            .failure(BasketLoadError.offline),
            .success(.fixture()),
            whileLoading: { await phases.record() }
        )
        let sut = CheckoutViewModel(loader: loader)
        phases.source = { sut.phase }
        await sut.load()

        // When
        await sut.load()

        // Then
        #expect(phases.recorded == [.loading, .loading])
        #expect(sut.phase == .loaded(.fixture()))
    }

    @Test func load_whileRefreshing_keepsTheBasketOnScreen() async {
        // Given
        let phases = PhaseLog()
        let loader = FakeBasketLoader(.success(.fixture()), whileLoading: { await phases.record() })
        let sut = CheckoutViewModel(loader: loader)
        phases.source = { sut.phase }
        await sut.load()

        // When
        await sut.load()

        // Then
        #expect(phases.recorded == [.loading, .loaded(.fixture())])
    }

    @Test func announcement_afterEveryLoad_saysWhatHappened() async {
        // Given
        let sut = CheckoutViewModel(loader: FakeBasketLoader(
            .failure(BasketLoadError.offline),
            .success(.fixture()),
            .failure(BasketLoadError.unavailable)
        ))
        var announcements: [String] = []

        // When
        for _ in 1 ... 3 {
            await sut.load()
            announcements.append(sut.announcement)
        }

        // Then
        #expect(announcements == [
            "You're offline. Check your connection, then try again.",
            "Basket up to date",
            "Couldn't refresh. This basket may be out of date.",
        ])
    }
}

/// Notes what's on screen each time the loader is asked for the basket.
@MainActor
private final class PhaseLog {
    var source: () -> CheckoutViewModel.Phase = { .loading }
    private(set) var recorded: [CheckoutViewModel.Phase] = []

    func record() {
        recorded.append(source())
    }
}
