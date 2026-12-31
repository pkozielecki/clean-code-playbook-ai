# Changelog

This project follows [Semantic Versioning](https://semver.org). Skills, rules and configs change behaviour for everyone who installs them, so even small wording changes are listed.

## 0.1.0 - Unreleased

First release.

- `AGENTS.md` core rules, with the book's house conventions in one editable section, and `CLAUDE.md` importing it for Claude Code.
- 15 skills: `project-setup` (guided setup), `swift-review` (with 5 review lanes), `review-comments`, `spec-check`, `prove`, `pr-prep`, `test-strategy`, `abstraction-check`, `solid-check`, `module-design`, `legacy-migration`, `observable-migration`, `tech-debt`, `adr` and `rules-audit`.
- Configs: SwiftLint (with `todo_requires_ticket` and `test_double_prefix`), SwiftFormat, Danger, a pull request template and a protocol-size check.
- `project-setup`: scans the project read-only (`scan_project.py`), asks short rounds of questions with proposed answers, writes `AGENTS.md`, rules for risky folders, a feature doc template and adapted configs, then checks the result (`scan_project.py --check`).
- `prove`: evidence-first workflow with a proof contract and `mutation-check.sh`. `AGENTS.md`, `swift-review`, `pr-prep`, `spec-check`, the pull request template and Danger ask for *Proof (observed)* and *Not verified*.
- `install.sh`, which never overwrites existing files.
- Book references: section headings, configs and the sample app name the tip they come from, and `docs/book-map.md` lists all 32.
- `docs/evidence.md`: a small before-and-after on the sample app, with and without the kit, on 2 models, and what it changed in the rules.
- 3 small apps: `SampleApp` and `NotebookApp` with planted problems, and `ReferenceApp`, the same shop by the book, to check that the kit stays quiet about good code.
