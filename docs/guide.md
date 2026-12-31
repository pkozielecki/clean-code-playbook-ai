# Guide

The details behind the [README](../README.md): installing, what the setup writes, agent support, customising and contributing.

## Install options

Clone the kit next to your project, not inside it. `install.sh` never overwrites or changes an existing file. If your project already has an `AGENTS.md`, the kit's version goes to `AGENTS.playbook.md` for you to merge. Run with `--dry-run` first to see what it would do.

| Option | Installs |
| --- | --- |
| *(none)* | `AGENTS.md`, `CLAUDE.md` and the skills |
| `--core` | `AGENTS.md` and `CLAUDE.md` only |
| `--skills` | The skills only, into `.agents/skills/`, linked from `.claude/skills/` |
| `--configs` | `.swiftlint.yml`, `.swiftformat`, `Dangerfile.swift`, `.github/PULL_REQUEST_TEMPLATE.md`, `scripts/check_protocol_size.py`, `docs/adr/000-template.md` |
| `--all` | All of the above |

**Skills only**, with the [skills CLI](https://github.com/vercel-labs/skills): `npx skills add pkozielecki/clean-code-playbook-ai`. It doesn't install `AGENTS.md`: add that with `install.sh --core`.

## What the setup writes

`project-setup` shows every file before writing it, runs the quick, read-only commands it wrote, and lists the ones it didn't run.

- `AGENTS.md` with the **Project** and **Commands** sections filled in, and **House conventions** matched to what your team does. Still under 60 lines.
- A short `AGENTS.md` (plus a one-line `CLAUDE.md`) in each risky folder: storage, secrets, payments, sync. Only the rules that folder needs.
- A feature doc template, if you want one file per feature.
- Lint configs adapted to your ticket format, test double prefix and Swift version.

Commit the result, so every person and every agent gets the same rules. Run it again after a big change to the project: it then proposes only what changed. Prefer doing it by hand? Fill in **Project** and **Commands** yourself and edit **House conventions**.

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

Rules for a risky folder live in `<folder>/AGENTS.md`, with a `CLAUDE.md` next to it for Claude Code. The root `AGENTS.md` points to each one, so every agent finds them. Agents that support neither still benefit from `configs/`: SwiftLint and Danger don't care who wrote the code.

## How a review works

![Your change goes to 5 lanes. Every finding is verified, then reported as P1, P2 or P3, with what wasn't verified.](images/review-lanes.svg)

## Make it yours

- **House conventions** in `AGENTS.md` are the book's defaults: `Fake` prefix for test doubles, `@Observable` for UI state, feature modules exposing a factory, configuration and callback, ADRs in `docs/adr/`. Change them freely: the skills follow whatever `AGENTS.md` says.
- **Skills you don't need** can be deleted. Nothing depends on all 15 being present.
- **Ticket format**: if your IDs don't look like `ABC-123`, change the `TODO` line in `AGENTS.md` and the regex in `todo_requires_ticket` instead of dropping the rule.
- **Book references**, like `<!-- Clean Code Playbook, tip 17 -->`, are for people. Delete them if they bother you.

Run `rules-audit` every few months. Rules files go stale quietly, and agents obey stale rules to the letter.

The kit covers engineering judgement, not API details. Pair it with skills that teach modern Swift and SwiftUI APIs, such as the ones in Paul Hudson's Swift agent skills directory, or Antoine van der Lee's and Thomas Ricouard's skills.

## Contributing

- Keep `AGENTS.md` at 60 lines or fewer. A new rule usually belongs in a skill or a lint rule instead.
- Skills follow the [Agent Skills specification](https://agentskills.io/specification). Keep each `SKILL.md` under 500 lines.
- A rule that comes from the book names its tip, and appears in the [book map](book-map.md).
- Run `python3 scripts/validate.py` and `python3 scripts/test_scripts.py`. CI also validates every skill with `agentskills validate`, lints the scripts with ShellCheck, tests the installer, and checks the configs against [`fixtures/`](../fixtures/EXPECTED.md) on macOS.
- If a change affects what an agent does, add it to [`CHANGELOG.md`](../CHANGELOG.md).
