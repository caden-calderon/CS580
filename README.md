# Agent Readiness Study

## Abstract

AI coding agents do not fail only because the model is weak. They also fail because the repository they are working in may be hard to navigate, poorly signposted, weakly validated, or missing the signals agents use to understand intent. This repository studies that codebase side of agent performance.

We ran Codex on real Python bug-fix tasks under clean and degraded codebase conditions. Each comparison keeps the task, repository, and scoring oracle fixed, then changes one codebase property at a time: naming, type hints, comments/docstrings, or visible tests. Across the combined custom-repo and SWE-bench backends, naming and semantic clarity were the clearest tested readiness signal. Broad checklist-style readiness scoring was not supported by these results.

## Problem Statement

Organizations are adopting AI coding agents across real repositories, but agent performance varies sharply from one codebase to another. A benchmark score can tell us whether an agent solved a task, but it usually cannot tell us why the agent failed. Did the model lack the capability, or did the codebase make the task unnecessarily hard?

Existing software diagnostics answer similar questions for humans and systems. Linters flag style issues. Coverage tools measure tests. Accessibility checkers identify usability barriers. There is no equivalent, well-validated diagnostic for whether a codebase is ready for AI coding agents.

That gap matters because teams otherwise discover agent-readiness problems by trial and failure. An agent may waste time navigating vague names, scattered behavior, missing examples, weak tests, or unclear setup. Without controlled evidence, teams are left with broad advice instead of knowing which codebase properties actually affect repair success.

## What Current Benchmarks And Tools Miss

Benchmarks such as SWE-bench evaluate coding agents on real software tasks. They are useful, but they mainly treat the repository as the task environment. They do not isolate individual codebase properties. If an agent fails a SWE-bench task, the failure could come from task difficulty, agent limitations, repository structure, missing context, or some interaction among all of those.

Factory.ai-style readiness reports recognize a real need: teams want to know whether their repositories are ready for agents. The issue is evidence. Broad readiness pillars such as testing, documentation, build setup, observability, and task discovery are plausible, but a checklist does not by itself show that those pillars predict agent repair outcomes. Our results push on that assumption. We found strong outcome evidence for naming/semantic clarity, weaker or process-shaped evidence for the other tested dimensions, and no basis for a broad all-purpose readiness score from this dataset.

## Research Questions

This study started from three questions:

1. **RQ1: Which codebase properties affect agent repair success?**
   This is the main outcome question. We tested whether degrading a specific repository signal makes Codex less likely to solve the same bug-fix task. The strongest evidence is a clean-pass / degraded-fail pair: Codex solved the task in the clean workspace, then failed when one property was degraded.

2. **RQ2: Is agent-readiness multi-dimensional?**
   Multi-dimensional means readiness is not just one pass/fail axis. A codebase property might not change final solve rate but could still change how much Codex searches, how many files it edits, how much validation it does, how many tokens it spends, or whether it introduces regressions. RQ2 asks whether different degradation families affect different parts of the repair process.

3. **RQ3: How accurately can an agent-in-the-loop scoring tool predict codebase agent-readiness compared to static heuristic approaches?**
   The original goal was to compare an outcome-calibrated scoring approach against static checklist-style readiness heuristics. The final evidence did not justify that comparison as a broad scoring result. Naming was the only strong repeated outcome signal. A score built from these data would mostly say "semantic naming matters," while broader checklist claims would need calibration against actual agent outcomes before being treated as predictive.

## Study Design

The core design is same-task comparison. We do not ask whether one repository is easier than another. We ask whether Codex behaves differently on the same task when one codebase property is degraded.

Each run uses one of five workspace conditions:

| Condition | What changed | Example |
| --- | --- | --- |
| `clean` | Original historical codebase. | No degradation. |
| `naming` | Meaningful class, function, and local variable names were replaced with generic names. | `InvoiceParser.parse_total(amounts)` can become `Cls0.fn0(v0)`. |
| `type_hints` | Python type annotations were removed while preserving runtime behavior. | `def load(path: Path) -> dict[str, Any]:` becomes `def load(path):`. |
| `comments_docstrings` | Comments and docstrings were removed. | A function body remains, but explanatory text around it disappears. |
| `remove_tests` | Visible executable tests were removed while Codex worked; final scoring tests were restored afterward. | `tests/test_parser.py` is removed, while fixtures and test support files are preserved when needed. |

The degradations are applied inside real materialized repository workspaces, not to isolated snippets in a prompt. Each run starts from a historical checkout, then the pipeline applies one controlled degradation across the target source/test surface for that task and repository. For non-test degradations, test files can also be degraded so Codex cannot recover clean naming, type, or documentation clues from untouched tests. The goal is to remove one information channel while keeping the repository runnable enough for a fair agent attempt and oracle replay.

The agent keeps normal tool access. It can read files, search, edit code, run commands, install dependencies, and write its own tests. The experiment changes the repository, not the agent's basic workflow.

The target tests from the original pull request are hidden while Codex works. That mirrors the real bug-fix setting: when a developer starts an issue, the future validation tests usually do not already exist in the working tree. After Codex finishes, the scoring harness restores those hidden bug-fix tests and also checks previously passing tests for regressions.

A run succeeds only if both are true:

- Codex fixes the target behavior.
- Codex does not break tests that previously passed.

## Pipeline Overview

The repository has two backends. They share the same conceptual design but use different task sources.

### Custom-Repo Backend

The custom-repo backend uses historical pull requests from 10 Python repositories.

