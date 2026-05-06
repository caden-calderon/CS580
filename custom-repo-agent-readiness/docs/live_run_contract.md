# Live Run Contract

This document describes the custom-repo live-run contract.

The final analysis is Codex-centered. The final matrix and replication path should be read as Codex-only unless a future study explicitly adds another harness.

## Purpose

The run contract standardizes:

- which historical tasks are selected;
- which workspace condition is applied;
- where materialized workspaces, prompts, logs, metrics, and scoring results land;
- how the final scoring replay avoids agent-edited tests influencing the outcome.

## Live Entry Point

From the repository root:

```bash
make custom-live REPO=owner/name AGENT=codex-cli REPLICATIONS=3
```

From `custom-repo-agent-readiness/`:

```bash
make live-pipeline REPO=owner/name AGENT=codex-cli REPLICATIONS=3
```

Live runs require a supported repository/task surface, network access, a local authenticated Codex CLI, and enough disk for clones and disposable workspaces.

## Run-Plan Artifact

Run plans are generated with:

```bash
uv run python -m src.cli build-run-plan \
  --repo owner/name \
  --deep-results-dir deep_results \
  --packet-dir packets \
  --candidates-dir candidates \
  --output-dir run_plans \
  --agent codex-cli \
  --replications 3
```

Generated run plans are local live-rerun outputs and are ignored by Git. The final scored matrix lives under `../final_analysis/data/`.

## Planning States

Run plans can use these states:

- `READY`: verified tasks exist and admission checks passed.
- `REVIEW_REQUIRED`: verified tasks exist, but a human should inspect the repo/task packet before live execution.
- `BLOCKED`: no verified tasks exist or admission failed.

Only `READY` or explicitly approved `REVIEW_REQUIRED` plans should be executed live.

## Per-Run Layout

The path template is:

```text
runs/{repo_short}/{candidate_id}/{harness_id}/{condition}/rep_{replication}/
```

Each run root is expected to contain:

- `metadata.json`;
- `issue_prompt.md`;
- `workspace/`;
- `logs/`;
- `result.json`;
- `metrics.json`.

The `runs/` directory is ignored because it contains local raw run outputs.

## Materialization

Use:

```bash
uv run python -m src.cli materialize-runs \
  --repo owner/name \
  --run-plan-dir run_plans \
  --clones-dir clones \
  --output-dir .
```

Materialization checks out the historical base commit, sanitizes local git history, creates an isolated workspace, and applies the selected condition from the Stage 4 degradation targets.

## Execution

Use:

```bash
uv run python -m src.cli execute-runs \
  --repo owner/name \
  --run-plan-dir run_plans \
  --clones-dir clones \
  --output-dir . \
  --agent codex-cli
```

Execution invokes Codex in the materialized workspace. The agent receives the task prompt and visible repository state, not the hidden oracle tests or gold patch.

## Oracle Scoring

After Codex finishes, the runner evaluates in a fresh scoring workspace:

- rematerialize the same historical base and condition;
- replay only the agent's non-test code changes;
- restore hidden bug-fix tests from the original PR;
- run hidden bug-fix tests and previously passing tests.

This protects the scoring standard from agent-edited tests while still evaluating the agent's code change.

## Metrics

Final scoring metrics:

- success/failure status;
- hidden bug-fix test failures;
- previously passing test failures;
- harness error status;
- final diff and test output paths.

Recovered process metrics:

- files opened before first edit;
- relevant files opened;
- exploration efficiency;
- command counts;
- validation command counts;
- failed command counts;
- edit/test/edit rework proxies;
- final cumulative token usage when available.

Current Codex logs do not support reliable time-to-first-edit, phase-specific token totals, or precise timing claims. Public reports should not claim those metrics.

## Parse And Analyze

Use:

```bash
uv run python -m src.cli parse-runs --repo owner/name --execution-dir .
uv run python -m src.cli analyze-runs --repo owner/name --stage6-dir .
```

Parsing enriches run metrics from preserved logs. Analysis builds derived summaries. For this repository, the committed final analysis under `../final_analysis/` is the source of truth.
