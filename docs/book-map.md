# Book map

Where each tip of [Clean Code Playbook](https://swiftandmemes.com/clean-code-playbook/) lives in the kit. Read the tip for the *why*, open the file for the *how*. **Sample app** points at a planted problem in [`fixtures/`](../fixtures/EXPECTED.md) that breaks the tip. [`ReferenceApp`](../fixtures/ReferenceApp/README.md) shows how to follow them, and which ones an app can't show.

| Tip | In the kit | Sample app |
| --- | --- | --- |
| **1. Quality & Trade-offs** | | |
| 1. Ask what skipping quality costs you, not what having it costs you | `tech-debt` | |
| 2. There are times it's OK to let quality slide | `tech-debt`, `spec-check` | |
| 3. Handling tech debt in a smart way | `tech-debt`, SwiftLint `todo_requires_ticket` | `CheckoutViewModel.swift` |
| 4. Move idea validation to the left | `spec-check`, `prove` | |
| **2. Code Review** | | |
| 5. Appreciate the work behind the code you review | `review-comments`, `swift-review` | |
| 6. Never request a change without giving a reason | `review-comments`, `swift-review` | |
| 7. Automate the remarks that don't need a human | `configs/`, `project-setup`, `review-comments` | `CheckoutViewModel.swift` |
| 8. Pick your battles | `review-comments` | |
| **3. Documentation & Standards** | | |
| 9. Documentation fails by being passive | `rules-audit` | |
| 10. Capture the why, not just the what | `adr` | |
| 11. Write the documentation your AI agent can act on | `project-setup`, `rules-audit` | |
| 12. Treat the rules file like code, not like documentation | `rules-audit`, `project-setup` | |
| **4. Testing** | | |
| 13. Legacy code is untested code, not old code | `test-strategy`, `legacy-migration` | |
| 14. Write tests someone can read at 2am | `test-strategy` | `CheckoutTests.swift` |
| 15. Spend your test budget where the code actually changes | `test-strategy` (`churn.sh`) | |
| 16. A test that's hard to write is telling you about your design | `test-strategy` | `CheckoutViewModel.swift` |
| **5. Abstraction** | | |
| 17. Abstractions let you delay the decisions you can't make yet | `abstraction-check` | |
| 18. If you can't swap it, it isn't an abstraction | `abstraction-check` | `TokenStorage.swift` |
| 19. Look for the shared shape before you assume there isn't one | `abstraction-check` | |
| 20. The wrong abstraction costs more than duplication | `abstraction-check` | `NoteFormatter.swift` |
| **6. SOLID & Separation of Concerns** | | |
| 21. Single responsibility means 1 reason to change, not 1 job | `solid-check` | |
| 22. Open-closed is a bet on what will change, not a promise that nothing will | `solid-check` | |
| 23. The compiler checks the signatures. Liskov is about the behaviour | `solid-check` | |
| 24. Name a protocol after the question it answers | `solid-check`, `check_protocol_size.py` | `UserService.swift` |
| **7. Architecture & Modularity** | | |
| 25. Dependencies should never point up | `module-design` | `LoyaltyView.swift`, `SyncService.swift` |
| 26. Every `public` keyword is a promise | `module-design` | |
| 27. Don't rewrite the app. Give new code a better place to go | `legacy-migration` | |
| 28. Before migrating to `@Observable`, decide who owns each view model | `observable-migration` | `TransactionListView.swift` |
| **8. AI & Modern Workflow** | | |
| 29. AI removed the ceiling on pull request size. Put it back | `pr-prep`, `Dangerfile.swift` | |
| 30. Don't let the AI invent the missing spec | `spec-check`, `prove` | |
| 31. One concern, one AI reviewer | `swift-review` | |
| 32. An AI finding is a hypothesis. Verify it before a human reads it | `swift-review`, `prove` | |

**Beyond the book:** mutation checks and the proof contract in `prove` and the guided interview in `project-setup`.
