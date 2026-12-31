# Loyalty points

The shopper sees how many points this basket would earn.

> Status: in progress, until someone has checked the screens on a device

## Acceptance criteria

- `points_forEveryFullTenSpent_isOne`
- `points_belowTen_isZero`
- `points_forNegativeTotal_isZero`

Getting there and back:

- `finish_withLoyaltyRequested_opensLoyaltyForThatTotal`
- `finish_withLoyaltyClosed_returnsToTheBasket`

## Proof

| Claim | Evidence | How to check |
| --- | --- | --- |
| Every criterion holds | A test with the same name | `swift test` |
| The tests protect the rules | The main rules broken on purpose, and a test fails each time | `./mutations.sh` |

## Flow

1. On the basket, the shopper taps *Loyalty points*.
2. A sheet shows the points. *Done* closes it.

## Rules and edge cases

- Empty state: an empty basket has no points button, so the screen never opens with nothing to show.
- Errors and offline: none. The points come from the total already on screen.
- Accessibility: the points and their explanation are read together.
- Platforms: runs on macOS 14. The module also supports iOS 17, but there's no iOS app here to run it in.

## Data

- Nothing is stored.

## Out of scope

- The shopper's points balance. This is what the basket would earn, and the screen says so.

## Decisions

- 1 point for every full 10 spent, in the basket's currency.
- [ADR-003](../adr/003-features-talk-through-values.md): the points screen gets a number, not a protocol.
