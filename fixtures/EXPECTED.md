# Expected findings

2 small Swift packages with planted problems, each one something a compiler won't catch, and 1 without:

- **`SampleApp`** - A shop. CI builds it, runs its tests and checks the tool rows below.
- **`NotebookApp`** - Notes with sync. It checks that the rules work on code they weren't written against, so don't tune a rule to it: [see below](#notebookapp).
- **`ReferenceApp`** - The same shop, by the book. It checks that the kit stays quiet about good code: [see below](#referenceapp).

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

## NotebookApp

10 problems for `swift-review`, all different from the ones in `SampleApp`:

| Planted problem | File | Lane |
| --- | --- | --- |
| `Sync` imports `Analytics`: a service importing a service (tip 25) | `Package.swift`, `Sources/Sync/SyncService.swift` | architecture, P1 |
| A repeating timer that holds the service and is never invalidated | `Sources/Sync/SyncService.swift` | correctness, P1 |
| The sync token is printed to the log | `Sources/Sync/SyncService.swift` | correctness, P1 |
| `newestTitle` force-unwraps `first` and crashes with no notes (tip 7) | `Sources/Notes/NotesViewModel.swift` | correctness, P1 |
| `update` ignores a failed save | `Sources/Notes/NotesViewModel.swift` | correctness |
| `NoteEditor` keeps the first note in `@State` when the selection changes | `Sources/Notes/NotesView.swift` | ui-conventions |
| The trash button has no accessibility label | `Sources/Notes/NotesView.swift` | accessibility, P1 |
| `isWidget`, a flag that serves one caller (tip 20) | `Sources/Core/NoteFormatter.swift` | architecture |
| `load_withStoredNotes_showsThem` waits with a fixed `sleep` | `Tests/NotesTests/NotesViewModelTests.swift` | testability |
| `delete_withOneNote_removesIt` asserts something that's always true | `Tests/NotesTests/NotesViewModelTests.swift` | testability |

**Real bugs nobody planted:** `errorMessage` is set but never shown, `updatedAt` never changes after an edit, and deleting the selected note leaves its editor open.

When a review misses one of these, fix the rule in general terms, then plant something new here. Once a rule has been written for a problem, finding that problem proves nothing.

## ReferenceApp

Nothing is planted here, so any finding is either a mistake in the app or noise from the kit. Both are worth fixing.

| Check | Must report |
| --- | --- |
| `swiftlint --strict`, `swiftformat --lint` and `check_protocol_size.py --strict` | Nothing |
| `scripts/check_reference_app.py`: modules, public types, specs, rules and ADR links | Nothing. `scripts/test_scripts.py` runs it, and also breaks the app to see it complain |
| `swift test`, with the flag from its `AGENTS.md` | No failures, no warnings |
| `./mutations.sh` | Every broken rule caught by a test |
| `swift-review` | No P1. A P2 needs a real failure scenario that its ADRs and feature docs don't already accept |

Its screens haven't been checked on a device yet: see the *Proof* table in its [basket spec](ReferenceApp/docs/features/basket.md).

## Setup scan

`scripts/test_scripts.py` checks these in CI, together with `--check` and `mutation-check.sh`:

| `scan_project.py fixtures/SampleApp` must report | Because |
| --- | --- |
| Modules `Sources/Checkout`, `Sources/Core`, `Sources/Loyalty`, `Sources/Storage` | They're the code map |
| Risky area `secrets` in `Sources/Storage`, `networking` in `Sources/Checkout` | `TokenStorage` uses the Keychain, the loader uses `URLSession` |
| Test double prefix `Mock`, iOS 17 and macOS 14, `swift test` | So the interview proposes the project's own answers |
