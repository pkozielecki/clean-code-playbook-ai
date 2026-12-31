# Design handover: modernising the sample app UIs

Brief for design agents updating the SwiftUI screens across the kit's 3 fixture apps on iOS.

## Goal

Make the sample apps look like modern iOS apps (iOS 17+ minimum, tested on iOS 26.2 Simulator) while keeping the architecture, ADRs, tests and accessibility behaviour intact. Do not invent new business features, payment flows or sign-in screens.

## Where the 3 apps stand

All 3 packages already declare `.iOS(.v17)` and `.macOS(.v14)` in `Package.swift` and contain no `UIKit` or `AppKit` imports outside the `#if os(macOS)` activation-policy guard in `ShopApp.swift`.

| App | Path | App target today | SwiftUI views | Notes for design agents |
| --- | --- | --- | --- | --- |
| `ReferenceApp` | `fixtures/ReferenceApp` | **iOS app added** (`iOS/project.yml`, `iOS/ReferenceApp.xcodeproj`) + macOS SwiftPM executable | `CheckoutView`, `BasketView`, `BasketFailureView`, `LoyaltyView`, `ShopView` | The good example, *by the book*. Start here. |
| `SampleApp` | `fixtures/SampleApp` | SwiftPM library only (no `@main` app target) | `TransactionListView`, `LoyaltyView` | Broken on purpose (see `../../EXPECTED.md`). Do not fix its planted architecture bugs when modernising UI. |
| `NotebookApp` | `fixtures/NotebookApp` | SwiftPM library only (no `@main` app target) | `NotesView` | Broken on purpose (see `../../EXPECTED.md`). Do not fix its planted architecture bugs when modernising UI. |

To run `SampleApp` and `NotebookApp` as full iOS apps, add the same minimal `iOS/project.yml` + `iOS/Info.plist` pattern with a thin `@main` host shell that mounts their existing views.

## Build and run `ReferenceApp` on iOS

From `fixtures/ReferenceApp`:

```bash
# 1. Regenerate Xcode project if iOS/project.yml changes
cd iOS && xcodegen generate && cd ..

# 2. Build for iPhone 17 Simulator (Xcode 27.1, iOS 26.2)
xcodebuild -project iOS/ReferenceApp.xcodeproj \
  -scheme ReferenceApp \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  build

# 3. Run unit tests (must keep passing)
swift test --explicit-target-dependency-import-check error
```

`iOS/Info.plist` sets `NSAppTransportSecurity` → `NSAllowsLocalNetworking = true` so `http://localhost:8000` works in the simulator. The `ReferenceApp` scheme sets `SHOP_API_URL=http://localhost:8000`.

Demo server modes: `ok` (200 JSON from `Demo/basket`), `fail` (HTTP 500), `drop` (closes connection without answering; triggers offline saved-basket fallback on macOS/iOS), `hang` (sleeps 25 s past the 15 s timeout).

## Baseline screens and known UI issues

Observed during macOS Step 0 and iOS Simulator verification:

1. **`BasketView` (`Sources/Checkout/BasketView.swift`)**
   - Plain `List` with 2 items (`Mug`, `Loose-leaf tea, 100 g`), a `Total` row (`€33.99`), and a `Loyalty points` button.
   - Plain unstyled notice text at the top of the list for offline and refresh-failed states.
   - Opportunity: modernise visual hierarchy, card/grouped styling, distinct semantic banners for `offline` vs `refreshFailed`, clear `Total` footer/emphasis, and pull-to-refresh (`.refreshable`) alongside the toolbar refresh button. Keep `.accessibilityElement(children: .combine)` on price rows.
2. **`BasketFailureView` (`Sources/Checkout/BasketFailureView.swift`)**
   - First-load failure state with error title, advice and retry action.
   - Opportunity: use `ContentUnavailableView` with appropriate SF Symbols and clear primary retry button.
3. **`LoyaltyView` (`Sources/Loyalty/LoyaltyView.swift`)**
   - **Bug observed on macOS Step 0:** `ViewThatFits(in: .vertical)` wrapping `summary` and `ScrollView { summary }` caused the macOS sheet to shrink to `458 × 143` pt, hiding the explanation text below `3 points`. Check on iOS and fix the layout so both the points count and explanation are always visible without clipping (test with Large and Accessibility Dynamic Type sizes).
   - Opportunity: modern sheet presentation (`.presentationDetents`, clear points callout, comfortable spacing, prominent *Done* button).
4. **Loading state (`Sources/Checkout/CheckoutView.swift`)**
   - `ProgressView("Loading your basket")`. Keep `ZStack` (not `Group`) because of the `.task(id:)` lifecycle comment in `CheckoutView.swift`.
5. **No-server configuration state (`Sources/ShopApp/ShopApp.swift`)**
   - `ContentUnavailableView("No server address", ...)` shown when `SHOP_API_URL` is missing. Keep this helpful message.

## Hard rules (do not break)

1. **Module boundaries ([ADR-001](adr/001-modules-point-down.md)):** App → Features (`Checkout`, `Loyalty`) → Services (`BasketAPI`, `BasketStorage`) → Core. Features must never import each other.
2. **Public surface:** each feature module exposes only its factory, configuration type and result callback. Keep views, view models and helper styles `internal`.
3. **Value passing ([ADR-003](adr/003-features-talk-through-values.md)):** `Loyalty` receives `basketTotal: Decimal`, never a `Checkout` type or protocol.
4. **Honest offline behaviour ([ADR-002](adr/002-saved-basket-only-when-offline.md)):** never show the saved basket on HTTP 500 or server errors. Always show the saved timestamp when displaying a saved basket. Do not change `offlineCodes` or `CheckoutTexts.swift` phrasing meaning.
5. **Do not weaken tests or mutations:** keep `swift test --explicit-target-dependency-import-check error` and `./mutations.sh` passing. Note that `./mutations.sh` does exact string matching on `CheckoutViewModel.swift`, `CheckoutTexts.swift` and `AppFlow.swift`.
6. **Avoid `SampleApp`/`NotebookApp` logic edits:** if you add iOS host targets for them, do not fix their intentionally broken architecture, concurrency or error handling (those exist to test the kit's review skills).
7. **Design principles:** iOS 17+ native SwiftUI, system semantic colours (light and dark mode), Dynamic Type support, SF Symbols, VoiceOver labels/announcements preserved.

## Proof expected from design agents

- Screenshots on `iPhone 17` Simulator (light and dark mode) for:
  1. Loaded basket (`ok`, `€33.99`)
  2. Empty basket
  3. Loyalty points sheet (`3 points` + full explanation visible)
  4. Refresh failed after HTTP 500 (`fail`)
  5. Offline saved basket with timestamp (`drop` or `hang`)
  6. Back online after refresh (`ok`)
  7. First-load failure state (offline with no saved basket)
- At least 1 screenshot at an Accessibility Dynamic Type size showing wrapping without truncation.
- `swift test --explicit-target-dependency-import-check error` passing.
- `./mutations.sh` passing (all mutations caught).
- `xcodebuild` iOS Simulator build succeeding with no new warnings.
- `python3 scripts/validate.py` passing from the repo root.
