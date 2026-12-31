# AGENTS.md

Swift codebase for Apple platforms. Rules from the [Clean Code Playbook](https://swiftandmemes.com/clean-code-playbook/), installed by Clean Code Playbook Kit 0.1.0. Detailed workflows live in skills (`.agents/skills/`). Where a skill's paths, names or formats differ from this file, this file wins.

## Project
<!-- Clean Code Playbook, tip 11. Run the project-setup skill to fill this in from your code, or replace it by hand. Keep it to a few lines. -->
- App: <what it does, in one sentence>
- Vocabulary: <words that mean something specific here, e.g. session, account, profile>
- Code map: <real paths, e.g. `Packages/Core/`, `Packages/Features/Checkout/`>
- Decisions: `docs/adr/`. Link an ADR instead of restating it.

## Commands
<!-- Replace with your project's exact commands (the project-setup skill finds and checks them). -->
- Build: `xcodebuild -scheme <Scheme> -destination '<Destination>' build`
- Test: `xcodebuild -scheme <Scheme> -destination '<Destination>' test`
- Lint: `swiftlint --strict`
- Format: `swiftformat` on changed files before committing, never as a build step

## Before writing code <!-- Clean Code Playbook, tips 4, 29 and 30 -->
- Unclear request, or a feature without acceptance criteria: ask first (skill `spec-check`). Never invent requirements.
- Decide what will prove the change works before writing it: a test you see fail first, a screenshot, a measurement (skill `prove`).
- Plan changes as pull requests of at most ~500 changed lines (skill `pr-prep`).

## Code <!-- Clean Code Playbook, tips 3 and 16-26 -->
- Inject dependencies through initialisers. Only cheap, side-effect-free ones (clock, formatter) get production defaults.
- Add a protocol only to postpone a decision, fake a dependency in tests, unify types that already exist, or break a forbidden module import. Name it after the question it answers: `SessionProvider`, not `UserService`.
- Protocol signatures and errors use the domain's types, never the implementation's (skill `abstraction-check`).
- Prefer duplication to an abstraction that grows flags for individual callers.
- Default to `internal`. Make public only what callers need.
- Module dependencies point down: App → Features → Services → Core. Features never import each other (skill `module-design`).
- Every shortcut needs a person's OK and a real ticket: `// TODO - ABC-123: what and why`. Never invent a ticket ID; ask for one.

## Tests <!-- Clean Code Playbook, tips 13-16 -->
- Changed logic gets tests, named as sentences: `subject_condition_expectedResult`, with Given, When and Then sections. Use the test framework the project already has. Only XCTest needs a `test_` prefix, or the test never runs.
- Untested code: pin current behaviour with characterisation tests before refactoring, and never change structure and behaviour in one commit (skill `test-strategy`).
- Code that's hard to test needs a design fix, not swizzling or test-only flags (one exception, for UI tests: skill `test-strategy`).
- Done means observed: say which tests you saw fail and pass, and what you didn't verify. "Should work" is not a result.

## Never <!-- Clean Code Playbook, tips 7, 10, 24 and 32 -->
- Force unwrap, `try!` or `as!` in production code.
- Add a method to a protocol whose name doesn't cover it. Split the protocol instead.
- Apply a review fix that could change behaviour without asking.
- Delete code that looks pointless before checking its ADR, comments and `git blame` (skill `adr`).

## Reviewing a change <!-- Clean Code Playbook, tips 31 and 32 -->
- Asked to review or check a pull request, a branch or a diff: use the skill `swift-review`, and read the brief of every lane you run. This file alone isn't a review checklist.

## House conventions
<!-- The book's defaults. Edit them to match your team. -->
- Test doubles use the `Fake` prefix: `FakeBasketService`.
- UI state uses `@Observable` (`ObservableObject` below iOS 17 or macOS 14), and every view model has exactly one owner.
- A feature module exposes a factory, a configuration type and a result callback. Nothing else is public.
- Architecture decisions live in `docs/adr/NNN-title.md`.
