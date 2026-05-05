PYTHON ?= python

REPO ?=
REPO_SHORT ?= $(notdir $(REPO))
JUDGE_PROVIDER ?= claude-code
AGENT ?= codex-cli
REPLICATIONS ?= 3
MAX_PRS ?= 300
AGENT_TIMEOUT ?= 1800
INSTANCE ?=
CONDITION ?= naming
REP ?= 0
OUTPUT_ROOT ?= .

.PHONY: help setup llmj-check llmj-rebuild llmj-plan llmj-live swebench-check swebench-rebuild swebench-live swebench-dry combined-rebuild combined-stats all-check all-rebuild

help:
	@echo "Common targets:"
	@echo "  make setup             Install/update backend environments with uv"
	@echo "  make llmj-check        Run custom-repo backend tests and script compile checks"
	@echo "  make llmj-rebuild      Rebuild custom-repo final-analysis artifacts"
	@echo "  make llmj-plan REPO=owner/name"
	@echo "  make llmj-live REPO=owner/name AGENT=codex-cli REPLICATIONS=3"
	@echo "  make swebench-check    Validate the SWE-bench backend exports, lint, and tests"
	@echo "  make swebench-rebuild  Rebuild SWE-bench final-analysis artifacts"
	@echo "  make swebench-live INSTANCE=psf__requests-1142 CONDITION=naming REP=0"
	@echo "  make swebench-dry INSTANCE=psf__requests-1142 CONDITION=naming REP=0"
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

llmj-plan:
	cd LLM-J && $(MAKE) live-plan REPO="$(REPO)" REPO_SHORT="$(REPO_SHORT)" JUDGE_PROVIDER="$(JUDGE_PROVIDER)" AGENT="$(AGENT)" REPLICATIONS="$(REPLICATIONS)" MAX_PRS="$(MAX_PRS)"

llmj-live:
	cd LLM-J && $(MAKE) live-pipeline REPO="$(REPO)" REPO_SHORT="$(REPO_SHORT)" JUDGE_PROVIDER="$(JUDGE_PROVIDER)" AGENT="$(AGENT)" REPLICATIONS="$(REPLICATIONS)" MAX_PRS="$(MAX_PRS)" AGENT_TIMEOUT="$(AGENT_TIMEOUT)"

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

swebench-live:
	cd swebench-agent-readiness && $(MAKE) run-cell INSTANCE="$(INSTANCE)" CONDITION="$(CONDITION)" REP="$(REP)" OUTPUT_ROOT="$(OUTPUT_ROOT)"

swebench-dry:
	cd swebench-agent-readiness && $(MAKE) run-cell INSTANCE="$(INSTANCE)" CONDITION="$(CONDITION)" REP="$(REP)" OUTPUT_ROOT="$(OUTPUT_ROOT)" SKIP_AGENT=1

combined-rebuild:
	cd swebench-agent-readiness && uv run python ../combined_analysis/scripts/build_combined_analysis.py

combined-stats:
	cd swebench-agent-readiness && uv run python ../combined_analysis/statistical_tests/signed_rank/run_signed_rank_tests.py
	cd swebench-agent-readiness && uv run python ../combined_analysis/statistical_tests/rq2_correlation/run_rq2_correlation.py

all-check: llmj-check swebench-check

all-rebuild: llmj-rebuild swebench-rebuild combined-rebuild combined-stats
