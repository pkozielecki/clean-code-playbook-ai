# <Area name>: rules for agents

<!-- Written by the project-setup skill from Clean Code Playbook Kit. Read together with the root AGENTS.md. Keep it under ~15 lines: only what's specific to this folder. -->

<What lives here, in one sentence, and why a mistake here costs more than elsewhere.>

## Never
- <The failure that would hurt most, as a concrete action: write user data without a backup, log a token, unlock a purchase without a verified transaction.>

## Always
- <The check that prevents it, and where it lives: the one type allowed to write, the guard every delete goes through.>

## Proof
- <What proves a change here is safe: a round-trip test, a mutation check on the guard, a fixture run. See skill `prove`.>
