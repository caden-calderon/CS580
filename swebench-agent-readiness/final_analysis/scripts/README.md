# Scripts

These scripts rebuild and validate the final-analysis bundle from the source exports in `../../results/` and archived comparison packets in `../../archive/provenance/`.

Recommended order from the repository root:

```bash
PYTHONPATH=. uv run python final_analysis/scripts/build_analysis_tables.py
PYTHONPATH=. uv run python final_analysis/scripts/build_case_study_manifests.py
PYTHONPATH=. uv run python final_analysis/scripts/enrich_rq2_metrics.py
PYTHONPATH=. uv run python final_analysis/scripts/build_figures.py
PYTHONPATH=. uv run python final_analysis/scripts/organize_outputs.py
PYTHONPATH=. uv run python final_analysis/scripts/validate_exports.py
```

`build_manual_audit.py` checks raw agent logs under `runs/`. Those logs are intentionally not part of the anonymous repository, so that script is for the private raw-artifact store only.

The scripts are analysis-only. They do not run new Codex or SWE-bench experiment cells.
