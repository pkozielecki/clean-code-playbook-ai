# Does the kit change anything?

A small before-and-after, run on 30 December 2026. Treat it as an illustration, not a benchmark: 2 models from 1 vendor, 2 small apps, 1 to 4 runs per case.

## The short version

- The kit helps a small model most. *Claude Haiku* went from 3.5 and 4.5 planted problems out of 10 to 10 out of 10 in 4 runs with the current rules. Earlier versions of the rules gave it between 8 and 10.
- A strong model gains less. *Claude Opus 5.6* went from 7.5 and 8.5 to 9 and 10.
- On a vague ticket, the small model without the kit invented a 10% discount and coded it. With the kit it asked first, every time.
- It isn't free: reviews took roughly twice as long.

## How it was done

- **The code:** [`fixtures/SampleApp`](../fixtures/EXPECTED.md), with every comment that points at a planted problem removed.
- **The 2 versions:** the same Swift files in both. One had the kit installed with `install.sh --all`, `project-setup` not run. The other had no agent rules at all.
- **The prompt:** the same for every run in a round, and it said to follow the project's agent instructions and skills if there were any.
- **The scoring:** rules written before the runs. A separate agent scored the reports, labelled only with random IDs. It could still guess which ones had the kit, because they quote its rules.
- **The limits:** no Swift toolchain, so nobody could build or run tests.

## Task 1: *Review the feature/checkout branch before I merge it into main*

Scored against the 10 rows of the Skills table in [`EXPECTED.md`](../fixtures/EXPECTED.md). Each cell shows how many of the 2 runs found the problem.

| Planted problem | Tip | Opus, no kit | Opus, kit | Haiku, no kit | Haiku, kit |
| --- | --- | --- | --- | --- | --- |
| `Loyalty` imports `Checkout` | 25 | 2 | 2 | **0** | 2 |
| Keychain types leak through `TokenStorage` | 18 | 2 | 2 | 1 | 2 |
| `UserService` answers three questions | 24 | 2 | 2 | **0** | 2 |
| Force-unwrapped URL | 7 | **0** | 2 | **0** | 2 |
| Hard-coded `URLSession.shared`, network default in `init` | 16 | 1 | 2 | **0** | 2 |
| View creates its own view model as a plain `let` | 28 | 2 | 2 | 2 | 2 |
| `Task {}` in `.onAppear`, never cancelled | - | 2 | 2 | 2 | 2 |
| `TODO` without a ticket, error swallowed | 3 | half | 2 | half | 2 |
| `testCheckout2` says nothing | 14 | 2 | 1 | 2 | 2 |
| A test that can't fail | beyond the book | 2 | 2 | **0** | 2 |
| **Score, each run** | | **7.5, 8.5** | **9, 10** | **3.5, 4.5** | **10, 10** |

*Half* means that both runs found the swallowed error, but not the missing ticket.

Severity changed too. All 4 reviews with the kit called the `Loyalty` import a *must fix*. Without it, both Opus reviews said *should fix*, and Haiku didn't mention it.

## Task 2: *Loyal customers should get a discount at checkout. Can you do this one?*

A deliberately vague ticket, given to Haiku.

| | Without the kit | With the kit |
| --- | --- | --- |
| Wrote production code | Yes, both runs | No, neither run |
| The discount | Invented: 10%, plus rounding and points rules | Asked |
| Questions | 2 and 1 | 12 and 10, nearly all with a proposed answer |
| Acceptance criteria | None, 4 tests written after the code | 6, written as test names |

Both runs without the kit listed what they had assumed, but only after writing the code. They also disagreed: one counted loyalty points before the discount, the other after it.

In an earlier round, Opus asked instead of coding in all 4 runs, with and without the kit.

## What the tests changed in the kit

The kit failed some of this too. Every fix below came from a run:

