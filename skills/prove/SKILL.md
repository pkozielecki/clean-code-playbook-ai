---
name: prove
description: Works evidence-first - decides what will prove a change works before writing it, sees the test fail first, implements, breaks the code on purpose to check the tests catch it, then reports what was observed and what was not verified. Use when about to implement or plan a feature or bug fix, when asked to prove, verify or check that something works, and before calling a change done or opening a pull request.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tips 4, 30 and 32, extended beyond the book"
---

# Prove

"It builds and the tests pass" is how an agent describes a change it never saw work. A test written after the code, and never seen failing, may not test anything. A snapshot recorded on its first run can't fail. Choose the proof before the code, gather it while you build, and report what you saw, including what you didn't check.

## 1. Write the proof contract before the code <!-- Clean Code Playbook, tips 4 and 30 -->

For each claim the change makes, write one row:

| Claim | Evidence | How someone else checks it |
| --- | --- | --- |
| Filters reset when the user leaves the screen | `filters_whenUserLeavesScreen_areReset` fails before, passes after | `make test`, the test name |
| The empty state shows when nothing matches | Screenshot of the list with no matches, light and dark | `build/evidence/filters-empty/` |

Take the claims from the acceptance criteria (skill `spec-check`) or the feature doc. A plan without this table isn't ready to present. For a small change with no plan, put the table in the pull request description.

## 2. Pick the evidence for the change

The strongest row that applies wins. A change that is both UI and logic needs both.

| Change | Before you change the code | After |
| --- | --- | --- |
| Bug fix | A test that reproduces the bug. Keep its failing output. | The same test passes; the full suite passes. |
| Logic or feature | Tests for each rule, seen failing. | Passing, plus a mutation check on the riskiest rule (step 4). |
| Guard (anything protecting data, money, secrets or permissions) | Tests for allowed and refused cases. | A mutation check on every guard. Not optional. |
| View or UI | Snapshot tests or screenshots of the current state. | New images, opened and described, light and dark, large text (not on macOS). For labels and values: a UI test on the element's `label` and `value`. |
| Flow or navigation | A UI test that can't reach the new screen yet. | UI test screenshots of the real app. |
| Data or configuration (JSON, strings, rules files) | A test that fails on a deliberately broken entry. | Passing, and a person reads a sample. |
| Performance | A measurement before the change, with the tool and the numbers. | The same measurement after, same conditions. |
| Refactor | Characterisation tests that pass before the refactor starts and fail when you mutate the code you'll restructure (step 4; skill `test-strategy`). | The same tests passing, inputs and expected values unchanged. |
| A fact about the outside world (an API, the OS, a device) | A recorded spike: a playground or read-only commands, with the output kept in the repo. | Code relies only on what the spike showed. |
| Docs, comments, typos | Nothing. | Nothing. |

## 3. See it fail first

Write the test, run it, and check it fails *for the right reason*: the assertion you expect, not a compile error or a missing fixture. For a type or method that doesn't exist yet, add the signature first, returning a wrong but valid value (not `fatalError()`, which crashes the run). Keep the line that shows the failure. A test that passes before the change proves nothing about the change.

Then write the smallest change that makes it pass, and run the full suite.

## 4. Break it on purpose

For the riskiest rule in the change, and for every guard, change the production code so it's wrong and check that a test fails. Then put it back. This script does both, and restores the file even after Ctrl-C. If it was killed outright (a tool timeout), undo the mutation by hand:

```bash
.agents/skills/prove/scripts/mutation-check.sh \
  Sources/Checkout/DiscountRules.swift 'if order.isFirst' 'if !order.isFirst' \
  -- swift test --filter DiscountRulesTests
```

- **CAUGHT** (exit 0): a test failed with the code broken, and passes without the mutation. The tests protect this rule.
- **NOT CAUGHT** (exit 1): every test passed with the code broken. Write the missing test, then run the mutation again.
- **Could not run** (exit 2): the text wasn't found exactly once, the mutation didn't compile, no tests ran, the output doesn't say which test failed, or the command fails on the original code too. Pick a mutation that compiles: invert a condition, return early, change a boundary (`<` to `<=`), drop a call.

No mutation tool at hand? Make the same change by hand, run the tests, and undo it with the opposite edit. Never use `git checkout`, `git restore` or `git stash` for that: they'd take your uncommitted change with them. Either way, record which mutation and which tests caught it.

## 5. Observed, not intended

- Report what you saw: "`filters_whenRequestFails_keepPreviousResults` failed with `expected 3, got 0`, then passed". Not "should work", not "looks right".
- An exit code alone isn't evidence. Neither is "it builds".
- Open every image you cite. If you can't view images, say so under Not verified.
- Good news is suspect: a result cleaner than expected gets a second look before anyone relies on it.
- Coverage is information, not proof. A covered line can still be untested.

## 6. Report

End every change with two sections, in the pull request description and in your summary:

```markdown
## Proof (observed)
- `filters_whenUserLeavesScreen_areReset`: failed before (`expected [], got [.date]`), passes after.
- Mutation `if !filters.isEmpty` → `if true` in FilterStore.swift: CAUGHT by 2 tests.
- Screenshots: build/evidence/filters-empty/light.png, dark.png (opened: empty-state text and icon present).

## Not verified
- iPad layout; iOS 17 (tested on iOS 26 simulator only).
- VoiceOver announcement (checked the label in code, not with VoiceOver running).
```

"Not verified: nothing" is almost never true. A reviewer trusts a report that names its gaps more than one that claims none.

Background: Clean Code Playbook, tips 4, 30 and 32, extended beyond the book with the proof contract and mutation checks (https://swiftandmemes.com/clean-code-playbook/).
