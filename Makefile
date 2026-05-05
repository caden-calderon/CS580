PYTHON ?= python

.PHONY: help setup llmj-check llmj-rebuild swebench-check swebench-rebuild combined-rebuild combined-stats all-check all-rebuild

help:
	@echo "Common targets:"
	@echo "  make setup             Install/update backend environments with uv"
	@echo "  make llmj-check        Run custom-repo backend tests and script compile checks"
	@echo "  make llmj-rebuild      Rebuild custom-repo final-analysis artifacts"
	@echo "  make swebench-check    Validate the SWE-bench backend exports, lint, and tests"
	@echo "  make swebench-rebuild  Rebuild SWE-bench final-analysis artifacts"
	@echo "  make combined-rebuild  Rebuild combined cross-backend analysis"
	@echo "  make combined-stats    Rebuild combined statistical-test outputs"
	@echo "  make all-check         Run both backend validation suites"
	@echo "  make all-rebuild       Rebuild both backends and the combined analysis"

setup:
	cd LLM-J && uv sync --extra dev
	cd swebench-agent-readiness && uv sync --extra dev

llmj-check:
	cd LLM-J && uv run --extra dev pytest
	cd LLM-J && uv run --extra dev python -m py_compile final_rq_analysis/scripts/*.py

llmj-rebuild:
	cd LLM-J && uv run python final_rq_analysis/scripts/build_analysis_tables.py
	cd LLM-J && uv run python final_rq_analysis/scripts/build_figures.py
	cd LLM-J && uv run python -m py_compile final_rq_analysis/scripts/*.py

swebench-check:
	cd swebench-agent-readiness && PYTHONPATH=. uv run python final_analysis/scripts/validate_exports.py
	cd swebench-agent-readiness && PYTHONPATH=. uv run --extra dev ruff check src tests final_analysis/scripts
	cd swebench-agent-readiness && PYTHONPATH=. uv run --extra dev pytest

swebench-rebuild:
	cd swebench-agent-readiness && PYTHONPATH=. uv run python final_analysis/scripts/build_analysis_tables.py
	cd swebench-agent-readiness && PYTHONPATH=. uv run python final_analysis/scripts/build_case_study_manifests.py
	cd swebench-agent-readiness && PYTHONPATH=. uv run python final_analysis/scripts/enrich_rq2_metrics.py
	cd swebench-agent-readiness && PYTHONPATH=. uv run python final_analysis/scripts/build_figures.py
	cd swebench-agent-readiness && PYTHONPATH=. uv run python final_analysis/scripts/organize_outputs.py
	cd swebench-agent-readiness && PYTHONPATH=. uv run python final_analysis/scripts/validate_exports.py

combined-rebuild:
	cd swebench-agent-readiness && uv run python ../combined_analysis/scripts/build_combined_analysis.py

combined-stats:
	cd swebench-agent-readiness && uv run python ../combined_analysis/statistical_tests/signed_rank/run_signed_rank_tests.py
	cd swebench-agent-readiness && uv run python ../combined_analysis/statistical_tests/rq2_correlation/run_rq2_correlation.py

all-check: llmj-check swebench-check

all-rebuild: llmj-rebuild swebench-rebuild combined-rebuild combined-stats
