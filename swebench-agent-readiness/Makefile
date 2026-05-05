.PHONY: help check rebuild

help:
	@echo "Targets:"
	@echo "  make check    Validate exports, lint, and tests"
	@echo "  make rebuild  Rebuild final-analysis tables, manifests, figures, and validation"

check:
	PYTHONPATH=. uv run python final_analysis/scripts/validate_exports.py
	PYTHONPATH=. uv run --extra dev ruff check src tests final_analysis/scripts
	PYTHONPATH=. uv run --extra dev pytest

rebuild:
	PYTHONPATH=. uv run python final_analysis/scripts/build_analysis_tables.py
	PYTHONPATH=. uv run python final_analysis/scripts/build_case_study_manifests.py
	PYTHONPATH=. uv run python final_analysis/scripts/enrich_rq2_metrics.py
	PYTHONPATH=. uv run python final_analysis/scripts/build_figures.py
	PYTHONPATH=. uv run python final_analysis/scripts/organize_outputs.py
	PYTHONPATH=. uv run python final_analysis/scripts/validate_exports.py
