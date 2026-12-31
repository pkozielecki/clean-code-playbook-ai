---
name: rules-audit
description: Audits a project's AI agent rules files (AGENTS.md, CLAUDE.md, Cursor rules, Copilot instructions and skills) for stale paths and commands, contradictions, duplication, rules a linter should enforce instead, excessive length and missing boundaries, then proposes a fix as a diff. Use when asked to review, clean up, shorten or check agent rules or instructions, or when agents keep ignoring a rule.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tips 9, 11 and 12"
---

# Rules audit

Agents read every line of a rules file on every task. Stale, contradictory or redundant lines cost tokens and get worse results than no line at all. A short file written by people who know the project beats a long generated one.

## 1. Find every rules file

Look for:

- `AGENTS.md` at the root and in subfolders.
- `CLAUDE.md`, `.claude/rules/`, `.cursor/rules/`, `.cursorrules`, `.github/copilot-instructions.md`, `.github/instructions/`, `GEMINI.md`, `.windsurfrules`.
- Skills: `.agents/skills/`, `.claude/skills/`.

Note which tools each file is for, and whether one imports another (`@AGENTS.md`).

## 2. Check each file <!-- Clean Code Playbook, tips 9 and 11 -->

Work through these checks and note every finding with file and line:

1. **Paths exist** - Every file, folder and module mentioned is still there.
2. **Commands work** - Every build, test and lint command matches the project: the scheme names, destinations and scripts exist. Run them if it's safe and quick.
3. **Contradictions** - Two rules that can't both be followed, within a file or across files. Also rules that contradict the actual code everywhere (a rule says `Fake` prefix, the tests all use `Mock`): either the rule or the code is wrong, ask which.
4. **Tool-enforceable rules** - Formatting, import order, naming patterns, forbidden APIs. Move them to SwiftLint, SwiftFormat or the compiler, and delete them from the rules file. A linter never forgets; an agent sometimes does. Keep the boundaries from check 9 and the few one-line conventions an agent needs while writing (test double prefix, TODO format), even if a linter checks them too.
5. **Duplication** - The same rule in several files, or the same rule restated in other words. Keep one, in the file every tool reads (`AGENTS.md`), and import it elsewhere.
6. **Vague rules** - "Write clean code", "follow best practices", "be careful with concurrency". Replace with a concrete rule or delete.
7. **Length** - Root `AGENTS.md` over ~60 lines: move workflows into skills, keep only rules that apply to every task.
8. **Missing project context** - Conventions are the easy part; agents need the project explained. Check the root file covers: domain vocabulary (what *session*, *account* or *profile* mean here), where the logic lives (real paths, not "we have a networking layer"), the non-obvious decisions (linked ADRs, not restated ones).
9. **Missing boundaries** - Nothing about what the agent must never do: force unwraps, behaviour-changing fixes without asking, deleting unexplained code, editing generated files, touching secrets. A file that lists only what's allowed stops helping the moment something isn't covered.
10. **Consistency** - Tool-specific files that drifted from `AGENTS.md`. Ideally they contain only an import and truly tool-specific settings.
11. **Skills** - Each skill's `name` matches its folder, its `description` says what it does and when to use it, and the body stays under 500 lines.

If the human can share recent review comments, look for repetitions too: the same comment left three times in a month points at a gap in the linter or the rules file, not at the authors.

## 3. Report

Group findings by impact:

1. **Wrong** - Broken paths, broken commands, contradictions. Agents following these produce errors.
2. **Wasteful** - Duplication, vague rules, rules a tool should enforce, excessive length.
3. **Missing** - Project context, boundaries, and conventions the code follows but no rule states.

For each finding: file and line, the problem, and the fix.

## 4. Propose the fix <!-- Clean Code Playbook, tip 12 -->

Produce the change as a diff, ready for a pull request. Never edit rules files directly without the human's approval: rules files change how every future task behaves.

If the fix moves a rule to SwiftLint, include the `.swiftlint.yml` change in the same diff.

Background: Clean Code Playbook, tips 9, 11 and 12 (https://swiftandmemes.com/clean-code-playbook/).
