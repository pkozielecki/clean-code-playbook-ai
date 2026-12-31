## What

<!-- One or two sentences on what changes for users or developers. -->

## Why

<!-- The ticket (ABC-123), and the reason if the ticket doesn't make it obvious. -->

## Proof (observed)

<!-- What you saw: tests that failed before the change and pass after, mutation checks, screenshots, measurements. Where should the reviewer start reading? -->

## Not verified

<!-- What you didn't check: devices, OS versions, flows you didn't drive. "Nothing" is rarely true. -->

## Screenshots

<!-- Before and after, for visible changes. Include dark mode and large text (not on macOS). -->

## Definition of done

<!-- The reasons behind this list: Clean Code Playbook, tips 3, 10, 14 and 29. -->

- [ ] Under ~500 changed lines, or split into stages (link the previous one)
- [ ] I've read every line of the diff, and can explain each one
- [ ] Changed logic has tests named as sentences, and I saw them fail before the fix
- [ ] Every shortcut has `// TODO - ABC-123: what and why`
- [ ] ADR added or updated if an architectural decision changed
- [ ] Rules file updated if module paths, vocabulary or conventions changed
