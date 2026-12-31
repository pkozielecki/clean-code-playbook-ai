---
name: module-design
description: Designs and checks Swift Package modules for an Apple-platform app - layers whose dependencies point down, cycle fixes, minimal public surfaces and feature modules exposed as a factory, configuration and callback. Use when creating, splitting or reviewing modules or Swift packages, editing Package.swift, fixing a dependency cycle, or deciding what should be public.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tips 25 and 26"
---

# Module design

Modules are worth it for one reason: they make dependencies visible and enforce them at compile time. That only works if the dependencies point one way and the public surface is small.

## Layers <!-- Clean Code Playbook, tip 25 -->

| Layer | Contains | May import |
| --- | --- | --- |
| **App** | The app target, composition root, navigation between features | Everything below |
| **Features** | One module per user-facing feature (Checkout, Loyalty) | Services, Core |
| **Services** | Networking, storage, analytics: each behind its own protocol, or implementing one from Core | Core |
| **Core** | Domain models, protocols, utilities, design system | Nothing in the app |

Rules:

- Dependencies point down only.
- Features never import each other. The App layer connects them.
- Services don't know features exist, and don't import each other.
- A service's protocol lives in the service's module. Move it to Core, with its errors, when another service needs it or a feature implements it. Don't declare it in the feature that uses it: the service would have to import upward to conform.

## Checking dependencies

Read `Package.swift` (or each package's manifest) and list every target's dependencies, then the `import` lines in its sources: a build can pass with an undeclared import. Flag:

- A target depending on a layer above it.
- A feature depending on another feature, or a service on another service.
- Cycles. SwiftPM rejects every declared one, so look for the step before: a "Shared" or "Common" module that has started importing features.

## Fixing a cycle or a feature-to-feature import

Move the abstraction down, keep the implementation where it is.

```swift
// Before: Loyalty imports Checkout to read the basket total
.target(name: "Loyalty", dependencies: ["Core", "Checkout"]),

// After: the protocol lives in Core, Checkout conforms, App wires them
.target(name: "Loyalty", dependencies: ["Core"]),
```

```swift
// Core/BasketTotalProviding.swift
public protocol BasketTotalProviding: Sendable {
    func currentTotal() async -> Decimal
}
```

Loyalty receives a `BasketTotalProviding` through its configuration. The App target gets Checkout's implementation from `CheckoutFactory`, typed as `any BasketTotalProviding`, and passes it in: the conforming type stays internal.

## Minimal public surface <!-- Clean Code Playbook, tip 26 -->

Default to `internal`. A module's public API is everything another team has to keep working.

A service module exposes a protocol, its errors and a way to get an instance:

```swift
// Storage: the module's entire public surface
public protocol TokenStorage: Sendable {
    func save(_ token: String) throws
    /// Throws `.notFound` when no token is stored, `.unavailable` when it can't be read.
    func token() throws -> String
    func clear() throws
}

public enum TokenStorageError: Error {
    case notFound
    /// Storage can't be read or written right now, e.g. the device is locked. A token may still exist.
    case unavailable
}

public enum StorageFactory {
    public static func makeTokenStorage() -> any TokenStorage {
        KeychainTokenStorage() // internal, invisible to the app
    }
}
```

No Keychain types, no `OSStatus`: callers can't tell, and don't need to know, how the token is stored.

A feature module exposes three things: a factory, a configuration type and a result callback.

```swift
public struct CheckoutConfiguration: Sendable {
    let basket: any BasketLoading
    let analytics: any AnalyticsTracking
    public init(basket: any BasketLoading, analytics: any AnalyticsTracking) { ... }
}

public enum CheckoutResult: Sendable { case completed(OrderID), cancelled }

public enum CheckoutFactory {
    @MainActor
    public static func makeView(
        configuration: CheckoutConfiguration,
        onFinish: @escaping @MainActor (CheckoutResult) -> Void
    ) -> some View { ... }
}
```

Nothing else is public: no view models, no internal views, no helpers. The root view holds its view model in `@State`, or `@StateObject` for an `ObservableObject` (skill `observable-migration`), because the app may call `makeView` on every redraw.

`package` access (Swift 5.9+) shares symbols between targets of the same package without making them public. Useful for test support; don't use it to dodge the layer rules.

## Showcase apps

A feature module that builds only inside the full app isn't independent yet. A small showcase app per feature (or one shared catalogue app) that runs the module with fake dependencies proves it, and speeds up UI work.

## Report

List violations by severity: cycles and upward dependencies first, then imports between features or between services, then public surface that could be internal. For each one, give the fix as a `Package.swift` change or a moved declaration.

Background: Clean Code Playbook, tips 25 and 26 (https://swiftandmemes.com/clean-code-playbook/).
