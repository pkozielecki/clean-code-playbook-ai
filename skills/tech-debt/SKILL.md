---
name: tech-debt
description: Decides when a shortcut is acceptable, records it so it can't be forgotten (a ticket plus a TODO that names it), and audits a Swift codebase for untracked debt. Use when taking a shortcut under deadline pressure, adding a TODO or FIXME, planning a debt cleanup, or when asked to find or audit technical debt.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tips 1-3"
---

# Tech debt

Shortcuts aren't the problem. Shortcuts nobody can find again are. Debt with a ticket is a decision; debt without one is a surprise for whoever comes next.

## Is this shortcut acceptable? <!-- Clean Code Playbook, tips 1 and 2 -->

Don't ask what doing it properly costs. Ask **who pays, and when, if we don't**.

1. **Will anyone other than the author ever run this code again?** If the honest answer is no (a proof of concept nobody intends to ship, a throwaway R&D project), corners can be cut. Write down that they were, and tell the stakeholders it's an experiment: they can't advertise it, sell it or make promises based on it. Otherwise it becomes production code.
2. **If it ships**, quality is part of the definition of done. "The client is in a hurry" and "it's just an MVP" don't change that. A shortcut is still acceptable when all of these hold:
   - It's contained: one file or one module, behind a protocol or a flag, not spread across callers.
   - It doesn't touch money, authentication, user data or anything legal.
   - Someone has agreed to it: the reviewer, the tech lead or the product owner.
   - It's recorded (below).

If it fails any of these, it isn't a shortcut, it's a defect. Do it properly or cut scope instead.

## Record it <!-- Clean Code Playbook, tip 3 -->

Every shortcut gets both:

1. **A ticket** in the team's tracker: what was skipped, why, the risk, and what "done properly" means.
2. **A TODO that names the ticket**, at the exact spot:

```swift
// TODO - ABC-123: Retry with backoff. Shipped without it for the Black Friday release.
```

Not this:

```swift
// TODO: handle offline mode
```

That second one has no owner, no reason and no way to be found from the tracker. It will outlive everyone who remembers why it's there.

Can't create the ticket yourself? Draft its text, ask the human to file it, and use the ID they give you. Never invent an ID or leave `ABC-123` in the code: the linter accepts it, and the debt is lost.

For debt that spans many files (a deprecated SDK still in use, a module that breaks the layer rules), add a "Known debt" section to the module's README, with the tickets.

## Enforce it

Clean Code Playbook Kit's `.swiftlint.yml` includes a custom rule, `todo_requires_ticket`, that flags any `TODO` or `FIXME` comment without the `TODO - ABC-123:` format. If the project uses a different ticket format, adjust the rule's regex rather than dropping it.

## Audit existing debt

1. Find untracked TODOs:

```bash
grep -rnE "//[[:space:]]*(TODO|FIXME)" --include="*.swift" \
    --exclude-dir=.build --exclude-dir=Pods --exclude-dir=Carthage --exclude-dir=DerivedData --exclude-dir=SourcePackages . \
    | grep -vE "(TODO|FIXME)[[:space:]]*-[[:space:]]*[A-Z][A-Z0-9]+-[0-9]+:"
```

2. For each one, propose a ticket plus an updated comment, a quick fix, or deleting it because it no longer applies (say how you know). The audit changes nothing: act only on what the human picks.
3. Find tracked TODOs whose tickets are closed: list the ticket IDs and check them in the tracker. A closed ticket with a live TODO means either the work wasn't done or the comment wasn't removed.
4. Look for debt that never got a comment: force unwraps in production code, `@unchecked Sendable`, `// swiftlint:disable` without a reason, deprecated API warnings, empty `catch` blocks.

## Report

Group findings by risk, not by file: anything touching money, authentication, user data or crashes first. For each item: location, what's wrong, suggested ticket title, and whether it's a quick fix. End with totals: tracked, untracked, stale.

Background: Clean Code Playbook, tips 1-3 (https://swiftandmemes.com/clean-code-playbook/).
