# Clean Code Playbook Kit

**Your AI agent knows Swift. This kit teaches it judgement.**

Free rules, skills and lint configs that teach any coding agent the calls a senior iOS developer makes: when to add a protocol, where a module boundary goes, what to test first, how big a pull request should be, and when *not* to refactor. For SwiftUI, UIKit and AppKit, on every Apple platform.

It's built on my free book, [Clean Code Playbook: Field-tested rules for iOS developers](https://swiftandmemes.com/clean-code-playbook/). **The book explains the why. The kit makes your agent follow it.**

![The book explains the why. The kit turns it into AGENTS.md, skills and configs. Any coding agent in your project follows the how.](docs/images/how-it-fits.svg)

## Get started

```bash
git clone https://github.com/pkozielecki/clean-code-playbook-ai.git
./clean-code-playbook-ai/install.sh --all path/to/your/project
```

Then open your agent in the project and run `/project-setup` (`$project-setup` in Codex). It scans your code, asks a few short questions with proposed answers, and fills in the rules for *your* app. It writes nothing without your approval, and the installer never overwrites a file.

Works with Claude Code, Codex, Cursor, GitHub Copilot, Gemini CLI and Windsurf. The [guide](docs/guide.md) covers install options, per-agent notes and customising.

## What your agent does differently

![From ticket to merge: spec-check, prove, the design skills, pr-prep, swift-review and review-comments, with 6 more skills available at any time.](docs/images/workflow.svg)

Agents load the right skill when a task needs it. You can also call one yourself: `/swift-review` in Claude Code, `$swift-review` in Codex.

## 15 skills, chapter by chapter

| Book chapter | Skills | What they do |
| --- | --- | --- |
| 1. Quality & Trade-offs | `tech-debt` | Every shortcut gets a reason and a ticket |
| 2. Code Review | `review-comments` | Comments people act on |
| 3. Documentation & Standards | `project-setup`, `rules-audit`, `adr` | Rules that stay true, decisions with a *why* |
| 4. Testing | `test-strategy`, `prove` | Test what matters, prove it works |
| 5. Abstraction | `abstraction-check` | No protocol without a reason |
| 6. SOLID & Separation of Concerns | `solid-check` | SOLID as 4 practical questions |
| 7. Architecture & Modularity | `module-design`, `legacy-migration`, `observable-migration` | Clear boundaries, no big rewrite |
| 8. AI & Modern Workflow | `spec-check`, `pr-prep`, `swift-review` | Clear specs, small PRs, verified findings |

The [book map](docs/book-map.md) shows which rule comes from which tip.

## 2 apps, broken on purpose

Small SwiftUI packages with problems planted in them. They look reasonable, and they shouldn't get past a review.

| App | What it does | What it illustrates |
| --- | --- | --- |
| [`SampleApp`](fixtures/SampleApp) | A shop: basket, loyalty points, token storage | The book's tips, broken: a feature importing a feature, a leaky protocol, a view model nobody owns |
| [`NotebookApp`](fixtures/NotebookApp) | Notes with an editor and sync | Everyday bugs: a crash on an empty list, a save that fails silently, a token in the log |

Use them to see the rules in real code: each problem has a `// Planted` comment. Or delete the comments, run `/swift-review`, and compare the result with the [expected findings](fixtures/EXPECTED.md). They also keep the kit honest: a rule that improves on the first app has to work on the second one too.

## The book

32 tips from real projects, in 8 chapters, beginner to advanced. It's a free EPUB for newsletter subscribers: [get the book](https://swiftandmemes.com/clean-code-playbook/), or read [chapter 2, Code Review](https://swiftandmemes.com/clean-code-playbook/sample/pdf/) first, no email needed.

You don't need it to use the kit. But when your agent refuses to add that protocol, it's nice to know who to blame.

---

Issues and pull requests are welcome: [how to contribute](docs/guide.md#contributing). [MIT licence](LICENSE): use it, change it, ship it.