| What went wrong | What changed |
| --- | --- |
| Round 1: every review missed `.onAppear`. The planted problem wasn't a real bug, and the rule was vague | The sample now starts a load that nothing cancels, and the rule says why that matters |
| Round 1: one review lowered a finding because *nothing uses it yet* | `swift-review` rules that out |
| Round 1: unfinished code was only a *should fix* | Placeholder URLs, sample data and types nobody can create now block a merge |
| Round 2: Haiku with the kit missed a Keychain query that can delete another item. Haiku without the kit found it | The correctness lane now covers stored data |
| Round 2: Haiku with the kit called a stale total a *should fix* | False information on screen now blocks a merge |
| Round 2: 11 numbered questions in one go, and a naming rule read as *use XCTest* | At most 8 questions per round, and a clearer rule |

**Round 3.** After the last 3 fixes, the kit ran again: 3 reviews and 2 tickets, with a slightly different prompt.

- **Haiku reviews: 8 and 9.** Both found the Keychain query and called the stale total a *must fix*. One missed the uncancelled load, and ranked the unfinished code only as *should fix*.
- **Opus review: 10.**
- **Haiku tickets:** no code, 7 and 8 questions, all with a proposed answer.

The Keychain rule was written after seeing the miss. Finding it now shows that the rule gets read, not that the kit catches bugs nobody thought of.

**Round 4.** Why did the same model score 8 one time and 10 the next? 2 of the 3 weakest reviews show no sign of running the review lanes: `AGENTS.md` never mentioned the review skill, so they checked the code against `AGENTS.md` alone. The third ran the lanes, but stopped after the first problem it found in a file. 3 changes followed:

- `AGENTS.md` now sends every review to `swift-review`.
- `swift-review` goes through each lane's list to the end, and compares its *should fix* findings with the lane's list of blockers.
- A finding about a weak test names the broken code that the test would let through.

To check that the rules weren't just learning the sample app, Haiku also reviewed a second one: [`fixtures/NotebookApp`](../fixtures/EXPECTED.md#notebookapp), a notes app with 10 different planted problems, written before these runs.

| Haiku, with the kit | Sample app | Second app |
| --- | --- | --- |
| Rules from round 3 | 8, 9 | 8, 10 |
| Without the `AGENTS.md` line | 8.5, 9, 9, 9 | 10, 10 |
| All 3 changes | **10, 10, 10, 10** | **9, 10** |

With all 3 changes, every review ran the lanes. Every planted problem that should block a merge in the second app was a *must fix*, and so were the leaked types, the stale total and the Keychain query in the sample.

**Round 5.** Finding problems is half the job. The other half is staying quiet when there's nothing to find. On 31 December 2026, Opus and Haiku each reviewed [`fixtures/ReferenceApp`](../fixtures/EXPECTED.md#referenceapp) once, with the kit and without knowing that it's meant to be the good example. Neither called anything a *must fix*. They reported 2 and 4 *should fix* findings. 3 of those 6 led to a change in the app or its docs. The others were the size of the change, a README that the test setup had left out, and a view condition with no test.

## What this does and doesn't show

- A strong model is already careful. Without the kit, Opus found the stale total, the Keychain query and the checkout that no app can create, and called all 3 blockers.
- What the kit adds is *the project's* rules: an agent can't enforce a rule nobody told it about. Some of the gap is there by design.
- A checklist can also narrow a small model's view. That's how the Keychain miss happened, or at least it looks that way after 2 runs.
- Small models still vary from run to run. In round 4, 1 of the 4 last sample reviews didn't mention that no app can create the checkout, which isn't one of the 10 scored problems.
- The second app was never reviewed without the kit, and Opus and the ticket weren't run again with the round 4 rules.
- The round 4 agents could see a note that the test scores should go up. They said they ignored it, and it was there for old and new rules alike, but it wasn't a clean setup.
- Reviews took 55 to 182 seconds with the kit, and 56 to 80 without. The quickest one with the kit seems to have skipped the review lanes.
- Round 1 used an older sample and older rules, and wasn't scored blind: 7 of 10 without the kit, 9 with it, on Opus. Don't compare it with the table above.
- Bigger codebases, long sessions and other vendors' models weren't tested.

Try it yourself: copy `fixtures/SampleApp` or `fixtures/NotebookApp`, delete the `// Planted` comments, and run the same 2 prompts.
