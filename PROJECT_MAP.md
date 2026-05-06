# Project Map

This file explains what the major folders and data files are for.

## Entry Points

| Path | Purpose | Start here when... |
| --- | --- | --- |
| `README.md` | Main study narrative, results, and repository guide. | You just opened the repository. |
| `combined_analysis/REPORT.md` | Whole-study synthesis across both backends. | You want the main result and combined numbers. |
| `custom-repo-agent-readiness/final_analysis/REPORT.md` | Custom-repo backend report. | You want historical-PR methodology and custom-repo results. |
| `swebench-agent-readiness/final_analysis/REPORT.md` | SWE-bench backend report. | You want SWE-bench methodology and results. |
| `REPLICATION.md` | Rebuild and live-rerun guide. | You want to validate or rerun artifacts. |

## Result Outputs

| Path | What it contains | Rebuild source |
| --- | --- | --- |
| `combined_analysis/tables/` | Cross-backend paired-comparison summaries and process metrics. | Derived from both backend final-analysis exports. |
| `combined_analysis/figures/` | Presentation-ready combined figures. | `combined_analysis/scripts/build_combined_analysis.py`. |
| `combined_analysis/statistical_tests/` | Signed-rank tests and SWE-bench RQ2 correlation/effect-size analysis. | Included combined/SWE-bench derived matrices. |
| `custom-repo-agent-readiness/final_analysis/tables/` | Custom-repo exact result tables. | `custom-repo-agent-readiness/final_analysis/data/`. |
| `custom-repo-agent-readiness/final_analysis/figures/` | Custom-repo figures. | Custom-repo final-analysis scripts. |
| `swebench-agent-readiness/final_analysis/tables/` | SWE-bench exact result tables, validation summaries, and audit manifests. | SWE-bench `results/`, `archive/provenance/`, and final-analysis data. |
| `swebench-agent-readiness/final_analysis/figures/` | SWE-bench figures. | SWE-bench final-analysis scripts. |

## Source Data Included Here

| Path | Role |
| --- | --- |
| `custom-repo-agent-readiness/final_analysis/data/consolidated_matrix.csv` | Source-of-truth custom-repo final matrix. |
| `custom-repo-agent-readiness/final_analysis/data/enriched_matrix_with_process_metrics.csv` | Custom-repo matrix with recovered process metrics. |
| `swebench-agent-readiness/results/rq1_comparisons_2026-04-26.csv` | Source SWE-bench paired comparison export. |
| `swebench-agent-readiness/results/rq2_phase_metrics_2026-04-26.csv` | Source SWE-bench clean/degraded process export. |
| `combined_analysis/data/combined_paired_matrix.csv` | Shared cross-backend paired-comparison matrix. |

## Provenance And Pipeline Files

| Path | Role | Caveat |
| --- | --- | --- |
| `custom-repo-agent-readiness/candidates/` | Scraped historical PR candidate metadata. | Selection provenance, not final results. |
| `custom-repo-agent-readiness/results/` | Selected PR manifests and screening outputs. | Some deeper verification stores are excluded. |
| `custom-repo-agent-readiness/repo_profiles/` | Repo-specific historical execution profiles. | Needed for live reruns on supported repos. |
| `swebench-agent-readiness/src/profiles/` | SWE-bench task eligibility/profile JSON files. | Needed for supported live cells. |
| `swebench-agent-readiness/archive/provenance/` | Comparison/provenance files backing SWE-bench final analysis. | Historical path names are not current instructions. |
| `factory_ai_readiness_reports/` | Static readiness context reports. | Contextual evidence only; not an empirical head-to-head against this study. |

## Excluded Raw Files

This repository does not include raw Codex run directories, local clones, disposable worktrees, virtual environments, local Codex authentication state, or raw logs used only to refresh process metrics. These are excluded because they are large, machine-specific, or authentication-sensitive.

The reproducibility layer is the committed derived data, generated tables/figures, validation scripts, and live-rerun entrypoints.
