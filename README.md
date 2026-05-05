# CS580 Anonymous Agent Readiness Study

This anonymous repository contains the final handoff package for the agent-readiness degradation study.

If you just opened this repository, read in this order:

1. `combined_analysis/REPORT.md`
2. `combined_analysis/tables/README.md`
3. `combined_analysis/figures/README.md`
4. `combined_analysis/statistical_tests/README.md`
5. `REPLICATION.md`

Backend-specific details live here:

- `LLM-J/`: custom-repo backend using historical Python pull requests.
- `LLM-J/final_rq_analysis/REPORT.md`: custom-repo final report.
- `swebench-agent-readiness/`: SWE-bench backend using SWE-bench Verified tasks.
- `swebench-agent-readiness/final_analysis/REPORT.md`: SWE-bench final report.
- `factory_ai_readiness_reports/`: repository-level readiness reports used as part of the custom-repo evidence package.
- `REPLICATION.md`: live rerun commands and caveats.

## Short Result

Across both backends, naming and semantic clarity are the strongest tested readiness signal for Codex repair success. Type hints, comments/docstrings, and visible tests showed weaker or more process-shaped evidence in these runs.

The safest conclusion is narrow: these results support outcome-calibrated readiness signals, especially around naming/semantic navigation. They do not yet support a broad all-purpose readiness score.

## What Is In Scope

- Final reports, generated tables, generated figures, and analysis scripts.
- Lightweight derived data needed to rebuild the final tables and figures.
- Historical/archive notes that explain provenance.

Raw run directories, cloned repositories, local Codex state, virtual environments, and worktrees are intentionally not part of the GitHub read path.

## Quick Commands

From this repository root:

```bash
make setup
make all-check
make all-rebuild
```

Common focused commands:

```bash
make llmj-check
make llmj-rebuild
make llmj-plan REPO=owner/name
make llmj-live REPO=owner/name AGENT=codex-cli REPLICATIONS=3
make swebench-check
make swebench-rebuild
make swebench-live INSTANCE=psf__requests-1142 CONDITION=naming REP=0
make swebench-dry INSTANCE=psf__requests-1142 CONDITION=naming REP=0
make combined-rebuild
make combined-stats
```

The default validation and rebuild targets do not launch new agent runs, collect new SWE-bench cells, clone raw worktrees, or contact LLM APIs. The explicit `llmj-live` and `swebench-live` targets are the live rerun entrypoints and may spend Codex/API time.

For live agent reruns, use `REPLICATION.md`. In short: LLM-J has a repo-level CLI pipeline (`python -m src.cli scrape`, `build-run-plan`, `materialize-runs`, `execute-runs`, `parse-runs`, `analyze-runs`), while the SWE-bench backend exposes a one-cell Codex/oracle wrapper plus reusable harness modules.

## Which Pipeline Do I Use?

Use `LLM-J/` if you have a normal GitHub Python repository and want to scrape historical PRs, select tasks, degrade the repo, run Codex, and score the results.

Use `swebench-agent-readiness/` if you want to reproduce paired clean-vs-degraded runs for supported SWE-bench Verified task IDs.

## Manual Commands

If `make` is unavailable, use the backend READMEs:

- `LLM-J/README.md`
- `swebench-agent-readiness/README.md`

The combined analysis can be rebuilt with:

```bash
cd swebench-agent-readiness
uv run python ../combined_analysis/scripts/build_combined_analysis.py
```

## Anonymous Submission Notes

This working copy is intended to be published from a fresh repository with anonymous commit metadata and no identifying remote URL. For Zenodo, use anonymous creator metadata (`anonymous`, `anonymous@anonymous.com`) and submit the fresh repository snapshot rather than a clone that preserves identifying commit history.
