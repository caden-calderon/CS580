# Replication Guide

This repository supports two levels of reproducibility.

1. **Final-result reproducibility**: rebuild the committed tables, figures, validation summaries, and statistical tests from included derived data.
2. **Live experiment reproducibility**: launch new Codex runs for supported custom-repo or SWE-bench tasks.

Most reviewers should start with final-result reproducibility. Live reruns are heavier: they require credentials, network access, local Codex setup, repository/task profiles, and enough disk for cloned repositories and disposable workspaces.

You cannot recreate the raw run store from this repository alone. Live reruns are available through explicit targets, but they require credentials, network access, local Codex setup, and supported repo/task profiles. With those pieces in place, the commands below show the intended flow and what each stage produces.

## Requirements

For final-result rebuilds:

- Python and `uv`.
- No GitHub token.
- No Codex run.
- No LLM API call.
- No source-repo cloning.

For custom-repo live reruns in `custom-repo-agent-readiness/`:

- `GITHUB_TOKEN`, used to scrape pull request metadata and files.
- Network access to GitHub and package indexes.
- Git and enough disk for cloned repositories and disposable workspaces.
- A local Codex CLI installation with working authentication for Stage 5 agent runs.
- A Stage 1 judge provider. The default command uses local `claude-code`; use another configured provider only if the backend supports it in your environment.
- A supported `repo_profiles/<repo>.json` entry, or a new profile that defines setup and scoring commands for the target repository.

For SWE-bench live cells in `swebench-agent-readiness/`:

- A local Codex CLI installation with working authentication.
- Network access and enough disk for task workspaces and Python environments.
- A supported task/profile entry for the requested SWE-bench instance.
- Environment tooling needed by the selected task, such as Python build tools and package installers.

## Quick Final-Result Rebuild

From the repository root:

```bash
make setup
make all-check
make all-rebuild
```

These targets do **not** launch new agents, scrape GitHub, clone worktrees, collect new SWE-bench cells, or contact LLM APIs.

Focused validation:

```bash
make custom-check
make swebench-check
```

Focused rebuilds:

```bash
make custom-rebuild
make swebench-rebuild
make combined-rebuild
make combined-stats
```

## What Each Rebuild Does

| Target | Purpose |
| --- | --- |
| `make setup` | Installs or refreshes the two backend Python environments with `uv`. |
| `make all-check` | Runs both backend validation suites without rebuilding generated report files. |
| `make all-rebuild` | Rebuilds custom-repo, SWE-bench, and combined result outputs from included data. |
| `make custom-check` | Runs custom-repo unit tests and compiles final-analysis scripts. |
| `make custom-rebuild` | Rebuilds custom-repo generated tables and figures from committed final-analysis data. |
| `make swebench-check` | Validates SWE-bench exports, runs ruff, and runs SWE-bench unit tests. |
| `make swebench-rebuild` | Rebuilds SWE-bench generated tables, figures, manifests, and validation summaries. |
| `make combined-rebuild` | Rebuilds cross-backend combined tables and figures. |
| `make combined-stats` | Rebuilds combined statistical-test outputs. |

Expected final-result flow:

1. `make setup` prepares the Python environments.
2. `make all-check` verifies the included exports, analysis scripts, lint rules, and tests.
3. `make all-rebuild` regenerates the result tables, figures, reports, and statistical-test outputs.
4. `git diff` should show no meaningful changes if the committed outputs already match the source data and generators.

## Custom-Repo Backend

Use `custom-repo-agent-readiness/` when you have a normal GitHub Python repository and want to scrape historical pull requests, select tasks, degrade the repo, run Codex, and score the results.

The custom-repo result is already committed under:

- `custom-repo-agent-readiness/final_analysis/REPORT.md`
- `custom-repo-agent-readiness/final_analysis/data/`
- `custom-repo-agent-readiness/final_analysis/tables/`
- `custom-repo-agent-readiness/final_analysis/figures/`

Rebuild the committed analysis:

```bash
make custom-check
make custom-rebuild
```

