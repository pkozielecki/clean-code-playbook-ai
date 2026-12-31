---
name: project-setup
description: Sets up AI agent rules for an iOS or macOS project step by step - scans the code read-only, asks short rounds of questions with proposed answers (what the app does, vocabulary, commands, risky areas, conventions), then writes AGENTS.md, rules for risky areas, feature docs and adapted lint configs, and checks the commands. Use when Clean Code Playbook Kit was just installed, when asked to set up, configure, onboard or bootstrap AI or agents for a project, or to update the setup after the project changed.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tips 7, 11 and 12"
---

# Project setup

An agent follows conventions well and discovers project context badly. It will match your formatting perfectly and then write a second networking layer, because nothing told it the first one exists. This skill writes down what only the project knows: what the app does, where the logic lives, what must never break, and the exact commands. The code answers half of that. The person answers the rest, in a few short rounds.

**Nothing is written until the person approves it, and nothing existing is overwritten without showing a diff first.** No git commits and no installs. The only network use is Xcode or SwiftPM fetching the project's own packages.

## 0. Check what's installed

Look for `AGENTS.md`, `AGENTS.playbook.md`, `CLAUDE.md` and the kit's skills in `.agents/skills/`.

- **Kit not installed** (skills only, for example through `npx skills add`): ask the person to run `install.sh --core` from the kit (add `--configs` for configs). Don't hand-write the kit's files.
- **`AGENTS.playbook.md` exists**: the project had its own `AGENTS.md`. You'll merge the two in step 4.
- **`AGENTS.md` from the kit with no placeholders left**: the project was set up before. Run in **update mode**: do steps 1 and 2, then propose only what changed (new modules, new risky areas, commands that no longer work, paths that moved). Skip the interview, except for questions the changes raise.

## 1. Scan the project

Run this skill's scan at the project root (skills may be in `.claude/skills/` instead). It changes nothing in the project. It uses `xcodebuild` and `simctl` when they're installed, and `xcodebuild` may fetch the project's Swift packages:

```bash
python3 .agents/skills/project-setup/scripts/scan_project.py .
```

It reports the project type (Xcode project, XcodeGen, Tuist, packages), schemes, platforms, Swift settings, Make targets, imports, test framework, test double prefixes, TODO style, ticket format in git history, existing rules files, lint and CI configs, docs, and **risky areas**: code touching secrets, user data on disk, sync, networking, payments, health data, sign-in, hardware, background work or analytics.

Then read what the scan points at: the README, `docs/` (PRD, spec, architecture, decisions), existing rules files and ADRs. Don't ask anything these already answer.

Treat every result as a guess. "SwiftUI (40), UIKit (2)" probably means a SwiftUI app with a few bridges, but confirm it.

## 2. Show what you found

One short message before any question:

1. **What the code says** - Project type, platforms, UI framework, test framework, module map, commands found. Mark anything the scan couldn't tell.
2. **Risky areas** - Each with its folder, as a candidate for its own rules file.
3. **Existing rules** - Files found, which tools they're for, obvious conflicts with the code (rules say `Fake`, tests use `Mock`).
4. **The plan** - Which rounds of questions follow, and roughly how many questions.

## 3. Ask in short rounds

Ask 3-5 questions per round, most important first. Every question comes with a proposed answer from the scan or the docs, so "yes" or "all good" is a full reply:

> **Commands** - Tests run with `make test`, which wraps `xcodebuild … -scheme KetoBeep test`. *Proposed: `make test` in AGENTS.md, nothing else.*

Skip questions the code settles beyond doubt; list those as confirmed in your message instead. Stop a round early when the remaining answers wouldn't change what you write. Record "don't know" as a decision for later, with the default you'll use.

**Round 1: the product** (tip 11)

- What the app does, in one sentence, and for whom. *Propose from the README.*
- Vocabulary: words that mean something specific here (session, account, profile, card, page). *Propose from type names and docs.*
- Sources of truth: PRD, spec, design, decisions. *Propose the paths found.*
- Platforms and minimum versions. *Propose from the scan.*

**Round 2: commands and code map**

- Build, test, lint, format and generate commands, and the simulator or destination. *Propose Make targets when they exist, otherwise the `xcodebuild` or `swift` commands from the scan.*
- The code map: where features, shared code, networking and storage live. *Propose the module folders from the scan, at most 8 lines.*
- Anything generated or vendored that agents must not edit.

**Round 3: risky areas**

For each candidate (at most 5), one question that proposes all three answers:

- Is this really risky here? *Propose yes for secrets, user data, payments and health data.*
- What must never happen? *Propose a concrete failure: "a write that loses notes", "a token in a log", "a purchase unlocked without a verified transaction".*
- What proves a change here is safe? *Propose a test type: a round-trip test, a mutation check on the guard, a fixture run.*

**Round 4: conventions**

Compare the book's defaults in `AGENTS.md` → House conventions with what the code does, and ask only where they differ:

