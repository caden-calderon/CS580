# LLM-J Task Selection

The custom-repo backend depends on one deceptively hard problem: finding historical pull requests that make good agent-repair tasks.

The study is not trying to show that Codex can fix any random PR. It is trying to measure whether a codebase property, such as naming or type hints, changes Codex's chance of solving the same task. That only works when the task itself is usable. A bad task can hide the effect we are trying to measure.

If a PR is too easy, Codex may solve it in every condition. If a PR is too hard, Codex may fail clean and degraded. If a PR has no reliable tests, there is no scoring oracle. If a PR is a broad refactor, it becomes unclear what the agent was supposed to do. If the fix is entirely local to one obvious function, degrading the rest of the repository may not matter.

The useful signal lives in the middle: real bug fixes that are clear, test-backed, moderately difficult, and require enough repository navigation that codebase quality could plausibly tip the outcome.

## Why Use An LLM Judge

Selecting tasks is a multi-criteria judgment problem. A candidate PR needs to be:

- well-scoped, so the target behavior is coherent;
- tested, so the final scoring oracle is meaningful;
- relevant to the degradations, so there is naming, typing, documentation, or test signal to remove;
- clear enough to become an agent prompt;
- difficult enough to be informative, but not so difficult that clean and degraded both fail.

Doing this manually across many repositories does not scale, and simple mechanical filters are not enough. A PR can have tests and a small diff but still be a poor agent task. The LLM-J layer exists to make that first judgment pass repeatable.

The judge uses point-wise evaluation. That means it scores each PR independently against a fixed rubric instead of ranking PRs against each other. This fits the job: we are not asking which PR is best in the abstract. We are asking whether each PR clears the bar for an experiment.

## Stage 1: Fast Rubric Screening

Stage 1 sends the candidate PR diff and metadata to an LLM judge. The judge scores five criteria from 1 to 5:

| Criterion | What It Measures |
| --- | --- |
| Scope | Is this one coherent bug fix rather than a broad refactor or mixed feature? |
| Test coverage | Does the PR include tests or enough test signal to build an oracle? |
| Degradation relevance | Does the changed surface contain meaningful names, types, comments, tests, or structure? |
| Prompt clarity | Can the issue or PR description be turned into a useful task prompt? |
| Complexity | Is the task in the useful middle: not trivial, not unrealistic? |

The output is an `ACCEPT`, `REVIEW`, or `REJECT` recommendation. Stage 1 is cheap enough to run over many scraped PRs and strong enough to reject obvious non-tasks: docs-only changes, tiny cleanup PRs, broad refactors, PRs with no tests, and tasks with poor prompt material.

Complexity is especially important. The goal is not to collect the hardest possible tasks. The goal is to collect tasks where the repository condition could change the result.

## Stage 2: Mechanical Validation

The LLM judge can say that a PR looks like a good task. It cannot prove that the task works.

Stage 2 checks the candidate in a historical repository checkout. The validation rule is:

- check out the repository before the PR merged;
- apply the PR's test patch and confirm the target tests fail before the fix;
- apply the original source patch and confirm those target tests pass after the fix;
- keep previously passing tests available for regression checks.

This is the same basic fail-to-pass idea used by SWE-bench. It matters because historical PRs are messy. A test patch may not apply cleanly. A dependency may have drifted. A test may already pass at the base commit. A gold patch may not restore the expected behavior under the reconstructed environment.

The early Starlette pilot made this clear. Stage 1 accepted 52 candidates, but 23 of them failed mechanical preflight. Most of those failures had no clean fail-to-pass signal at the historical base commit. Without Stage 2, nearly half of the accepted-looking tasks would have produced unreliable experiment rows.

That is the key lesson: LLM-J is useful for judgment, but mechanical validation is what protects the scoring standard.

## Stage 3: Navigation Depth

After the fast screen and mechanical check, the pipeline adds more repository context. This stage looks beyond the PR diff because the agent does not experience the task as a diff. Codex sees a whole workspace. It searches files, follows imports, opens tests, reads nearby modules, and builds a local model of how the project works.

Navigation depth measures how much of that cross-file understanding the task requires:

| Depth | Meaning |
| --- | --- |
| 1 | Mostly self-contained local fix. |
| 2 | Requires one related file or nearby dependency. |
| 3 | Requires relationships across two or three files. |
| 4 | Requires broader module structure, class hierarchy, or architectural tracing. |

Depth matters because the degradations are repository-workspace interventions. If the fix is fully obvious from one function, then degraded names or missing comments elsewhere have little room to affect Codex. If the fix requires tracing behavior across modules, tests, fixtures, and call sites, then naming, type hints, comments, and visible tests become part of the agent's navigation surface.

The best custom-repo tasks are therefore not merely "valid PRs." They are valid PRs with enough navigation depth for the degradation to matter.

## What LLM-J Does Not Prove

LLM-J is only a task-selection tool. It does not decide whether a degradation hurt Codex.

It does not:

- score Codex's final patch;
- replace hidden bug-fix tests;
- replace regression tests;
- prove that a degraded failure was caused by the degradation;
- evaluate Factory-style readiness reports.

The final evidence comes later, after Codex runs in clean and degraded workspaces and the oracle scores only Codex's non-test code changes.

## Final Custom-Repo Selection Flow

The final custom-repo flow is:

1. Scrape merged PR candidates from a supported Python repository.
2. Run Stage 1 LLM-J rubric screening.
3. Run Stage 2 mechanical fail-to-pass validation.
4. Add repository context and navigation-depth assessment.
5. Select task packets for supported repositories.
6. Use repo profiles to reconstruct historical setup and test commands.
7. Materialize one clean or degraded workspace per task.
8. Run Codex.
9. Score Codex's non-test code changes in a fresh oracle workspace.

The final matrix used 30 selected historical PR tasks across 10 Python repositories. The important point is not that the judge was trusted blindly. It was one layer in a pipeline that combines judgment, historical reconstruction, mechanical validation, and final oracle scoring.
