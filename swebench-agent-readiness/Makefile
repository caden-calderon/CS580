INSTANCE ?=
CONDITION ?= naming
REP ?= 0
SKIP_AGENT ?= 0
OUTPUT_ROOT ?= .
RUN_CELL_FLAGS := --output-root "$(OUTPUT_ROOT)" $(if $(filter 1 true yes,$(SKIP_AGENT)),--skip-agent,)

.PHONY: help check rebuild run-cell require-instance

help:
	@echo "Targets:"
	@echo "  make check    Validate exports, lint, and tests"
	@echo "  make rebuild  Rebuild final-analysis tables, manifests, figures, and validation"
	@echo "  make run-cell INSTANCE=psf__requests-1142 CONDITION=naming REP=0"
	@echo "  make run-cell INSTANCE=psf__requests-1142 CONDITION=naming REP=0 SKIP_AGENT=1"
	@echo "  make run-cell INSTANCE=psf__requests-1142 CONDITION=naming REP=0 OUTPUT_ROOT=/tmp/smoke"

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

require-instance:
	@test -n "$(INSTANCE)" || (echo "Set INSTANCE, for example: make run-cell INSTANCE=psf__requests-1142 CONDITION=naming REP=0" && exit 1)

run-cell: require-instance
	PYTHONPATH=. uv run python scripts/run_codex_oracle_cell.py --instance-id "$(INSTANCE)" --condition "$(CONDITION)" --replication-index "$(REP)" $(RUN_CELL_FLAGS)