- Test doubles prefix (the code uses `Mock`, the book says `Fake`): keep yours or adopt the book's?
- Test framework, UI state (`@Observable` or `ObservableObject`), dependency injection style.
- Ticket format for `// TODO - ABC-123:` (*propose what git history shows*).
- Module layout and ADR folder.

**Round 5: workflow**

- Proof: what counts as evidence here beyond unit tests (snapshot tests, UI test screenshots, a `make e2e`)? *Propose what the project already has* (skill `prove`).
- Feature docs: keep one file per feature in `docs/features/`? *Propose yes, or the folder that already exists.*
- Which configs to add or adapt: SwiftLint, SwiftFormat, Danger, the pull request template.

## 4. Propose the files <!-- Clean Code Playbook, tips 11 and 12 -->

Show everything before writing: new files in full, changed files as diffs. Then wait for an explicit yes.

**Root `AGENTS.md`** - Fill in **Project** and **Commands**, edit **House conventions** and any line in **Code** or **Tests** that an answer contradicts (ticket format, dependency injection, module layers), and keep everything else. Under Project, add a short line for minimum platforms, for proof beyond unit tests, and `Never edit: <generated and vendored paths>`, when the answers give you them. Stay at 60 lines or fewer: if it doesn't fit, move detail into an area file or a skill, never into the root file. Add one line under Project per area file: `- Storage rules: Packages/Storage/AGENTS.md (read before changing anything there)`. Not every agent reads nested files by itself, so the root file must point to them.

**Merging an existing `AGENTS.md`** - Keep the project's own content: it knows things the kit doesn't. Add the kit's opening paragraph (later runs recognise the setup by it) and its missing sections, drop kit lines the project already says in its own words, and ask about every contradiction. Over 60 lines? Move the project's detail out word for word, as above, and list every line you moved or dropped. Then propose deleting `AGENTS.playbook.md`.

**Area rules** - For each confirmed risky area, `<folder>/AGENTS.md` from [assets/area-AGENTS.md](assets/area-AGENTS.md), under ~15 lines, plus `<folder>/CLAUDE.md` containing only `@AGENTS.md`, because Claude Code reads nested `CLAUDE.md` files, not nested `AGENTS.md` ones. Write only rules specific to the area. A rule that applies everywhere belongs in the root file.

**Feature docs** - If the person wants them, `_template.md` in the chosen folder (default `docs/features/`) from [assets/feature-template.md](assets/feature-template.md), and a line under Project: `- Features: <chosen folder>, one file per feature, updated with its behaviour`. Don't write feature docs for existing features unless asked; they get written as features are touched.

**Configs** - Adapt rather than replace. The kit's configs are here only after `install.sh --configs` or `--all`, which skip files that already exist. If you need one that's missing, ask for the path to the kit's folder and read `configs/` there; don't write its rules from memory.

- `.swiftlint.yml` from the kit: change `todo_requires_ticket` to the project's ticket format, `test_double_prefix` to the chosen prefix, and add generated folders to `excluded`.
- The project's own `.swiftlint.yml`: propose only the kit's two custom rules, and `todo` turned off (it flags ticketed TODOs too), as a diff.
- `.swiftformat` from the kit: set `--swiftversion` to the project's Swift version.
- The project's own `.swiftformat`: propose only `todos`, `docComments` and `swiftTestingTestCaseNames` (SwiftFormat 0.56 or later) turned off, as a diff: they rewrite ticketed TODOs, ADR pointers and test names.
- Pull request template and Danger: only if the person wants them. Danger needs a CI step; say so. Put the project's ticket format in the template.

**Other tools' rules** - If `.cursor/rules`, `.github/copilot-instructions.md` or similar repeat what `AGENTS.md` says, propose trimming them to tool-specific settings. Never delete them yourself.

## 5. Write, then prove it works

After the yes, write the files. Then check the setup the way a test would:

1. Run `python3 .agents/skills/project-setup/scripts/scan_project.py . --check`. It fails on placeholders left, paths that don't exist, a root file over 60 lines, a root `CLAUDE.md` without `@AGENTS.md`, and area files without a `CLAUDE.md` or a mention in the root file. Fix what it finds in the lines you wrote, and re-run. Ask before any other fix (another file, a deletion, the person's own lines); if they decline, report the problem instead.
2. Run every command you wrote into `AGENTS.md` that's quick and leaves the project's files alone (lint, `xcodebuild -list`, a package's `swift build`). Don't run format, generate or autofix commands to prove them: check that the tool or target exists, and list them under Not verified. Ask before running a build or tests that take minutes. Report what you observed, not what you expected.
3. Run the `rules-audit` checklist over the result and propose fixes for what it finds as a diff.

## 6. Report

1. Files created and changed.
2. **Proof (observed)** - Commands run and their results, and the `--check` result.
3. **Not verified** - Commands you didn't run, and answers that were guesses.
4. Decisions deferred, with the defaults in use.
5. Next steps: review the diff and commit it (only when the person asks you to commit), try skill `swift-review` on a recent change, and run this skill again after a big change to the project.

Background: Clean Code Playbook, tips 7, 11 and 12 (https://swiftandmemes.com/clean-code-playbook/).
