# Clean Code Playbook Kit

Rules, skills and configs that teach any coding agent how to write Swift the way a senior iOS team would. For iOS, iPadOS, macOS, watchOS, tvOS and visionOS. Works with SwiftUI, UIKit and AppKit.

There are already good skills that teach agents Swift APIs: which modifier to use, how `async let` works. This kit is about the other half: engineering judgement. When to add a protocol, where a module boundary goes, what to test first, how big a pull request should be, and when *not* to refactor.

Install it, run one guided command, and it sets up your project's agent rules from your code and a few short rounds of questions.

It's built on [Clean Code Playbook: Field-tested rules for iOS developers](https://swiftandmemes.com/clean-code-playbook/), and every skill names the tips it comes from. You don't need the book to use the kit. The book explains the *why*; the kit makes your agent follow it.

## What's inside

| Part | What it does |
| --- | --- |
| [`AGENTS.md`](AGENTS.md) | Core rules every agent reads on every task. Under 60 lines, with the book's house conventions in one section you can edit. |
| [`CLAUDE.md`](CLAUDE.md) | One line that points Claude Code at `AGENTS.md`. |
| [`skills/`](skills) | 15 skills agents load only when a task needs them, including a guided setup. |
| [`configs/`](configs) | SwiftLint, SwiftFormat and Danger configs, a pull request template and a protocol-size check: the rules a machine should enforce instead of an agent. |
| [`fixtures/`](fixtures) | A small package with planted problems, used to test the configs and skills. |

### Skills

| Skill | Use it to |
| --- | --- |
| `project-setup` | Set up the agent rules for your project step by step: scans the code, asks what only you know, writes `AGENTS.md` and rules for risky areas, and checks the commands. |
| `swift-review` | Review a change in focused lanes (architecture, correctness, testability, UI conventions, accessibility), then verify every finding before a human reads it. |
| `review-comments` | Write review comments people act on, and turn AI findings into comments a human would send. |
| `spec-check` | Turn a vague ticket into confirmed acceptance criteria, written as test names, before any code. |
| `prove` | Decide what proves a change works before writing it, see the test fail first, break the code on purpose to check the tests catch it, and report what was and wasn't verified. |
| `pr-prep` | Plan work as pull requests of at most ~500 lines, self-review, and write the description. |
| `test-strategy` | Find what to test first, pin legacy behaviour before refactoring, and name tests as specifications. |
| `abstraction-check` | Decide whether a protocol should exist, and catch implementation details leaking through it. |
| `solid-check` | Apply SOLID as four practical questions about change. |
| `module-design` | Keep module dependencies pointing down and public surfaces small. |
| `legacy-migration` | Migrate a legacy codebase gradually, one touched file at a time, instead of rewriting it. |
| `observable-migration` | Move to `@Observable` without the view-model ownership bugs. |
| `tech-debt` | Decide when a shortcut is fine, and make sure every one has a ticket. |
| `adr` | Record decisions, and check for a recorded reason before deleting strange-looking code. |
| `rules-audit` | Keep your agent rules files short, current and free of contradictions. |

In agents that support it, a skill also works as a command: `/swift-review` in Claude Code, `$swift-review` in Codex.

## Install

### Quick start

1. Clone the kit next to your project, not inside it, and install everything:

   ```bash
   git clone https://github.com/pkozielecki/clean-code-playbook-ai.git
   ./clean-code-playbook-ai/install.sh --all path/to/your/project
   ```

2. Open your agent in the project and run the guided setup: `/project-setup` in Claude Code, `$project-setup` in Codex, or ask any agent to "set up the agent rules for this project with the project-setup skill". It scans the code, shows what it found, and asks a few short rounds of questions, each with a proposed answer.
3. Review what it proposes. It writes nothing without your approval, runs the quick, read-only commands it wrote, and lists the ones it didn't run.
4. Commit the result, so every person and every agent on the team gets the same rules.

### Options

`install.sh` never overwrites or changes an existing file. If your project already has an `AGENTS.md`, the kit's version goes to `AGENTS.playbook.md` for you to merge. Run with `--dry-run` first to see what it would do.

