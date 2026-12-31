# ADR-004: Keep the server's format and the saved file's format separate

- **Status:** Accepted
- **Date:** 2026-12-31
- **Deciders:** The kit's maintainers

## Context

`BasketResponse` and `SavedBasket` look almost the same today. Making `Basket` itself `Codable` would remove both. But they change for different reasons: the backend team changes the first, and we change the second. A change on the server shouldn't cost shoppers their saved basket.

## Decision

We will keep one type for each format and convert both to `Basket`. The duplication is deliberate.

## Alternatives considered

- **`Basket: Codable` in Core** - A renamed field on the server would make every saved basket unreadable.
- **One shared type for both formats** - The same problem, and the 2 services would depend on each other through it.

## Consequences

- **Easier:** Either format can change without touching the other, or the rest of the app.
- **Harder:** A new field on an item is added in 3 files.
- **Watch:** A third format with the same fields. Looking alike isn't a reason to merge them, changing together is.

## Links

- Code: `Sources/BasketAPI/BasketResponse.swift`, `Sources/BasketStorage/SavedBasket.swift`
