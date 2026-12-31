---
name: pr-prep
description: Plans a feature as a sequence of small pull requests (at most ~500 changed lines each), measures the size of the current branch, runs a self-review checklist and writes the pull request description. Use when planning how to split work, before opening a pull request, when a branch has grown too large, or when asked to prepare, describe or split a PR.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tip 29"
---

# PR prep

Reviewers find real problems in small pull requests and approve large ones out of exhaustion. Keep each pull request under ~500 changed lines, generated code excluded.

## Plan the stages <!-- Clean Code Playbook, tip 29 -->

Before writing code, split the feature into pull requests that each build, pass tests and could ship on their own. A typical order:

1. **Groundwork** - New types, protocols, a feature flag, refactors that change no behaviour. Tests that pin current behaviour, if the code is untested.
2. **Behaviour** - The logic, behind the flag, with its tests.
3. **UI** - Views wired to the logic, with previews and accessibility.
4. **Cleanup** - Remove the flag and the old path, delete dead code.

Write the plan as a numbered list: title, what changes, estimated size. If a stage is estimated over 500 lines, split it again.

Never mix a refactor and a behaviour change in one pull request: the reviewer can't tell which diff lines are supposed to change behaviour. One exception: a small move-on-touch in a migrating project (skill `legacy-migration`), in its own commit and named in the description.

## Measure the branch

```bash
git diff --shortstat "$(git merge-base origin/main HEAD)"
```

Replace `origin/main` with the base branch, and add untracked new files (`git ls-files --others --exclude-standard`): `git diff` doesn't count them. Exclude generated files (`*.generated.swift`, snapshots, `Package.resolved`, project files) when judging size.

Over ~500 lines: propose a split along the stages above before going further. Moving code without changing it can go in its own pull request, which reviewers can skim.

## Self-review before opening

Read the whole diff as a reviewer would, and check:

- [ ] Every changed line belongs to this pull request's goal. No drive-by changes, apart from a move-on-touch in its own commit.
- [ ] No debugging leftovers: `print`, commented-out code, temporary flags.
- [ ] Changed logic has tests named as sentences, seen failing before the change.
- [ ] The proof is gathered and read, and the gaps are listed under Not verified (skill `prove`).
- [ ] Every shortcut has `// TODO - ABC-123: what and why`.
- [ ] Public surface didn't grow unless it had to.
- [ ] SwiftLint and the formatter pass.
- [ ] It builds and the tests pass for every platform the app ships on.
- [ ] Screenshots or a recording for visible changes, including dark mode and large text (not on macOS).

## Write the description

Use the project's pull request template if it has one (in `.github/`, `docs/` or the root). Tick only the boxes you checked, and leave "I've read every line" to the person. No template:

```markdown
## What
One or two sentences on what changes for users or developers.

## Why
The ticket (ABC-123) and the reason, if the ticket doesn't make it obvious.

## How
Key decisions and anything surprising. Where to start reading.

## Proof (observed)
Tests seen failing before and passing after, mutation checks, screenshots, measurements (skill `prove`).

## Not verified
Devices, OS versions and flows you didn't check.

## Screenshots
Before and after, for visible changes.

## Part of
Stage 2 of 4: link to the plan or the previous pull request.
```

Point reviewers at the risky parts. A description that says "start with `CheckoutViewModel.swift`, the rest is wiring" saves them half the review.

## Enforce it

Let a bot hold the line. If the project uses [Danger](https://github.com/danger/swift), Clean Code Playbook Kit's `Dangerfile.swift` warns on pull requests over 500 lines, on missing descriptions, and on Swift changes without test changes.

Background: Clean Code Playbook, tip 29 (https://swiftandmemes.com/clean-code-playbook/).
