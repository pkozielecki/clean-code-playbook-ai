---
name: test-strategy
description: Decides what to test and how in a Swift codebase - finds risky untested hotspots, pins legacy behaviour with characterisation tests before refactoring, writes tests named as specifications, and treats hard-to-test code as a design problem. Use when adding tests, refactoring untested code, choosing what to test first, or when code seems impossible to test.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tips 13-16"
---

# Test strategy

Coverage percentage tells you where tests are, not where they matter. Test where bugs are likely and expensive, and let the tests describe what the code is supposed to do.

## Pick what to test first <!-- Clean Code Playbook, tip 15 -->

Don't try to test the whole app. Among the untested files, look for the ones that hit three signals at once:

1. **Changes often** - Run `.agents/skills/test-strategy/scripts/churn.sh 1.year.ago 20` at the repository root. It lists the Swift files changed most often, tests and generated code excluded.
2. **Already fragile** - The file shows up in crash reports, hangs, watchdog terminations or customer complaint tickets. Ask the human for these if you can't reach them.
3. **Commercially important** - It makes a user's happy path possible: sign-in, checkout, payments, anything the business earns money from. Ask the business or check analytics if unsure.

To confirm a file is untested, check the coverage report if the project has one, or search the test targets for the type's name.

Files in that intersection get the next tests. A payment view model that changes weekly and crashes monthly is where the next incident comes from. A CSV export helper nobody has touched in years can wait until someone needs to change it.

## Untested code: pin behaviour first <!-- Clean Code Playbook, tip 13 -->

Before refactoring code without tests, write **characterisation tests**: tests that record what the code does now, right or wrong.

If the code can't run in a test yet, first add the smallest seam, in its own commit: move one hidden dependency to an initialiser parameter (behind a protocol if the test needs a fake) and pass the current one at every call site. Change nothing else, and say in the pull request that this commit had no tests.


1. Call the code with realistic inputs.
2. Assert whatever it currently returns, even if it looks like a bug.
3. Name the test after what it observed:

```swift
@Test func finalPrice_forGoldTierFirstOrder_isCurrently72() {
    // Pinned from production behaviour. Ticket ABC-412 asks whether
    // discounts should compound - don't "fix" this in a refactor.

    // Given
    let calculator = PriceCalculator()

    // When
    let price = calculator.finalPrice(base: 100, tier: .gold, isFirstOrder: true)

    // Then
    #expect(price == 72)
}
```

4. Refactor in a separate commit. The tests must stay green with the same inputs and expected values; only imports and setup may change.
5. Change behaviour, if needed, in yet another commit, updating the pinned tests on purpose.

Never change structure and behaviour in the same commit.

## Name tests as specifications <!-- Clean Code Playbook, tip 14 -->

`subject_condition_expectedResult`, with Given, When and Then sections:

```swift
import Testing
@testable import Checkout

@MainActor
struct CheckoutViewModelTests {
    @Test func total_forGoldTierFirstOrder_compoundsBothDiscounts() async throws {
        // Given
        let basket = FakeBasketService(items: [.fixture(price: 100)])
        let sut = CheckoutViewModel(basket: basket, customer: .goldTier(isFirstOrder: true))

        // When
        try await sut.load()

        // Then
        #expect(sut.total == 72)
    }
}
```

Someone who reads only the test names should understand what the type does. `testCheckout2` tells them nothing. XCTest only runs methods whose name starts with `test`: write `test_total_forGoldTierFirstOrder_compoundsBothDiscounts`.

Use the project's framework. For new tests on Xcode 16 or later, Swift Testing (`@Test`, `#expect`) is the default; XCTest is still needed for UI and performance tests.

## Hard to test means badly designed <!-- Clean Code Playbook, tip 16 -->

If a test needs swizzling, a real network, a sleep, or an `isRunningTests` flag, the code under test has a hidden dependency. Fix the design, not the test:

```swift
// Before: untestable - real network, real clock
final class BasketViewModel {
    private let session = URLSession.shared
    func isExpired(_ basket: Basket) -> Bool { basket.expiry < Date() }
}

// After: dependencies arrive through init
final class BasketViewModel {
    init(basket: BasketLoading, dateProvider: DateProvider = SystemDateProvider()) { ... }
}
```

Only cheap, side-effect-free dependencies (a clock, a formatter) get a production default. Network, storage and analytics are always passed in.

UI tests are the one exception: they run in another process and can't inject anything. Let the composition root pick fakes from a launch argument, inside `#if DEBUG`, and read that argument nowhere else.

## Test doubles

- Follow the project's naming (`Fake` prefix by default: `FakeBasketService`).
- Keep them dumb: return canned values, record calls. A fake that reimplements production logic needs its own tests.
- Put shared fakes in a test-support target so every test target uses the same ones. Don't make an internal protocol `public` for this: use `package` access (skill `module-design`), or keep the fake in that module's own test target.

## What not to test

- Code that only forwards a call with no logic.
- Apple's frameworks.
- Private methods directly. Test them through the behaviour that uses them.

Background: Clean Code Playbook, tips 13-16 (https://swiftandmemes.com/clean-code-playbook/).
