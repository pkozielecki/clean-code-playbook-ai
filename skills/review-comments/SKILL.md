---
name: review-comments
description: Writes and rewrites code review comments that get acted on - specific praise, what plus because plus a suggestion, labelled nits, and knowing which battles to fight - including turning AI-generated review findings into comments a human would send. Use when writing, rewording or replying to review comments, when a review discussion is going in circles, or when posting AI review output to a pull request.
license: MIT
metadata:
  author: Paweł Kozielecki
  version: "0.1.0"
  source: "Clean Code Playbook, tips 5-8"
---

# Review comments

A review comment's job is to change the code or the author's mind. Comments without a reason get argued with or silently ignored; comments that sound like orders get defended against.

## Before commenting

Understand what the change is for: read the ticket and the pull request description. A comment that solves a problem the author doesn't have wastes both your time.

## Start with something specific <!-- Clean Code Playbook, tip 5 -->

Name one thing the change does well, specifically: "Extracting `PriceFormatter` makes the checkout tests much shorter." Not "LGTM, nice work". Specific praise shows you read the code, and the rest of the review lands better.

## Every comment: what, because, suggestion <!-- Clean Code Playbook, tip 6 -->

Before:

> cover this logic with tests

After:

> This discount calculation has no tests, **because** the gold-tier and first-order branches compound, and that's exactly the kind of thing a refactor breaks silently. Could you add a case like `total_forGoldTierFirstOrder_compoundsBothDiscounts`?

- **What** - The specific line or behaviour.
- **Because** - The concrete consequence: a crash, a bug, a maintenance cost, a broken rule. If you can't finish the sentence, it's a preference, and you should say so or drop it.
- **Suggestion** - What you'd do instead. A question works when you're not sure: "Would injecting the clock here make this testable?"

## Label the weight

Prefix comments so the author knows what blocks the merge:

- **blocking:** must change before merge.
- **suggestion:** worth doing, author decides.
- **nit:** trivial, ignore freely.
- **question:** you want to understand, not change.

Unlabelled comments read as blocking. Keep nits few; if there are many, they're a linter's job.

## Pick your battles <!-- Clean Code Playbook, tips 7 and 8 -->

- **Blocking** - Correctness, crashes, security, data loss, broken module rules, changed logic with no test, controls or information some users can't reach (VoiceOver, large text, colour alone), contradicting an ADR. If a written team standard covers it, link the standard instead of arguing from taste.
- **Preference** - Naming you'd choose differently, a different but equally valid structure. Say it once, as a suggestion, then let it go.
- **Lint-catchable** - If a bot can tell the author to add a space, a human never should. If you're writing the same style comment for the third time, propose a SwiftLint rule instead of writing it again.
- **More than three replies on one thread** - Stop typing. Call, or write a short proposal or an ADR (skill `adr`). Text threads escalate; conversations resolve.
- **Not worth blocking the merge** - Merge with a `// TODO - ABC-123:` and a ticket (skill `tech-debt`).

## AI-drafted review findings <!-- Clean Code Playbook, tip 6 -->

Output from an AI reviewer (including the `swift-review` skill) is raw material, not comments to paste:

1. Check each finding: open the file, read the line. Then show the human the ones that hold, because a person has to stand behind every comment.
2. Drop anything without a concrete consequence, and any formatting or naming style the linter catches.
3. Rewrite the rest in your own voice, with what, because and suggestion, and a weight label.
4. Merge findings that share a cause into one comment.
5. Never post more AI findings than you'd write yourself. Ten comments get skimmed; three get fixed.

The author should never have to wonder whether a human read the code.

## Tone

- Comment on the code, not the person: "this function" rather than "you".
- Ask rather than command when you might be missing context.
- Assume the author had a reason. Ask what it was before calling it wrong.
- Expect to learn something. If the author's way turns out better than your suggestion, say so.
- Replying to a comment on your own code: thank, answer the because, and either change it or explain why not. "Done" is fine for small things.

## Output

Output each comment as: location, weight label, then the comment text ready to paste. Never post, reply, approve or resolve a thread until the human has read the exact text and said yes.

Background: Clean Code Playbook, tips 5-8 (https://swiftandmemes.com/clean-code-playbook/).
