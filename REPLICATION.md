# Replication Guide

This repository has two different kinds of reproducibility.

1. **Final-result reproducibility:** rebuild the committed tables, figures, and reports from the anonymized derived data.
2. **Live experiment reproducibility:** recreate Codex runs from source repositories, degradations, prompts, agent logs, and oracle scoring.

The root `Makefile` covers both paths with separate targets. The default validation/rebuild targets do not launch new agents, scrape GitHub, clone worktrees, or rebuild the private raw run store. The explicit `llmj-live` and `swebench-live` targets are the live rerun entrypoints and may spend Codex/API time.

```bash
make setup
make all-check
make all-rebuild
make combined-stats
```

Live reruns require more: authenticated Codex CLI, network access, GitHub access, enough disk for cloned repositories and run worktrees, and backend-specific task/repository profiles.

## Before And After Commands

Before this cleanup, the common path was a mix of backend-local `uv run ...` commands, `PYTHONPATH=.` prefixes, and archived helper scripts. For example:

```bash
cd LLM-J
uv run python final_rq_analysis/scripts/build_analysis_tables.py
uv run python final_rq_analysis/scripts/build_figures.py

cd ../swebench-agent-readiness
PYTHONPATH=. uv run python final_analysis/scripts/validate_exports.py
PYTHONPATH=. uv run --extra dev ruff check src tests final_analysis/scripts
PYTHONPATH=. uv run --extra dev pytest
PYTHONPATH=. uv run python final_analysis/scripts/build_analysis_tables.py
PYTHONPATH=. uv run python final_analysis/scripts/build_case_study_manifests.py
PYTHONPATH=. uv run python final_analysis/scripts/enrich_rq2_metrics.py
PYTHONPATH=. uv run python final_analysis/scripts/build_figures.py
PYTHONPATH=. uv run python final_analysis/scripts/organize_outputs.py

uv run python ../combined_analysis/scripts/build_combined_analysis.py
```

After cleanup, final-result reproduction is:

```bash
make setup
make all-check
make all-rebuild
```

Focused rebuilds are:

```bash
make llmj-check
make llmj-rebuild
make swebench-check
make swebench-rebuild
make combined-rebuild
make combined-stats
```

Those commands rebuild the paper artifacts. They do not spend Codex runs.

For live runs, the short commands are:

```bash
make llmj-live REPO=owner/name AGENT=codex-cli REPLICATIONS=3
make swebench-live INSTANCE=psf__requests-1142 CONDITION=naming REP=0
```

Useful dry/planning commands:

```bash
make llmj-plan REPO=owner/name AGENT=codex-cli REPLICATIONS=3
make swebench-dry INSTANCE=psf__requests-1142 CONDITION=naming REP=0
```

## Important Caveat

This project is not a universal "run any Python repo" product. It is a research pipeline that was made reproducible for the repositories and tasks in the study.

The hard part was not just writing a generic degradation script. Historical Python repositories differ in build systems, dependency pins, test runners, packaging layout, Python version support, generated files, and brittle install behavior. Several supported repositories needed profile entries or narrow compatibility fixes before the same pipeline shape worked cleanly. If you point the live pipeline at an unsupported repository or an unsupported SWE-bench task, expect to do admission checks and possibly add repo/task-specific profile data before the run is meaningful.

That limitation is part of the result, not a defect to hide: agent-readiness experiments need both clean abstractions and honest per-repo execution contracts.

## Custom-Repo Backend: LLM-J

Use this backend when you have a normal GitHub Python repository and want end-to-end full results: scrape historical PRs, choose suitable tasks, build degraded historical workspaces, run Codex, parse logs, and score against hidden restored tests.

Run from `LLM-J/`:

```bash
cd LLM-J
uv sync --extra dev
cp .env.example .env
```

Set any credentials needed for fresh scraping and judging in `.env`. At minimum, fresh GitHub scraping expects a GitHub token. Live agent execution expects a locally installed and authenticated Codex CLI.

The one-command path from the repository root is:

```bash
make llmj-live REPO=owner/name AGENT=codex-cli REPLICATIONS=3
```

To stop after candidate selection, audits, and run-plan creation, use:

```bash
make llmj-plan REPO=owner/name AGENT=codex-cli REPLICATIONS=3
```

Optional knobs:

```bash
make llmj-live \
  REPO=owner/name \
  REPO_SHORT=name \
  JUDGE_PROVIDER=claude-code \
  AGENT=codex-cli \
  REPLICATIONS=3 \
  MAX_PRS=300 \
  AGENT_TIMEOUT=1800
```

The expanded pipeline below is what `make llmj-live` runs. Replace `owner/name` with your repository and set `REPO_SHORT` if the default short name is not right for your artifact filenames:

