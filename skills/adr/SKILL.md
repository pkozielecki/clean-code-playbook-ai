---
name: adr
description: Writes, finds and supersedes Architecture Decision Records (ADRs) in docs/adr, links them from the code they explain, and checks for a recorded reason before deleting code that looks pointless. Use when making an architectural or hard-to-reverse decision, when asked why code is the way it is, before removing strange-looking code, or when asked to write or update an ADR.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tip 10"
---

# ADR

Code shows what was decided. It almost never shows why, or what was rejected. An ADR is a one-page answer to "why is it like this?", written while the reasons are still fresh.

## When to write one <!-- Clean Code Playbook, tip 10 -->

Write an ADR when a decision is:

- **Hard to reverse** - A navigation approach, a persistence framework, a module structure, a minimum OS version.
- **Surprising** - Code a reasonable newcomer would "fix": a manual retain, a deliberate delay, a workaround for an OS bug.
- **Contested** - The team argued about it. Record the outcome so the argument isn't repeated every six months.

Don't write one for choices the linter or the language already settles.

## Writing it

1. Find the next number: list `docs/adr/` (or the ADR folder `AGENTS.md` names; use it for every `docs/adr/` below) and take the highest `NNN` plus one. Create the folder if it doesn't exist.
2. Create `docs/adr/NNN-short-title.md` from [the template](assets/adr-template.md).
3. Fill in, briefly:
   - **Context** - The problem and the forces at play, as they were at the time.
   - **Decision** - What was decided, in one or two sentences, active voice.
   - **Alternatives** - What else was considered, and why each lost.
   - **Consequences** - What gets easier, what gets harder, what to watch.

   Write only reasons the human, the commits or the tickets give you, and ask for the rest. If nobody remembers, write "Not recorded": people will obey an invented reason.
4. Status starts as `Proposed`. When the team agrees, change it to `Accepted` before merging. A merged ADR still marked `Proposed` counts as accepted.

One page. If it needs more, the decision is probably several decisions.

## Linking from code

Put a one-line pointer where someone would otherwise "fix" the decision:

```swift
// Navigation rationale: docs/adr/007-navigation.md
```

```swift
// Deliberate 300 ms delay - see docs/adr/012-keyboard-dismissal-workaround.md
```

## Before deleting code that looks pointless

Code that looks pointless was usually added for a reason that isn't visible from where you stand. Before removing it:

1. Search `docs/adr/` for the type, file or behaviour.
2. Read the comments around it.
3. Run `git log -L <start>,<end>:<file>` or `git blame` on the lines, and read the commit messages and linked tickets.
4. If you find the reason and it still applies: keep the code, and add the missing pointer comment.
5. If the reason no longer applies: remove the code, and say why in the commit message.
6. If you find nothing: ask the human before deleting. Don't guess.

## Superseding a decision

Never edit an accepted ADR's decision. Write a new one:

1. Create the new ADR as usual, with `Supersedes: ADR-007` under its status.
2. In the same pull request, change only the status of the old ADR: `Superseded by ADR-015`.
3. Update the pointer comments in the code.

The history of why things changed is as useful as the current decision.

Background: Clean Code Playbook, tip 10 (https://swiftandmemes.com/clean-code-playbook/).
