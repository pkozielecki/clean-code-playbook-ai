---
name: spec-check
description: Turns a ticket, design or feature request into confirmed acceptance criteria before any code is written - lists assumptions, asks grouped open questions with proposed defaults, and writes the criteria as test names. Use when starting a feature, when requirements are vague or missing, or when asked to clarify, refine or check a spec.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tips 2, 4 and 30"
---

# Spec check

An agent that fills gaps in a spec with plausible guesses produces plausible, wrong code. The cheapest bug is the one caught in a question before anyone writes a line.

**Don't write production code until the human confirms the criteria.**

## 1. Gather the real sources

Read everything that exists before asking anything:

- The ticket, its comments and linked tickets.
- Designs, through an MCP server (Figma or similar) if one is connected; otherwise ask for screenshots or a link.
- PRDs, ADRs in `docs/adr/`, and the existing code the feature touches.
- Analytics or tracking requirements, if the team has them.

Don't ask a question the sources already answer.

## 2. List assumptions and open questions <!-- Clean Code Playbook, tip 30 -->

Write two lists:

- **Assumptions** - Things you'll take as true unless told otherwise. Each one short and checkable: "Filters apply to the current account only."
- **Open questions** - Things you can't decide. Group them: behaviour, edge cases, errors and offline, empty states, permissions, analytics, accessibility, platforms. Give each a proposed default so the human can answer "yes" instead of writing an essay:

> **Errors** - What happens when the filter request fails? *Proposed: keep the previous results, show an inline retry banner.*

Edge cases worth checking every time: empty, one item, very many items, very long text, no network, slow network, expired session, first launch, a user without permission, iPad and other platforms the app ships on.

## 3. Ask in rounds

Ask 5-8 questions per round, never more, most important first. Keep the rest for the next round and say how many are waiting. After each round, update the lists and ask only what's still open. Stop when the remaining questions wouldn't change the code.

If the human doesn't know an answer, record it as a decision to make later, with the default you'll use meanwhile.

## 4. Write the acceptance criteria as test names

Each criterion becomes a test name the team can read as a sentence:

```text
filters_whenUserLeavesScreen_areReset
filters_whenRequestFails_keepPreviousResults
filterList_withNoMatches_showsEmptyState
filterButton_withActiveFilters_exposesCountAsAccessibilityValue
```

These become the first tests written (skill `test-strategy`), and the reviewer's checklist. When a test can't show a criterion (a layout, a performance budget), name the evidence that will: that's the start of the proof contract (skill `prove`).

## 5. Hand over

Summarise in one message:

1. What will be built, in two or three sentences.
2. Confirmed assumptions.
3. Acceptance criteria (the test names).
4. Decisions deferred, with the defaults in use.
5. Out of scope.

Ask for an explicit confirmation. If the project keeps feature docs (`docs/features/`, or the folder `AGENTS.md` names), write the confirmed result there from its `_template.md`, or in the shape of the existing files. Then plan the pull requests (skill `pr-prep`).

## When the spec itself is uncertain <!-- Clean Code Playbook, tip 4 -->

If the open questions are about whether users want the feature at all, not how it behaves, say so. Suggest validating with a prototype, a feature flag or a TestFlight build before building it properly.

Background: Clean Code Playbook, tips 2, 4 and 30 (https://swiftandmemes.com/clean-code-playbook/).
