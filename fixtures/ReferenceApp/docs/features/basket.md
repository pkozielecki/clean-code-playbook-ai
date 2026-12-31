# Basket

The shopper sees what's in the basket and what it costs, even without a connection.

> Status: in progress, until someone has checked the screens on a device

## Acceptance criteria

The total:

- `total_forSeveralItems_addsPriceTimesQuantity`
- `total_forEmptyBasket_isZero`
- `total_forFractionalPrices_isExact`

Loading:

- `load_whenBasketArrives_showsIt`
- `load_whenFirstLoadFails_saysWhy`
- `load_whenLoaderBreaksItsPromise_stillEnds`
- `load_whenOffline_showsSavedBasketAndItsDate`
- `load_whenCancelled_changesNothing`
- `reload_always_asksTheViewToLoadAgain`
- `load_whileRetrying_showsLoadingInsteadOfTheFailure`
- `announcement_afterEveryLoad_saysWhatHappened`

Refreshing:

- `load_whileRefreshing_keepsTheBasketOnScreen`
- `refresh_whenItSucceeds_showsTheNewBasket`
- `refresh_whenItFails_keepsTheBasketAndSaysSo`
- `refresh_whenItFailsOnSavedBasket_stillShowsItsDate`
- `refresh_afterFailedOne_clearsTheNotice`
- `refresh_whenPulled_lastsUntilTheLoadEnds`

The saved basket:

- `loadBasket_whenOnline_savesTheBasket`
- `loadBasket_whenOffline_returnsTheLastBasketWithItsDate`
- `loadBasket_whenSavedByAnEarlierVersion_stillReadsIt`
- `loadBasket_whenOfflineWithNothingSaved_throwsOffline`
- `loadBasket_whenServerFails_doesNotHideItBehindTheSavedBasket`
- `loadBasket_whenSavingFails_stillReturnsTheBasketAndReportsIt`
- `loadBasket_whenSavedFileIsDamaged_throwsOfflineAndReportsIt`

The server's answer:

- `loadBasket_whenServerAnswers_decodesTheBasket`
- `loadBasket_whenServerRefuses_throwsUnavailable`
- `loadBasket_whenAnswerIsNotABasket_throwsUnavailable`
- `loadBasket_whenConnectionIsMissing_throwsOffline`
- `loadBasket_whenServerIsUnreachable_throwsUnavailable`
- `loadBasket_whenCancelled_throwsCancellation`
- `loadBasket_always_skipsTheCache`

Every loader, whatever goes wrong underneath:

- `loadBasket_whateverFails_keepsTheContract`

The server's address, for developers:

- `configuration_withServerAddress_usesIt`
- `configuration_withoutUsableAddress_isMissing`

## Proof

| Claim | Evidence | How to check |
| --- | --- | --- |
| Every criterion holds | A test with the same name | `swift test` |
| The tests protect the rules | The main rules broken on purpose, and a test fails each time | `./mutations.sh` |
| The app loads a basket over real HTTP | Not verified on screen yet | *Run it* in `README.md` |
| The app falls back to the saved basket | Not verified on a device yet | Load once from a server on another computer, disconnect, refresh |
| The screens read well, also with VoiceOver and at large text sizes | Not verified yet | The previews, then a device |

## Flow

1. The shopper opens the shop. The app loads the basket.
2. The basket shows each item, its quantity, price and line total, and the total.
3. Offline, the app shows the last saved basket and when it was saved.
4. *Loyalty points* opens the points this basket would earn ([Loyalty points](loyalty-points.md)).

## Rules and edge cases

- Empty state: says that the basket is empty. No total, no points button.
- Errors and offline: a failed first load explains itself and offers a retry. A failed refresh keeps the basket on screen and says that it may be out of date, or when it was saved.
- Refreshing: the toolbar button, ⌘R, or pulling the list down.
- Accessibility: each row is read as one element. The result of every load is announced.
- Platforms: iOS 17 (`iOS/ReferenceApp.xcodeproj`) and macOS 14 (`swift run`).

## Data

- The last basket is saved as JSON in the caches folder. The system may delete it, and nothing breaks when it does.
- A file that this version can't read counts as damaged: it's reported, and the shopper sees that they're offline.
- If saving fails, the previous saved basket stays. An offline refresh can then show an older basket than the one on screen. We accept that: it's rare, and the date says so.
- The saved basket isn't tied to a server or an account, because the app has one of each. Add either, and the file needs to say whose it is.

## Out of scope

- Changing the basket, paying, and signing in.

## Decisions

- [ADR-002](../adr/002-saved-basket-only-when-offline.md): the saved basket is only for being offline.
- One basket has one currency. The server decides which.