```bash
REPO=owner/name
REPO_SHORT=name

uv run python -m src.cli scrape \
  --repo "$REPO" \
  --output-dir candidates \
  --max-prs 300

uv run python -m src.cli evaluate \
  --input-dir candidates \
  --output-dir results \
  --repo "$REPO_SHORT" \
  --provider claude-code

uv run python -m src.cli deep-evaluate \
  --candidates-dir candidates \
  --results-dir results \
  --output-dir deep_results \
  --clones-dir clones \
  --repo "$REPO_SHORT"

uv run python -m src.cli audit-repo \
  --repo "$REPO" \
  --clones-dir clones \
  --output-dir audit_results

uv run python -m src.cli audit-naming \
  --repo "$REPO" \
  --clones-dir clones \
  --output-dir audit_results \
  --live

uv run python -m src.cli probe-stage2 \
  --repo "$REPO" \
  --profiles-dir repo_profiles \
  --clones-dir clones \
  --output-dir probe_results/host_stage2_compare

uv run python -m src.cli build-packet \
  --repo "$REPO" \
  --results-dir results \
  --deep-results-dir deep_results \
  --readiness-dir audit_results \
  --output-dir packets

uv run python -m src.cli build-run-plan \
  --repo "$REPO" \
  --deep-results-dir deep_results \
  --packet-dir packets \
  --candidates-dir candidates \
  --output-dir run_plans \
  --agent codex-cli \
  --replications 3

uv run python -m src.cli materialize-runs \
  --repo "$REPO" \
  --run-plan-dir run_plans \
  --clones-dir clones \
  --output-dir .

uv run python -m src.cli execute-runs \
  --repo "$REPO" \
  --run-plan-dir run_plans \
  --clones-dir clones \
  --output-dir . \
  --agent codex-cli \
  --agent-timeout-seconds 1800

uv run python -m src.cli parse-runs \
  --repo "$REPO" \
  --execution-dir .

uv run python -m src.cli analyze-runs \
  --repo "$REPO" \
  --stage6-dir .
```

The practical "before vs after" for live LLM-J runs is less about one old command becoming one new command, and more about having a documented sequence instead of remembering scattered Stage 4/5/6 invocations:

| Step | Command |
| --- | --- |
| Find candidate PRs | `uv run python -m src.cli scrape ...` |
| Judge/select tasks | `uv run python -m src.cli evaluate ...` and `deep-evaluate ...` |
| Check repo/degradation readiness | `uv run python -m src.cli audit-repo ...`, `audit-naming ...`, `probe-stage2 ...` |
| Build experiment packet/plan | `uv run python -m src.cli build-packet ...`, `build-run-plan ...` |
| Create degraded workspaces | `uv run python -m src.cli materialize-runs ...` |
| Spend Codex runs | `uv run python -m src.cli execute-runs ... --agent codex-cli` |
| Parse and summarize | `uv run python -m src.cli parse-runs ...`, `analyze-runs ...` |

For the committed paper results, the source-of-truth final analysis is already present under `LLM-J/final_rq_analysis/`. Rebuild it with:

```bash
make llmj-check
make llmj-rebuild
```

## SWE-bench Backend

Use this backend when you want paired clean-vs-degraded Codex runs on supported SWE-bench Verified task IDs. If you have an arbitrary GitHub repo rather than a SWE-bench instance ID, use LLM-J instead.

Run from `swebench-agent-readiness/`:

```bash
cd swebench-agent-readiness
uv sync --extra dev
```

The committed final analysis is rebuilt with:

```bash
make swebench-check
make swebench-rebuild
```

For a live one-cell rerun, use the root `make` target. It fetches the SWE-bench task snapshot, loads the committed eligibility profile, materializes clean and degraded workspaces, prepares the Python environment, runs Codex on both workspaces, replays the oracle tests, and writes comparison artifacts.

```bash
make swebench-live INSTANCE=psf__requests-1142 CONDITION=naming REP=0
```

Dry setup/configuration check without spending Codex:

```bash
make swebench-dry INSTANCE=psf__requests-1142 CONDITION=naming REP=0
```

For smoke tests that should not touch the submission tree, set `OUTPUT_ROOT`:

```bash
make swebench-dry INSTANCE=psf__requests-1142 CONDITION=naming REP=0 OUTPUT_ROOT=/tmp/cs580-swebench-smoke
```

Backend-local equivalent:

```bash
cd swebench-agent-readiness
make run-cell INSTANCE=psf__requests-1142 CONDITION=naming REP=0
make run-cell INSTANCE=psf__requests-1142 CONDITION=naming REP=0 SKIP_AGENT=1
make run-cell INSTANCE=psf__requests-1142 CONDITION=naming REP=0 SKIP_AGENT=1 OUTPUT_ROOT=/tmp/cs580-swebench-smoke
```

The lower-level script still supports options such as `--output-root`, `--source-clone`, `--snapshot-path`, and `--skip-agent`:

```bash
cd swebench-agent-readiness
PYTHONPATH=. uv run python scripts/run_codex_oracle_cell.py --help
```

The SWE-bench backend is less productized than the LLM-J backend. Its reusable modules are in `src/`, its supported task profiles are in `src/profiles/`, and historical full-matrix execution provenance is archived under `archive/provenance/`. Recreating the full matrix means iterating the supported `instance_id`, condition, and replication combinations, then rebuilding the final exports and figures.

## What Is Not Included

The anonymous repository intentionally excludes:

- raw Codex run directories;
- cloned source repositories and disposable worktrees;
- virtual environments and package caches;
- local Codex authentication state;
- private raw logs used only to refresh process metrics.

The derived tables, reports, figures, run plans, profiles, and provenance needed for the submitted analysis are included.