The hard part is finding tasks that are neither trivial nor impossible. A one-line fix may pass even after degradation; a sprawling historical change may fail in both clean and degraded workspaces. The useful signal lives in the middle, where repository quality can plausibly tip the outcome.

The custom backend uses an LLM-J (LLM-as-a-Judge) task-selection pipeline before any agent runs:

1. Scrape merged GitHub PRs and candidate task metadata.
2. Score each candidate with a point-wise LLM judge using a rubric for scope, test coverage, degradation relevance, prompt clarity, and complexity.
3. Mechanically validate accepted candidates: the historical base plus test patch should fail, and the base plus test patch plus gold source patch should pass.
4. Add deeper repository context, including navigation depth: whether the fix requires cross-file understanding rather than a self-contained local edit.
5. Build task packets and repo profiles for selected historical PRs.
6. Materialize one isolated workspace per task/condition.
7. Apply exactly one degradation.
8. Run Codex.
9. Replay Codex's non-test changes in a fresh scoring workspace.
10. Restore hidden bug-fix tests and run the oracle.
11. Build final tables, figures, and process summaries.

The final custom-repo matrix contains 150 scored Codex runs: 30 historical PR tasks across five conditions.

For the detailed task-selection and LLM-J story, see `custom-repo-agent-readiness/docs/llm_judge.md`.

### SWE-bench Backend

The SWE-bench backend uses SWE-bench Verified tasks from established benchmark repositories.

1. Select supported SWE-bench task IDs.
2. Build paired clean and degraded task workspaces.
3. Run Codex on the clean/degraded pair for a condition.
4. Replay the official oracle tests.
5. Parse Codex logs and comparison packets.
6. Export paired outcome, process, token, and patch-shape matrices.

The final SWE-bench analysis contributes paired clean-vs-degraded comparisons across the same four degradation families.

## Results

Across both backends, naming was the clearest tested readiness signal.

| Condition | Paired comparisons | Clean-pass / degraded-fail |
| --- | ---: | ---: |
| Naming | 60 | 19 |
| Type hints | 60 | 2 |
| Comments/docstrings | 63 | 3 |
| Remove tests | 62 | 1 |

The strongest evidence is the clean-pass / degraded-fail transition: Codex solved the task clean, then failed when one property was degraded. Naming produced far more of these transitions than the other tested conditions.

RQ2 is more nuanced. The process metrics suggest that degradations can change how Codex searches, validates, edits, and spends tokens even when final pass/fail does not change. That supports a multi-dimensional framing, but it does not prove a complete readiness model. Current process metrics are proxies, not direct measurements of reasoning quality.

RQ3 is a negative or reframed result. The original question asked whether an agent-in-the-loop scoring tool could predict codebase agent-readiness more accurately than static heuristic approaches. The final evidence did not support a broad predictive comparison. A broad score would need evidence that multiple measured dimensions predict agent outcomes. In this study, naming was the only strong repeated outcome-backed signal. Factory-style readiness pillars remain plausible engineering hygiene, but these results challenge the idea that broad checklist pillars should be treated as validated predictors without outcome calibration.

## Threats To Validity

These results should be read with clear boundaries:

- The study is Python-only and bug-fix-task-focused.
- The final results are Codex-centered; other agents may react differently.
- Many task/condition cells were run once, so individual cases are noisy.
- Type-hint degradation was underpowered in places because many selected task surfaces had little annotation surface to remove.
- Passing hidden and regression tests is not the same as producing a perfect pull request.
- Process metrics such as command counts, files opened, token use, and exploration efficiency are useful proxies, not complete explanations of agent reasoning.
- Public benchmark tasks and GitHub PRs may appear in model training data; same-task clean/degraded comparison mitigates task-selection bias but cannot eliminate pretraining concerns.

The safe headline is narrow: naming and semantic clarity were the strongest tested readiness signal for Codex repair success in this dataset. The study does not support a universal readiness score.

## Repository Layout

| Path | Purpose |
| --- | --- |
| `combined_analysis/` | Cross-backend synthesis, shared tables, figures, and statistical tests. |
| `custom-repo-agent-readiness/` | Custom historical-PR backend, final report, analysis data, and pipeline code. |
| `swebench-agent-readiness/` | SWE-bench backend, final report, source exports, profiles, and provenance. |
| `factory_ai_readiness_reports/` | Static Factory-style readiness reports retained as RQ3 context. |
| `PROJECT_MAP.md` | Folder and data map. |
| `REPLICATION.md` | Rebuild and live-rerun guide. |

For the main result, read `combined_analysis/REPORT.md`. For exact values, use each backend's `final_analysis/tables/` folder and the combined tables under `combined_analysis/tables/`.

## Reproducibility

Final-result rebuilds use included derived data. They do not launch new agents, scrape GitHub, clone source repositories, collect new SWE-bench cells, or contact LLM APIs.

```bash
make setup
make all-check
make all-rebuild
```

Focused targets:

```bash
make custom-check
make custom-rebuild
make swebench-check
make swebench-rebuild
make combined-rebuild
make combined-stats
```

Live reruns are explicit and require additional setup:

```bash
make custom-live REPO=owner/name AGENT=codex-cli REPLICATIONS=3
make swebench-live INSTANCE=psf__requests-1142 CONDITION=naming REP=0
```

You cannot recreate the raw run store from this repository alone. Live reruns require credentials, network access, local Codex setup, and supported repo/task profiles. See `REPLICATION.md` before running live targets.
