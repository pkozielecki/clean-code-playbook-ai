# ADR-002: Show the saved basket only when offline

- **Status:** Accepted
- **Date:** 2026-12-31
- **Deciders:** The kit's maintainers

## Context

The last basket is saved on disk. When the server answers with an error, showing the saved basket looks friendlier than an error message. But prices may have changed, and the shopper would have no reason to doubt them.

## Decision

We will fall back to the saved basket only when the device has no usable connection, and always say when it was saved. A server failure is shown as a failure.

## Alternatives considered

- **Fall back on every error** - A broken server would go unnoticed, by shoppers and by us.
- **Show the saved basket first, then refresh** - Faster, but prices would change while someone is reading them.

## Consequences

- **Easier:** What's on screen was current when it loaded, or says that it isn't.
- **Harder:** During a server outage the shopper sees an error, although a saved basket exists.
- **Watch:** The device can't always tell. A timeout and a dropped connection count as offline, so a struggling server can look like a missing connection, and we don't hear about it. The other way round, Wi-Fi without internet can look like a server failure.

## Links

- Code: `Sources/BasketStorage/OfflineBasketLoader.swift`, `Sources/BasketAPI/RemoteBasketLoader.swift`
