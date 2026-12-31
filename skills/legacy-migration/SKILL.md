---
name: legacy-migration
description: Plans the gradual migration of a legacy Swift or Objective-C codebase to clean, modular code without a rewrite - clean Common modules, a move-on-touch rule for every pull request, and knowing what not to convert. Use when modernising legacy code, planning a migration away from an old architecture or reactive framework, or when someone proposes a rewrite.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tips 13 and 27"
---

# Legacy migration

Rewrites fail because the old app keeps changing while the new one catches up, and because the old code holds years of bug fixes nobody remembers. Migrate in place, one touched file at a time, while still shipping features.

## If someone proposes a rewrite <!-- Clean Code Playbook, tip 27 -->

Ask, before anything else:

- Which business problem does the rewrite solve that a migration can't?
- Who maintains the old app, and ships its features, until the new one catches up?
- Which behaviours of the old app are undocumented, and how will the new one reproduce them?

If the answers are vague, propose the migration below. A rewrite is reasonable only for a small app, a dead technology (no compiler, no SDK support), or a product that's changing so much the old behaviour no longer matters.

## 1. Create clean landing zones

Add two modules (Swift packages) with strict rules from day one. Together they are the Core layer (skill `module-design`); if the project already has modules that do these jobs, use those.

- **Common** - Domain models, protocols, utilities. No UIKit, no legacy dependencies, no reactive framework the team is leaving.
- **CommonUI** - Design system components and modern views. Depends only on Common.

New shared code goes there. A new feature or service gets its own module on top of them. Legacy code may import them; they never import legacy code. One exception to the rules above: a piece moved unchanged may keep using the reactive framework the team is leaving until it's converted. New code may not. SwiftLint, tests and the project's rules apply in full inside these modules from the first commit, even if the legacy target is exempt.

## 2. The move-on-touch rule <!-- Clean Code Playbook, tip 27 -->

One rule, applied in every pull request: whenever someone touches a utility, an extension or a reusable view anywhere in the app, it moves to Common or CommonUI, unless section 3 says to leave it. With tests. If it uses the framework the team is leaving, move it unchanged and convert it later, in its own pull request.

In practice:

1. If the piece has no tests, pin what it does now with characterisation tests, where it is (skill `test-strategy`).
2. Move it, with its tests. Make what callers use `public`, including an explicit initialiser, and add `import Common` where it's used. The diff can be wide: check its size first. Behaviour doesn't change, except for a class looked up by name, which the compiler won't catch: update its module in xibs, storyboards and Core Data models, load its own nib from `Bundle.module`, and if it was ever archived, map the old name with `NSKeyedUnarchiver.setClass(_:forClassName:)`.
3. Keep the move and the feature change in separate commits. If the move is more than a file or two, open it as its own pull request first.

Add the checklist to the pull request template so reviewers check it:

```markdown
## Touched a utility, extension or reusable view?
- [ ] Moved it to `Common` or `CommonUI`
- [ ] Added tests
- [ ] Left any framework conversion for its own pull request
```

The first moves will be small: a URL builder, spacing constants, a formatter. That's fine. Files nobody touches stay where they are: they're stable. Migration effort follows the work the team does anyway, so the code that changes most gets clean first.

## 3. Know when not to convert <!-- Clean Code Playbook, tips 13 and 27 -->

Leave a piece alone when:

- It's stable, untested and not on the roadmap. Moving it adds risk with no benefit.
- Its behaviour isn't understood. Pin it with characterisation tests before moving, or leave it.
- It extends or depends on legacy types or singletons. Pass in plain values first, in its own commit, then move it. If that means rewriting its callers, leave it for now.
- It wraps a dependency the team is removing anyway. Replace it with the new thing instead of migrating it.

Converting Objective-C to Swift, or a 40-operator reactive chain to async/await, is a behaviour change waiting to happen. It's fine to move a reactive component into the new module unchanged, covered by tests, and convert it later. For the most complex, stateful core, it's fine to leave it in the app behind a small, tested API. Imperfect, but contained.

When you do convert, do it in its own pull request, behind tests, never mixed with a move.

## 4. Track progress

Measure what's left, not what's done: lines or files still in the legacy target, imports of the old framework, files without tests. A number that goes down every sprint keeps the migration funded.

```bash
grep -rl "import RxSwift" --include="*.swift" \
    --exclude-dir=.build --exclude-dir=Pods --exclude-dir=Carthage --exclude-dir=DerivedData --exclude-dir=SourcePackages . | wc -l
```

## Output

Produce a migration plan:

1. Landing modules to create, with their allowed dependencies.
2. The pull request checklist line.
3. The first five candidates to move, ranked by churn and risk (skill `test-strategy`), with what to move from each.
4. What to leave alone, and why.
5. The metric to track.

Background: Clean Code Playbook, tips 13 and 27 (https://swiftandmemes.com/clean-code-playbook/).