| Option | Installs |
| --- | --- |
| *(none)* | `AGENTS.md`, `CLAUDE.md` and the skills |
| `--core` | `AGENTS.md` and `CLAUDE.md` only |
| `--skills` | The skills only, into `.agents/skills/`, linked from `.claude/skills/` |
| `--configs` | `.swiftlint.yml`, `.swiftformat`, `Dangerfile.swift`, `.github/PULL_REQUEST_TEMPLATE.md`, `scripts/check_protocol_size.py`, `docs/adr/000-template.md` |
| `--all` | All of the above |

### Skills only

With the [skills CLI](https://github.com/vercel-labs/skills):

```bash
npx skills add pkozielecki/clean-code-playbook-ai
```

It asks which agents and skills to install. This installs skills only: copy `AGENTS.md` yourself, or use `install.sh --core`.

### What the setup writes

- `AGENTS.md` with the **Project** and **Commands** sections filled in, and **House conventions** matched to what your team does. Still under 60 lines.
- A short `AGENTS.md` (plus a one-line `CLAUDE.md`) in each risky folder: storage, secrets, payments, sync. Only the rules that folder needs.
- `docs/features/_template.md`, if you want one file per feature.
- Lint configs adapted to your ticket format, test double prefix and Swift version.

Prefer doing it by hand? Fill in **Project** and **Commands** yourself and edit **House conventions**. Run `project-setup` again after a big change to the project: it then proposes only what changed.

## Agent support

As of December 2026:

| Agent | Reads `AGENTS.md` | Reads skills from |
| --- | --- | --- |
| Claude Code | Through `CLAUDE.md` (`@AGENTS.md`) | `.claude/skills/` |
| Codex | Yes | `.agents/skills/` |
| Cursor | Yes | `.agents/skills/` |
| GitHub Copilot | Yes | `.agents/skills/` |
| Gemini CLI | After adding `"context": { "fileName": ["AGENTS.md", "GEMINI.md"] }` to `.gemini/settings.json` | `.agents/skills/` |
| Windsurf | Yes | `.agents/skills/` |
| Xcode 26.3+ | Uses its built-in Claude Agent or Codex | Not verified yet |

Rules for a risky folder live in `<folder>/AGENTS.md`, with a `CLAUDE.md` next to it for Claude Code, and the root `AGENTS.md` points to each one, so every agent finds them.

Agents that support neither still benefit from `configs/`: SwiftLint and Danger don't care who wrote the code.

## Make it yours

The kit is meant to be edited after you install it:

- **House conventions** in `AGENTS.md` are the book's defaults: `Fake` prefix for test doubles, `@Observable` for UI state, feature modules exposing a factory, configuration and callback, ADRs in `docs/adr/`. Change them freely; the skills follow whatever `AGENTS.md` says.
- **Skills you don't need** can be deleted. Nothing depends on all 15 being present.
- **Lint rules**: if your ticket IDs don't look like `ABC-123`, change the `TODO` line in `AGENTS.md` and the regex in `todo_requires_ticket` instead of dropping the rule.

Run the `rules-audit` skill every few months. Rules files go stale quietly, and agents obey stale rules to the letter.

## Works well with

This kit covers engineering judgement, not API details. For those, pair it with skills that teach modern Swift and SwiftUI APIs, such as the ones collected in Paul Hudson's Swift agent skills directory, or Antoine van der Lee's and Thomas Ricouard's skills. They don't overlap.

## Contributing

Issues and pull requests are welcome. Before opening one:

- Keep `AGENTS.md` under 60 lines. A new rule usually belongs in a skill or a lint rule instead.
- Skills follow the [Agent Skills specification](https://agentskills.io/specification). Keep each `SKILL.md` under 500 lines.
- Run `python3 scripts/validate.py`. CI also validates every skill with `agentskills validate`, lints the scripts with ShellCheck, tests the installer, and checks the configs against the fixture on macOS.
- If a change affects what an agent does, add it to `CHANGELOG.md`.

## License

[MIT](LICENSE). Use it, change it, ship it.
