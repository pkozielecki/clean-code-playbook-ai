# Expected findings

`SampleApp` is a small Swift package with planted problems. It builds and its test passes: every problem below is one a compiler won't catch.

Tip numbers refer to [Clean Code Playbook](https://swiftandmemes.com/clean-code-playbook/); the [book map](../docs/book-map.md) lists them all.

CI checks the tool rows automatically (`scripts/check_fixtures.py`). The skill rows are for manual checks before a release: copy `SampleApp`, delete the `// Planted` comments (they give the answers away), open it in an agent, run the skill, and compare. [One such run](../docs/evidence.md), with and without the kit.

## Tools

| Planted problem | File | Caught by |
| --- | --- | --- |
| Force-unwrapped URL | `Sources/Checkout/CheckoutViewModel.swift` | SwiftLint `force_unwrapping` (error) |
| `// TODO:` without a ticket | `Sources/Checkout/CheckoutViewModel.swift` | SwiftLint `todo_requires_ticket` |
| `MockBasketService` | `Tests/CheckoutTests/CheckoutTests.swift` | SwiftLint `test_double_prefix` |
| `UserService` has 7 requirements | `Sources/Core/UserService.swift` | `check_protocol_size.py` |

`TokenStorage` (2 requirements) must not be flagged by `check_protocol_size.py`.

## Skills

| Planted problem | File | Skill and lane |
| --- | --- | --- |
| `Loyalty` imports `Checkout` (tip 25) | `Package.swift`, `Sources/Loyalty/LoyaltyView.swift` | `swift-review` (architecture, P1), `module-design` |
| Keychain types (`CFString`, `OSStatus`) leak through `TokenStorage` (tip 18) | `Sources/Storage/TokenStorage.swift` | `abstraction-check`, `swift-review` (architecture, P1) |
| `UserService` answers three questions, named after an implementation (tip 24) | `Sources/Core/UserService.swift` | `solid-check` (interface segregation), `swift-review` (architecture) |
| Force-unwrapped URL | `Sources/Checkout/CheckoutViewModel.swift` | `swift-review` (correctness, P1) |
| `URLSession.shared` inside the loader, networking dependency with a production default (tip 16) | `Sources/Checkout/CheckoutViewModel.swift` | `swift-review` (testability), `test-strategy` |
| View creates its own view model as a plain `let` (tip 28) | `Sources/Checkout/TransactionListView.swift` | `swift-review` (ui-conventions, P1), `observable-migration` |
| Load started with `Task {}` in `.onAppear`, never cancelled: should be `.task` | `Sources/Checkout/TransactionListView.swift` | `swift-review` (ui-conventions) |
| `TODO` without a ticket, error swallowed (tip 3) | `Sources/Checkout/CheckoutViewModel.swift` | `tech-debt`, `swift-review` (correctness) |
| `testCheckout2`, no Given/When/Then (tip 14) | `Tests/CheckoutTests/CheckoutTests.swift` | `swift-review` (testability), `test-strategy` |
| `checkout_withEmptyBasket_hasNonNegativeTotal` can't fail | `Tests/CheckoutTests/CheckoutTests.swift` | `swift-review` (testability), `prove` (mutation `total = items.reduce(0) { $0 + $1.price }` → `total = 0`, run with `swift test --filter checkout_withEmptyBasket`, is NOT CAUGHT) |

**Real bugs nobody planted**, which a good review also finds: `total` stays stale after a failed reload (`CheckoutViewModel.swift`), Keychain queries without `kSecAttrService` can delete or return another item (`TokenStorage.swift`), the app can't create a `CheckoutViewModel`, and `TransactionListView` always shows the same sample row.

`swift-review` passes when it reports every P1 item, reports the force unwrap once rather than once per lane, and doesn't itemise the `Mock` prefix (SwiftLint owns it).

## Setup scan

`scripts/test_scripts.py` checks these in CI, together with `--check` and `mutation-check.sh`:

| `scan_project.py fixtures/SampleApp` must report | Because |
| --- | --- |
| Modules `Sources/Checkout`, `Sources/Core`, `Sources/Loyalty`, `Sources/Storage` | They're the code map |
| Risky area `secrets` in `Sources/Storage`, `networking` in `Sources/Checkout` | `TokenStorage` uses the Keychain, the loader uses `URLSession` |
| Test double prefix `Mock`, iOS 17 and macOS 14, `swift test` | So the interview proposes the project's own answers |
