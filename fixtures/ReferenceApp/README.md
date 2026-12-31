# ReferenceApp

The shop from [`SampleApp`](../SampleApp), by the book. Open the 2 side by side to see most of its problems, and one way to solve each. The [ADRs](docs/adr/) say what that costs.

## What it does

Shows a basket and its total, falls back to the last saved basket when there's no connection, and shows the loyalty points the basket would earn.

![ReferenceApp running on iOS: loads a basket with 2 items totalling €33.99, opens the Loyalty points sheet showing 3 points and its explanation, keeps the basket with an orange notice when the server returns HTTP 500, shows a grey offline notice with the saved date and time when the connection drops, and clears the notice once back online.](../../docs/images/reference-app.gif)

```
ShopApp                      connects everything, decides which screen is on show
├── Checkout, Loyalty        features: a factory, a configuration and a result, nothing else public
├── BasketAPI, BasketStorage services: the server, the saved basket
└── Core                     the basket, and the protocol that Checkout and the services share
```

## Side by side

| In `SampleApp` | Here | Tip |
| --- | --- | --- |
| Loyalty imports Checkout to read the total | The App hands Loyalty a number ([ADR-003](docs/adr/003-features-talk-through-values.md)). No protocol needed | 17, 25 |
| `BasketLoading` lets `URLError` through, and `TokenStorage` leaks Keychain types | `BasketLoading` has its own 2 errors, and callers see nothing else | 18 |
| `// TODO: handle offline mode` with no ticket | Offline is a feature with [a spec](docs/features/basket.md) | 3, 30 |
| `URL(string:)!` and `URLSession.shared` inside the loader | The App passes in the address and the session | 16 |
| Every redraw of the parent replaces the view model | The screen's root view owns it, in `@State` | 28 |
| `Task {}` in `.onAppear`, never cancelled | `.task(id:)`, which cancels | - |
| `testCheckout2`, and `MockBasketService` | Tests named after the spec, and fakes called `Fake` | 14 |
| A test that can't fail | [The main rules broken on purpose](mutations.sh), to see a test fail | beyond the book |

Also worth a look:

- **Reasons written down (tip 10):** 4 [ADRs](docs/adr/), with pointers in the code where someone would "fix" the decision.
- **The AI setup (tips 7 and 11):** [`AGENTS.md`](AGENTS.md), filled in for this app, with the lint and format commands.
- **Duplication on purpose (tips 19 and 20):** 2 types that look alike and stay apart. [ADR-004](docs/adr/004-server-and-file-formats-are-separate.md).
- **One reason to change (tip 21):** one loader talks to the server, another wraps it and saves.
- **A protocol with a promise (tip 23):** both loaders run [the same contract test](Tests/TestSupport/BasketLoadingContract.swift).
- **Few public types (tip 26):** no view, view model or loader is public.
- **Proof before code (tips 4 and 30):** each [feature doc](docs/features/) lists its criteria and how to check them.

## Not here, and why

- **People, process and old code** (tips 1, 2, 5, 6, 8, 13, 15, 27 and 29): a small new app has no team, no history and no legacy to show them with.
- **Keeping the rules alive and AI reviews** (tips 9, 12, 31 and 32): that's what the [kit's skills](../../skills/) are for.
- **An extension point** (tip 22): nothing here keeps changing in the same way.
- **Signing in, token storage and the transaction list from `SampleApp`:** this app doesn't need them. The kit shows how to fix a leaky `TokenStorage` ([`module-design`](../../skills/module-design/SKILL.md)) and split a large `UserService` ([`solid-check`](../../skills/solid-check/SKILL.md), tip 24).

## Run it

You need a Mac with Xcode 16 or later. From this folder, in one terminal:

```bash
python3 -m http.server 8000 -d Demo
```

And in another:

```bash
SHOP_API_URL=http://localhost:8000 swift run ShopApp
```

For iOS, open `iOS/ReferenceApp.xcodeproj` and run it in the simulator, with the same server. After a change to `iOS/project.yml`, run `xcodegen generate` in `iOS/`.

Stop the server and refresh: the basket stays, with a note that it may be out of date. Now restart the app, still without the server. It shows a failure, not the saved basket: [that's on purpose](docs/adr/002-saved-basket-only-when-offline.md). To see the saved basket, open the *Saved basket* preview in `BasketView.swift`.

Run the tests with the command in [`AGENTS.md`](AGENTS.md). `./mutations.sh` breaks the main rules one by one and checks that a test notices. It edits the sources while it runs and puts them back, so don't commit meanwhile.

Copying this app? Install the kit in your copy, then change the `../../` paths in `AGENTS.md` and `mutations.sh`.
