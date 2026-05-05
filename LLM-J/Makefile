.PHONY: help check rebuild

help:
	@echo "Targets:"
	@echo "  make check    Run tests and script compile checks"
	@echo "  make rebuild  Rebuild final-analysis tables and figures"

check:
	uv run --extra dev pytest
	uv run --extra dev python -m py_compile final_rq_analysis/scripts/*.py

rebuild:
	uv run python final_rq_analysis/scripts/build_analysis_tables.py
	uv run python final_rq_analysis/scripts/build_figures.py
	uv run python -m py_compile final_rq_analysis/scripts/*.py