Manual equivalent from `custom-repo-agent-readiness/`:

```bash
uv sync --extra dev
uv run --extra dev pytest
uv run python final_analysis/scripts/build_analysis_tables.py
uv run python final_analysis/scripts/build_figures.py
uv run python -m py_compile final_analysis/scripts/*.py
```

The default rebuild skips `enrich_rq2_metrics.py` because that script refreshes process metrics from raw Codex logs. Those raw logs are not included here.

## Custom-Repo Live Rerun

Shortest root command:

```bash
make custom-live REPO=owner/name AGENT=codex-cli REPLICATIONS=3
```

Planning-only command:

```bash
make custom-plan REPO=owner/name AGENT=codex-cli REPLICATIONS=3
```

The expanded custom-repo live pipeline is:

```bash
cd custom-repo-agent-readiness

uv run python -m src.cli scrape \
  --repo owner/name \
  --output-dir candidates \
  --max-prs 300

uv run python -m src.cli evaluate \
  --input-dir candidates \
  --output-dir results \
  --repo name \
  --provider claude-code

uv run python -m src.cli deep-evaluate \
  --candidates-dir candidates \
  --results-dir results \
  --output-dir deep_results \
  --clones-dir clones \
  --repo name

uv run python -m src.cli audit-repo \
  --repo owner/name \
  --clones-dir clones \
  --output-dir audit_results

uv run python -m src.cli audit-naming \
  --repo owner/name \
  --clones-dir clones \
  --output-dir audit_results \
  --live

uv run python -m src.cli probe-stage2 \
  --repo owner/name \
  --profiles-dir repo_profiles \
  --clones-dir clones \
  --output-dir probe_results/host_stage2_compare

uv run python -m src.cli build-packet \
  --repo owner/name \
  --results-dir results \
  --deep-results-dir deep_results \
  --readiness-dir audit_results \
  --output-dir packets

uv run python -m src.cli build-run-plan \
  --repo owner/name \
  --deep-results-dir deep_results \
  --packet-dir packets \
  --candidates-dir candidates \
  --output-dir run_plans \
  --agent codex-cli \
  --replications 3

uv run python -m src.cli materialize-runs \
  --repo owner/name \
  --run-plan-dir run_plans \
  --clones-dir clones \
  --output-dir .

uv run python -m src.cli execute-runs \
  --repo owner/name \
  --run-plan-dir run_plans \
  --clones-dir clones \
  --output-dir . \
  --agent codex-cli

uv run python -m src.cli parse-runs \
  --repo owner/name \
  --execution-dir .

uv run python -m src.cli analyze-runs \
  --repo owner/name \
  --stage6-dir .
```

Unsupported repositories may require new or updated `repo_profiles/` entries before historical setup, degradation, and scoring are meaningful.

Custom-repo live flow:

| Stage | Command | What it does | Main output |
| --- | --- | --- | --- |
| Candidate scrape | `scrape` | Reads merged GitHub PRs and saves candidate metadata, file paths, and diffs. | `candidates/` |
| Initial judge | `evaluate` | Uses the configured judge provider to shortlist plausible bug-fix PRs. | `results/` |
| Mechanical admission | `deep-evaluate` | Replays candidate patches in isolated clones and checks that hidden bug-fix tests behave correctly. | `deep_results/` |
| Repo readiness | `audit-repo`, `audit-naming`, `probe-stage2` | Checks whether setup, tests, naming transforms, and scoring commands are usable for the repo. | `audit_results/`, `probe_results/` |
| Task packet | `build-packet` | Combines selected PRs, test oracles, and readiness evidence into task inputs. | `packets/` |
| Run plan | `build-run-plan` | Expands tasks into clean/degraded conditions and replications for the selected agent. | `run_plans/` |
| Workspace materialization | `materialize-runs` | Creates one isolated workspace per planned run and applies exactly one degradation. | `runs/` workspaces |
| Agent execution | `execute-runs` | Runs Codex in each planned workspace and records logs, patches, and exit state. | `runs/*/logs/`, `result.json` |
| Parse and score | `parse-runs`, `analyze-runs` | Extracts process metrics, restores hidden tests, scores target fixes and regressions, and builds analysis slices. | Stage 6/7 metrics and matrices |

