# Custom-Repo Experimental Pipeline

This document describes the custom-repo backend used for the final analysis. Earlier prototypes considered extra harnesses, broader replication, and a more ambitious readiness-score tool. The final custom-repo matrix is narrower: **Codex-only, 10 Python repositories, 30 historical pull-request tasks, 5 workspace conditions, and 150 scored runs**.

For the result narrative, read `../final_analysis/REPORT.md`. This file explains how those results were produced.

## Core Design

The study measures whether changing one codebase property affects Codex on the same task.

The paired design is the key idea:

- take a real historical pull request;
- check out the repository before that pull request;
- ask Codex to recreate the fix;
- repeat the same task under clean and degraded workspace conditions;
- score the resulting non-test code changes against hidden bug-fix tests and previously passing tests.

This avoids comparing one repository against another. Repository size, domain, and historical build quirks still matter, but the strongest evidence comes from same-task clean-vs-degraded comparisons.

## Final Conditions

| Condition | What Codex saw |
| --- | --- |
| `clean` | Original historical workspace before the target PR. |
| `naming` | Meaningful identifiers in selected source/test surfaces were replaced with generic names. |
| `type_hints` | Python type annotations were removed conservatively. |
| `comments_docstrings` | Comments and docstrings were removed. |
| `remove_tests` | Visible executable tests were removed while test-support infrastructure was preserved. Hidden scoring tests were restored during evaluation. |

The remove-tests condition changed what Codex could inspect while working. It did not weaken the final scoring standard.

## Stage 1: Candidate Collection

The pipeline scraped historical merged pull requests for each selected Python repository. Candidate files live under `../candidates/`.

Candidates were useful only when they had enough task signal for an agent repair experiment: a clear change, associated tests, reasonable scope, and repository state that could be reconstructed locally.

## Stage 2: Candidate Selection And Verification

The selection pipeline combined LLM-J screening with mechanical verification. The LLM judge scored candidate PRs for scope, test coverage, degradation relevance, prompt clarity, and complexity. A deeper pass added navigation depth, which measures how much cross-file understanding the task requires.

This matters because the experiment needs a middle difficulty band. If a task is too easy, Codex may solve it under every condition. If it is too hard, Codex may fail clean and degraded. The strongest degradation signal comes from tasks where repository signals can plausibly change the result.

The important verification rule was:

- base code plus restored hidden bug-fix tests should fail before the fix;
- base code plus the original source patch and hidden tests should pass;
- previously passing tests should remain usable for regression checks.

The selected task manifests under `../results/` are lightweight selection files. Deeper verification outputs are generated locally by the live pipeline because they depend on clones, worktrees, or raw run directories.

For the detailed LLM judge rubric and task-selection rationale, read `llm_judge.md`.

## Stage 3: Repo Profiles And Admission

Historical Python repositories are not interchangeable. The pipeline uses repo profiles to capture environment and test-command knowledge that should not be hard-coded into generic workflow code.

Profiles can describe Python versions, install commands, dependency pins, pytest plugin policy, environment variables, known historical quirks, and degradation safety notes.

Profile files live in `../repo_profiles/`.

## Stage 4: Workspace Materialization And Degradation

For each selected run, the pipeline created an isolated workspace at the historical base commit and applied exactly one condition.

The degradation contract is defined in `degradation_contract.md`. Its main rule is controlled information loss: remove one signal at a time while preserving enough repository behavior for a fair agent run and final scoring replay.

For non-test degradations, selected test files could also be degraded so Codex could not simply recover clean naming, type, or documentation signals from untouched tests.

## Stage 5: Codex Runs

The custom-repo matrix uses Codex CLI runs. Each run gave Codex:

- the materialized workspace;
- the issue/task prompt recovered from the historical PR;
- no hidden test list;
- no gold patch.

Codex produced code changes in the workspace. Raw run directories are local working outputs; the final derived matrices and audit references are included under `../final_analysis/`.

## Stage 6: Oracle Scoring

After Codex finished, the harness scored the run in a fresh workspace.

The scoring replay:

- rematerialized the same historical base and condition;
- applied only the agent's non-test code changes;
- restored hidden bug-fix tests from the historical PR;
- ran hidden bug-fix tests and previously passing tests.

A run succeeded only if both were true:

- hidden bug-fix tests passed, meaning the target behavior was fixed;
- previously passing tests did not regress.

The reports use two terms for the scoring checks:

- **hidden bug-fix tests**: tests added by the original PR that should pass after a correct fix;
- **previously passing tests**: tests that should keep passing after the agent patch.

## Stage 7: Process Metrics And Analysis

The final analysis uses two evidence layers:

- final scoring outcomes, which are the strongest evidence;
- recovered Codex process metrics, which are supporting evidence.

Process metrics include command counts, validation-command counts, failed-command counts, edit/test/edit proxies, files opened before first edit, exploration efficiency, and token totals where recoverable.

The current logs do **not** support reliable timing claims, time-to-first-edit claims, or phase-specific token claims. The final reports intentionally frame process metrics as suggestive support rather than as a complete model of agent behavior.

## Final Matrix

| Quantity | Value |
| --- | ---: |
| Repositories | 10 |
| Historical PR tasks | 30 |
| Conditions per task | 5 |
| Scored Codex runs | 150 |
| Successes | 101 |
| Failures | 49 |
| Harness errors | 0 |

The key custom-repo result is that naming degradation had the largest final-outcome damage: `8/30` same-task naming comparisons were clean-pass / degraded-fail, compared with `2/30` for type hints, `3/30` for comments/docstrings, and `1/30` for remove-tests.

## RQ Framing In The Final Artifact

**RQ1: Which properties hurt final repair success?**

Naming is the clearest measured negative condition in the custom-repo matrix.

**RQ2: Did degradations change how Codex worked?**

Yes, but process evidence is supporting. Degradations changed failure shape, validation behavior, token/runtime burden, and rework proxies, but these metrics are not a full behavioral trace.

**RQ3: How accurate is agent-in-the-loop scoring compared to static heuristics?**

The final matrix does not justify a broad predictive comparison. Naming/semantic navigation is the best-supported outcome signal; broader static heuristics need outcome calibration before they can be treated as predictors.

## Repository Boundary

Included here:

- final analysis reports, tables, figures, derived data, and scripts;
- candidate and selection files needed for provenance;
- repo profiles and run-plan provenance;
- tests and reusable pipeline code.

Generated locally and ignored:

- raw Codex run directories;
- disposable worktrees and clones;
- local Codex state;
- raw logs used only to refresh process metrics;
- large or machine-specific intermediate verification stores.

Use `../../REPLICATION.md` for rebuild and live-rerun commands.
