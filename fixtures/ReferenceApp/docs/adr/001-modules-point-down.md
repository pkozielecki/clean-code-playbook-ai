# ADR-001: Modules depend downwards only

- **Status:** Accepted
- **Date:** 2026-12-31
- **Deciders:** The kit's maintainers

## Context

In `SampleApp`, Loyalty imports Checkout to read one number, so every change to Checkout can break Loyalty. An app this small could live in a single module. This one exists to show the boundaries, so it has them.

## Decision

We will use 4 layers, App → Features → Services → Core, with a module per feature and per service. Features don't import each other, and neither do services. The App connects them.

## Alternatives considered

- **One module with folders** - The right start for a real app of this size. Nothing stops an import across folders, though, and that's the thing to show.
- **A shared module that both features use** - It tends to grow until everything depends on it.

## Consequences

- **Easier:** Each module builds and is tested alone. A wrong import stops the build.
- **Harder:** 6 targets, and 4 factories. SwiftPM alone can miss an undeclared import when it rebuilds only what changed, so the build and test commands need an extra flag: see `AGENTS.md`.
- **Watch:** A type in Core that only one module uses. It belongs in that module.

## Links

- Code: `Package.swift`, `Sources/ShopApp/ShopDependencies.swift`