`make custom-plan` stops after the run-plan stage. Use it to confirm that scraping, judging, admission, repo readiness, and task expansion make sense before spending agent runtime. `make custom-live` continues into workspace materialization, Codex execution, parsing, and scoring.

## SWE-bench Backend

Use `swebench-agent-readiness/` when you want paired clean-vs-degraded Codex runs on supported SWE-bench Verified task IDs.

The SWE-bench result is already committed under:

- `swebench-agent-readiness/final_analysis/REPORT.md`
- `swebench-agent-readiness/results/`
- `swebench-agent-readiness/final_analysis/data/`
- `swebench-agent-readiness/final_analysis/tables/`
- `swebench-agent-readiness/final_analysis/figures/`

Rebuild the committed analysis:

```bash
make swebench-check
make swebench-rebuild
```

Manual equivalent from `swebench-agent-readiness/`:

```bash
uv sync --extra dev
PYTHONPATH=. uv run python final_analysis/scripts/validate_exports.py
PYTHONPATH=. uv run --extra dev ruff check src tests final_analysis/scripts
PYTHONPATH=. uv run --extra dev pytest

PYTHONPATH=. uv run python final_analysis/scripts/build_analysis_tables.py
PYTHONPATH=. uv run python final_analysis/scripts/build_case_study_manifests.py
PYTHONPATH=. uv run python final_analysis/scripts/enrich_rq2_metrics.py
PYTHONPATH=. uv run python final_analysis/scripts/build_figures.py
PYTHONPATH=. uv run python final_analysis/scripts/organize_outputs.py
PYTHONPATH=. uv run python final_analysis/scripts/validate_exports.py
```

`build_manual_audit.py` is not part of the normal rebuild because it checks raw agent logs under `runs/`.

## SWE-bench Live Cell

Run one supported task/condition/replication cell:

```bash
make swebench-live INSTANCE=psf__requests-1142 CONDITION=naming REP=0
```

Dry setup/configuration check without spending Codex time:

```bash
make swebench-dry INSTANCE=psf__requests-1142 CONDITION=naming REP=0
```

For disposable smoke tests, write outside the repository:

```bash
make swebench-dry INSTANCE=psf__requests-1142 CONDITION=naming REP=0 OUTPUT_ROOT=/tmp/cs580-swebench-smoke
```

Backend-local equivalent:

```bash
cd swebench-agent-readiness
make run-cell INSTANCE=psf__requests-1142 CONDITION=naming REP=0
make run-cell INSTANCE=psf__requests-1142 CONDITION=naming REP=0 SKIP_AGENT=1
```

Lower-level options:

```bash
cd swebench-agent-readiness
PYTHONPATH=. uv run python scripts/run_codex_oracle_cell.py --help
```

The SWE-bench backend is profile-backed. Unsupported task IDs may need new eligibility/profile JSON and environment triage before they can be compared fairly.

SWE-bench live flow:

1. The runner loads the requested instance profile and condition.
2. It materializes a clean task workspace and a degraded task workspace.
3. With `SKIP_AGENT=1`, it stops after setup/configuration checks. This is the cheap smoke-test path.
4. Without `SKIP_AGENT=1`, it runs Codex on the clean and degraded workspaces.
5. It replays the oracle tests, parses Codex logs, and writes comparison outputs for that cell.

Use `make swebench-dry` first when checking a machine or a new output directory. Use `make swebench-live` only after dry setup passes.

## What Is Not Included

This repository intentionally excludes:

- raw Codex run directories;
- cloned source repositories and disposable worktrees;
- virtual environments and package caches;
- local Codex authentication state;
- raw logs used only to refresh process metrics.

The included derived tables, reports, figures, profiles, source exports, validation scripts, and provenance files are the reproducible evidence layer. Live reruns generate additional local planning and run outputs that are intentionally ignored by Git.
