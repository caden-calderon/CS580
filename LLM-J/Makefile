REPO ?=
REPO_SHORT ?= $(notdir $(REPO))
JUDGE_PROVIDER ?= claude-code
AGENT ?= codex-cli
REPLICATIONS ?= 3
MAX_PRS ?= 300
AGENT_TIMEOUT ?= 1800

.PHONY: help check rebuild require-repo live-plan live-pipeline

help:
	@echo "Targets:"
	@echo "  make check    Run tests and script compile checks"
	@echo "  make rebuild  Rebuild final-analysis tables and figures"
	@echo "  make live-plan REPO=owner/name"
	@echo "  make live-pipeline REPO=owner/name AGENT=codex-cli REPLICATIONS=3"

check:
	uv run --extra dev pytest
	uv run --extra dev python -m py_compile final_rq_analysis/scripts/*.py

rebuild:
	uv run python final_rq_analysis/scripts/build_analysis_tables.py
	uv run python final_rq_analysis/scripts/build_figures.py
	uv run python -m py_compile final_rq_analysis/scripts/*.py

require-repo:
	@test -n "$(REPO)" || (echo "Set REPO, for example: make live-pipeline REPO=psf/requests AGENT=codex-cli REPLICATIONS=3" && exit 1)

live-plan: require-repo
	uv run python -m src.cli scrape --repo "$(REPO)" --output-dir candidates --max-prs "$(MAX_PRS)"
	uv run python -m src.cli evaluate --input-dir candidates --output-dir results --repo "$(REPO_SHORT)" --provider "$(JUDGE_PROVIDER)"
	uv run python -m src.cli deep-evaluate --candidates-dir candidates --results-dir results --output-dir deep_results --clones-dir clones --repo "$(REPO_SHORT)"
	uv run python -m src.cli audit-repo --repo "$(REPO)" --clones-dir clones --output-dir audit_results
	uv run python -m src.cli audit-naming --repo "$(REPO)" --clones-dir clones --output-dir audit_results --live
	uv run python -m src.cli probe-stage2 --repo "$(REPO)" --profiles-dir repo_profiles --clones-dir clones --output-dir probe_results/host_stage2_compare
	uv run python -m src.cli build-packet --repo "$(REPO)" --results-dir results --deep-results-dir deep_results --readiness-dir audit_results --output-dir packets
	uv run python -m src.cli build-run-plan --repo "$(REPO)" --deep-results-dir deep_results --packet-dir packets --candidates-dir candidates --output-dir run_plans --agent "$(AGENT)" --replications "$(REPLICATIONS)"

live-pipeline: live-plan
	uv run python -m src.cli materialize-runs --repo "$(REPO)" --run-plan-dir run_plans --clones-dir clones --output-dir .
	uv run python -m src.cli execute-runs --repo "$(REPO)" --run-plan-dir run_plans --clones-dir clones --output-dir . --agent "$(AGENT)" --agent-timeout-seconds "$(AGENT_TIMEOUT)"
	uv run python -m src.cli parse-runs --repo "$(REPO)" --execution-dir .
	uv run python -m src.cli analyze-runs --repo "$(REPO)" --stage6-dir .
