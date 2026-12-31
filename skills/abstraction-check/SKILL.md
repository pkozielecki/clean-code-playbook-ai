---
name: abstraction-check
description: Decides whether a Swift protocol or abstraction should exist, checks it for leaked implementation details, designs shared shapes for similar types, and unwinds abstractions that have gone wrong. Use when adding or reviewing a protocol, wrapping a framework or third-party SDK, unifying similar types, or when a shared function keeps growing flags.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tips 17-20"
---

# Abstraction check

An abstraction is a bet that something will change or needs replacing. A good one pays for itself in tests and swaps; a wrong one taxes every change that touches it.

## 1. Should this protocol exist? <!-- Clean Code Playbook, tip 17 -->

Add a protocol for one of these reasons:

- **To postpone a decision** - The backend isn't chosen, the SDK might be replaced, the feature is behind an experiment.
- **To fake a dependency in tests** - The real one talks to the network, disk, clock, keychain or another process.
- **To unify types that already exist** - Three payment providers, one caller (section 3).
- **To break a forbidden module import** - The protocol moves down to Core, the implementation stays (skill `module-design`).

Don't add one when:

- The type is a pure function or a value: test it directly.
- There's one conformer, no test fake, nothing undecided and no import to break. A protocol "for flexibility" is cost now for a benefit that rarely arrives.

Name the protocol after the question its callers ask: `SessionProvider`, `BasketLoading`, `TokenStorage`. Not after the implementation it happens to have: `UserService`, `KeychainManager`.

## 2. Does it leak? <!-- Clean Code Playbook, tip 18 -->

Read every requirement's signature and error type. The protocol leaks if a caller has to know how it's implemented:

| Leak | Example | Domain version |
| --- | --- | --- |
| Framework types | `func save(_ token: String, accessibility: CFString)` | `func save(_ token: String) throws` |
| Transport types | `func send(_ request: URLRequest)` | `func placeOrder(_ order: Order) async throws -> Receipt` |
| Persistence types | `func fetch() -> [NSManagedObject]` | `func fetchOrders() -> [Order]` |
| Implementation errors | throws `KeychainError(status: OSStatus)` | throws `TokenStorageError.notFound` or `.unavailable`, documented in the protocol |

Test: imagine an in-memory implementation. If it has to import the framework, ignore a parameter (`accessibility`) or invent a value (`OSStatus`), the protocol leaks. Map implementation errors into the protocol's own error vocabulary inside the implementation, and keep failures that callers handle differently apart: "no token" isn't "can't read it now".

## 3. Shared shape for similar types <!-- Clean Code Playbook, tip 19 -->

When several types do similar things (three payment providers, two analytics SDKs):

1. List what every caller actually uses from each type.
2. The protocol is the intersection: the smallest common set, not the union.
3. Wrap each concrete type in an adapter that conforms. Provider-specific extras stay in the adapter, configured once, not exposed through the protocol.
4. If a requirement only makes sense for one type, it doesn't belong in the shared protocol.

## 4. The wrong abstraction <!-- Clean Code Playbook, tip 20 -->

Signs: a shared function with boolean or enum parameters that exist for one caller each; `if` branches on the caller's identity; every change to one caller risks the others.

Prefer duplication to the wrong abstraction. To unwind it:

1. **Inline** - Copy the shared code back into each caller.
2. **Remove unused paths** - In each copy, delete the branches that caller never takes.
3. **Re-extract** - Only if the remaining copies are still genuinely the same, extract again, without flags.

Do this in separate, behaviour-preserving commits, with characterisation tests first if the code is untested (skill `test-strategy`).

If the abstraction is public API used by other teams, deprecate first (`@available(*, deprecated, message: "Use OrderPlacing instead")`) and remove later. Someone depends on every observable behaviour of a public API, including the ones you didn't mean to promise.

## Report

For each protocol checked: keep, change or remove, and why in one sentence. For changes, show the before and after signatures.

Background: Clean Code Playbook, tips 17-20 (https://swiftandmemes.com/clean-code-playbook/).
