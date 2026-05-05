# Scripts

These scripts rebuild the custom-repo final-analysis bundle from the committed final matrix and preserved local provenance artifacts.

Recommended submission rebuild from `LLM-J/`:

```bash
python final_rq_analysis/scripts/build_analysis_tables.py
python final_rq_analysis/scripts/build_figures.py
python -m py_compile final_rq_analysis/scripts/*.py
```

`enrich_rq2_metrics.py` refreshes process metrics from raw Codex logs. Those logs are intentionally not part of the anonymous repository, so that refresh step is for the private raw-artifact store only.

The scripts rebuild analysis outputs only. They do not collect new data, onboard repositories, or run new Codex tasks.
