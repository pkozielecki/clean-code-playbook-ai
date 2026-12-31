---
name: solid-check
description: Checks Swift types and protocols against the SOLID principles in practical terms - one reason to change, extension points only where change happens, substitutable conformers with tested contracts, and small protocols named after the question they answer. Use when designing or reviewing types and protocols, when a type keeps growing, or when asked about SOLID, SRP, OCP, LSP or ISP.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tips 21-24"
---

# SOLID check

SOLID is useful as four questions about change, not as five rules to apply everywhere. Ask each question only where the answer could change the design.

## Single responsibility: who asks for changes? <!-- Clean Code Playbook, tip 21 -->

A type has one responsibility when one group of people (one actor) asks for its changes.

- List who would request changes to the type: product, design, legal, the backend team, analytics.
- More than one: split along those lines. A `ReceiptFormatter` that both formats prices (design) and computes tax (finance) changes for two reasons and breaks for both.
- Don't split by line count or method count. A long type with one reason to change is fine; two tiny types that always change together should be one.

## Open-closed: where does change actually happen? <!-- Clean Code Playbook, tip 22 -->

Add an extension point only on the axis that changes.

- Look at the history (`git log -p` on the file) or ask: what got added here in the last year? New payment methods? New analytics events? New screen types?
- That axis gets a protocol or a registry, so a new case is a new type, not an edit to working code. An enum suits a closed set, where you want the compiler to list every `switch` to update.
- Every other axis stays a plain `switch` or `if`. An extension point on an axis that never changes is speculative generality: it costs reading time forever.

## Liskov substitution: can every conformer stand in? <!-- Clean Code Playbook, tip 23 -->

A conformer must honour the protocol's contract, not just its signatures.

1. Write the contract down as a doc comment: preconditions, what's returned, what's thrown, side effects, threading, whether it may cache.

```swift
protocol PaymentProcessor {
    /// Checks whether the user can pay `amount` from where they are *right now*.
    /// - Important: Resolve the user's location on every call. Never cache it.
    func verifyFunds(amount: Decimal) async throws -> Bool
}
```

2. Write one shared contract test, and call it from the test suite of every conformer:

```swift
// Shared by the test suites of every PaymentProcessor
func assertResolvesLocationOnEveryCall(
    _ makeSUT: (FakeLocationService) -> PaymentProcessor
) async {
    let location = FakeLocationService(country: .portugal) // counts how often it's asked
    let sut = makeSUT(location)
    _ = try? await sut.verifyFunds(amount: 10)
    let requestsAfterFirstCall = location.requestCount

    _ = try? await sut.verifyFunds(amount: 10)

    #expect(location.requestCount > requestsAfterFirstCall)
}
```

A new conformer has to prove it keeps the promise before it ships. A processor that quietly cached the location fails here, not in production.

3. Warning signs: a conformer that throws `notImplemented`, ignores a parameter, caches what others fetch fresh, or needs callers to check its concrete type (`if processor is CryptoProcessor`).

Updating a dependency or an SDK is the same substitution: same API, new implementation. Cover the swap with integration tests or roll it out behind a feature flag.

## Interface segregation: what question does this protocol answer? <!-- Clean Code Playbook, tip 24 -->

- Name the protocol after the question its callers ask (`SessionProvider`: "who is signed in?"). If a new method doesn't fit the name, it belongs in another protocol.
- More than ~5 requirements is a warning sign. Check which callers use which methods; groups that never overlap are separate protocols.
- Splitting a large protocol that many types use, without breaking them:

```swift
@available(*, deprecated, message: "Inject SessionProvider, LoyaltyPointsProvider, etc. instead")
protocol UserService: Sendable,
                      SessionProvider,
                      NotificationPreferencesProvider,
                      LoyaltyPointsProvider { }
```

Existing conformers keep compiling. Move callers to the narrow protocols one by one, then delete the old one. Keep `Sendable` (and any actor isolation) on every new protocol, or code that relied on it stops compiling.

If the project installed Clean Code Playbook Kit's configs, `scripts/check_protocol_size.py` flags protocols over 5 requirements, locally or in CI.

## Report

For each type or protocol: which question failed, the concrete consequence, and a before-and-after sketch of the fix. If every question passes, say so in one line.

Background: Clean Code Playbook, tips 21-24 (https://swiftandmemes.com/clean-code-playbook/).
