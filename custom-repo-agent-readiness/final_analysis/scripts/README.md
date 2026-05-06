# Scripts

These scripts rebuild the custom-repo final analysis from the committed final matrix and preserved local provenance files.

Recommended rebuild from `custom-repo-agent-readiness/`:

```bash
uv run python final_analysis/scripts/build_analysis_tables.py
uv run python final_analysis/scripts/build_figures.py
uv run python -m py_compile final_analysis/scripts/*.py
```

`enrich_rq2_metrics.py` refreshes process metrics from raw Codex logs. Those logs are not included here, so that refresh step is for the raw run store only.

The scripts rebuild analysis outputs only. They do not collect new data, onboard repositories, or run new Codex tasks.
