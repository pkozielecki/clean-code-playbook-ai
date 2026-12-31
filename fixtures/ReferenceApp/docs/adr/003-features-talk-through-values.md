# ADR-003: Features exchange values, not protocols

- **Status:** Accepted
- **Date:** 2026-12-31
- **Deciders:** The kit's maintainers

## Context

Loyalty needs the basket's total. The kit's usual way to avoid importing Checkout is a protocol in Core, such as `BasketTotalProviding`. That's worth it when the number changes while both screens are visible. Here, the points open in a sheet on top of the basket. Only a refresh that was already running can change it meanwhile.

## Decision

We will pass the total as a `Decimal`. Checkout reports it in its result, and the App hands it to Loyalty's configuration.

## Alternatives considered

- **`BasketTotalProviding` in Core** - A protocol with one conformer and nothing undecided. It would cost a type, a fake and a reader's time, and buy nothing today.
- **Loyalty imports Checkout** - The problem planted in `SampleApp`.

## Consequences

- **Easier:** Loyalty depends on no other module, and its tests need no fakes.
- **Harder:** The points don't update while the sheet is open. They're for the total the shopper tapped.
- **Watch:** The points and the basket on screen at the same time. Then the protocol earns its place.

## Links

- Code: `Sources/ShopApp/AppFlow.swift`, `Sources/Loyalty/LoyaltyFactory.swift`
