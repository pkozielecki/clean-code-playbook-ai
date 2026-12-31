---
name: observable-migration
description: Migrates SwiftUI state from ObservableObject, @Published, @StateObject, @ObservedObject and @EnvironmentObject to the Observation framework (@Observable), settling view-model ownership first and avoiding the redraw and re-initialisation traps. Use when adopting @Observable, raising the deployment target to iOS 17 or later, or when a migrated view reloads or loses state unexpectedly.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tip 28"
---

# Observable migration

The macros are the easy part. The migration breaks when nobody knows which view owns which view model: `@StateObject` used to hide that question, and `@Observable` doesn't.

## Requirements

Observation needs iOS 17, macOS 14, watchOS 10, tvOS 17 or visionOS 1. If the deployment target is lower, stop and say so: migrating only the screens behind `if #available` doubles the state code to maintain.

## 1. Settle ownership first <!-- Clean Code Playbook, tip 28 -->

For each view model, decide its single owner before touching any code:

| Who creates it | Owner holds it as | Everyone else receives it as |
| --- | --- | --- |
| The view itself, for its own lifetime | `@State private var viewModel = ...` | Plain property, or `@Bindable` for bindings |
| A parent view model, or a coordinator that outlives the view | A stored property of that object | Plain property, or `@Bindable` for bindings |
| A factory function (`CheckoutFactory.makeView`) | It can't own anything: the root view it builds holds the view model in `@State`, assigned in its `init` | Plain property, or `@Bindable` for bindings |

If two places create the same view model, or none clearly does, fix that first, in a separate commit.

## 2. Map the old wrappers

| Before | After |
| --- | --- |
| `class VM: ObservableObject` | `@Observable @MainActor final class VM` |
| `@Published var items: [Item] = []` | `var items: [Item] = []` |
| `var cache = ...` without `@Published` | If no view reads it, even through a computed property: `@ObservationIgnored var cache = ...`. Otherwise leave it a plain `var` |
| `@StateObject private var vm = VM()` in the owner | `@State private var vm = VM()` |
| `@ObservedObject var vm: VM` | `let vm: VM` (or `var`), or `@Bindable var vm: VM` when you need `$vm.property` |
| `@EnvironmentObject var vm: VM` | `@Environment(VM.self) private var vm`; for `$vm.property`, add `@Bindable var vm = vm` in `body` |
| `.environmentObject(vm)` | `.environment(vm)` |
| `@AppStorage` in the view model | Move it to the view. If the view model needs it and nothing else writes the key: a property read from `UserDefaults` in `init` and saved in `didSet`. Otherwise inject one shared `@Observable` settings object that does this. `@ObservationIgnored @AppStorage` compiles, but views stop updating |

Remove `import Combine` when nothing else uses it. Any Combine pipeline (`$items.sink`) on a `@Published` property needs a replacement: `didSet` or an `AsyncStream`. `withObservationTracking` isn't one: it fires once, before the value changes, and has to be registered again.

## 3. Avoid the traps <!-- Clean Code Playbook, tip 28 -->

**A plain property re-creates the view model.**

```swift
// Before: looks harmless, re-creates the view model on every parent redraw
struct TransactionListView: View {
    let viewModel = TransactionListViewModel()
    var body: some View { ... }
}

// After: the view owns it for its whole lifetime
struct TransactionListView: View {
    @State private var viewModel = TransactionListViewModel()
    var body: some View { ... }
}
```

With `ObservableObject`, a plain `let` observed nothing, so the screen visibly failed to update and someone fixed it. With `@Observable`, a plain property is observed just fine, so the bug hides: the screen updates, but every parent redraw quietly swaps in an empty view model: loaded data and input disappear, and `.task` doesn't run again to bring them back.

**`@State`'s initial value can be evaluated on every init of the view.** Before Xcode 27 the expression runs every time the parent redraws, though SwiftUI keeps only the first instance. Xcode 27 evaluates an inline default once, but a view model built in the view's `init` or in a factory is still built every time. Keep view model initialisers cheap and side-effect free: no network calls, no timers, no subscriptions. Start work in `.task`, which also cancels when the view disappears:

```swift
.task { await viewModel.load() }
```

To inject dependencies, declare `@State private var viewModel: VM` with no default and assign it in `init`, after the other properties. With an inline default, the assigned value is discarded. If it's built from an input that can change on screen (a split view's selected order), add `.id(order.id)` where the view is created: `@State` keeps the first view model, so the view would stay on the first order.

**Observation tracks what `body` reads.** A view that reads a property only inside a closure that runs later (a button action) doesn't redraw when it changes. Usually that's what you want; check it's not hiding a bug.

## 4. Migrate in order

1. Leaf view models first: no children, few dependants.
2. One view model per commit, with its views.
3. Then parents, then environment objects.
4. Tests: assertions usually stay the same. If the view model is newly `@MainActor`, annotate its tests too; don't drop the annotation to make them compile. Remove `XCTestExpectation`s that waited on `@Published` publishers; assert on the property after `await`.

## 5. Verify

- The app builds, and this search finds only what you left on purpose: `grep -rnE "ObservableObject|@Published|@StateObject|@ObservedObject|@EnvironmentObject|\.environmentObject\(|import Combine" --include="*.swift" --exclude-dir=.build .`
- For each migrated screen: navigate in, change state, rotate or resize, background and foreground, navigate away and back. State persists where it should, and resets where it should.
- Add `let _ = Self._printChanges()` to a suspicious view's `body` temporarily to see what triggers its redraws. Remove it before committing.

Background: Clean Code Playbook, tip 28 (https://swiftandmemes.com/clean-code-playbook/).
