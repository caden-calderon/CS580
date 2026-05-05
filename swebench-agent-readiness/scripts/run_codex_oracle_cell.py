"""Run one clean-vs-degraded SWE-bench Codex oracle cell.

This script is a thin public wrapper around the reusable harness modules. It is
intended for replication runs, not for hiding the backend complexity behind a
false universal interface.
"""

from __future__ import annotations

import argparse
import json
import subprocess
from pathlib import Path

from swebench.harness.test_spec.test_spec import make_test_spec

from src.analysis.oracle_packet import (
    build_oracle_comparison_artifact,
    write_oracle_comparison_artifact,
)
from src.filters.eligibility import CONDITIONS, load_task_eligibility
from src.harness.codex_exec import CodexExecSpec, run_codex_exec, write_codex_exec_spec
from src.harness.codex_metrics import parse_codex_agent_metrics
from src.harness.materialize import materialize_pilot_run
from src.harness.oracle_replay import replay_oracle, write_oracle_replay_result
from src.harness.pilot_run import build_pilot_run_spec, write_pilot_run_spec
from src.harness.python_env import prepare_workspace_env
from src.substrate.swebench_verified import TaskSnapshot, fetch_task_snapshot


ROOT = Path(__file__).resolve().parents[1]
VENV_NAME = ".pilot-venv-py39"


def _changed_files(workspace_dir: Path) -> list[str]:
    completed = subprocess.run(
        ["git", "-c", "core.fileMode=false", "diff", "--name-only"],
        cwd=workspace_dir,
        check=True,
        capture_output=True,
        text=True,
    )
    return [line.strip() for line in completed.stdout.splitlines() if line.strip()]


def _load_snapshot(path: Path) -> TaskSnapshot:
    payload = json.loads(path.read_text(encoding="utf-8"))
    return TaskSnapshot(**payload)


def _write_json(path: Path, payload: dict[str, object]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, indent=2), encoding="utf-8")


def _exec_spec(plan) -> CodexExecSpec:
    return CodexExecSpec(
        condition=plan.condition,
        workspace_dir=plan.workspace_dir,
        prompt_path=plan.prompt_path,
        stdout_log_path=plan.logs_dir / "agent_stdout.jsonl",
        stderr_log_path=plan.logs_dir / "agent_stderr.log",
        output_last_message_path=plan.logs_dir / "last_message.md",
        env_bin_dir=plan.workspace_dir / VENV_NAME / "bin",
    )


def run_cell(
    *,
    instance_id: str,
    condition: str,
    replication_index: int,
    output_root: Path,
    source_clone: Path | None,
    snapshot_path: Path | None,
    skip_agent: bool,
) -> Path:
    profile_path = ROOT / "src" / "profiles" / f"{instance_id}_eligibility.json"
    eligibility = load_task_eligibility(profile_path)
    snapshot = _load_snapshot(snapshot_path) if snapshot_path else fetch_task_snapshot(instance_id)
    run_spec = build_pilot_run_spec(
        output_root=output_root,
        eligibility=eligibility,
        eligibility_path=profile_path,
        chosen_condition=condition,
        replication_index=replication_index,
    )
    prefix = f"{instance_id.replace('__', '_')}_{condition}_rep_{replication_index}"
    artifacts_dir = output_root / "reproduction_artifacts"
    write_pilot_run_spec(run_spec, artifacts_dir / f"{prefix}_run_spec.json")
    materialize_pilot_run(
        snapshot=snapshot,
        run_spec=run_spec,
        output_path=artifacts_dir / f"{prefix}_materialization.json",
        source_clone_dir=source_clone,
    )

    test_spec = make_test_spec(snapshot.to_swebench_instance(), namespace=None)
    for label, plan in (("clean", run_spec.clean), (condition, run_spec.degraded)):
        prepare_workspace_env(
            workspace_dir=plan.workspace_dir,
            test_spec=test_spec,
            output_path=artifacts_dir / f"{prefix}_{label}_workspace_env_py39.json",
            venv_name=VENV_NAME,
        )
        spec = _exec_spec(plan)
        write_codex_exec_spec(spec, artifacts_dir / f"{prefix}_{label}_codex_exec_spec.json")
        if skip_agent:
            continue
        completed = run_codex_exec(spec)
        _write_json(
            artifacts_dir / f"{prefix}_{label}_codex_exit.json",
            {
                "returncode": completed.returncode,
                "stdout_log_path": str(spec.stdout_log_path),
                "stderr_log_path": str(spec.stderr_log_path),
                "last_message_path": str(spec.output_last_message_path),
            },
        )

    if skip_agent:
        return artifacts_dir / f"{prefix}_run_spec.json"

    relevant_files = set(snapshot.source_files + snapshot.test_files)
    clean_metrics = parse_codex_agent_metrics(
        stdout_log_path=run_spec.clean.logs_dir / "agent_stdout.jsonl",
        workspace_dir=run_spec.clean.workspace_dir,
        relevant_files=relevant_files,
    )
    degraded_metrics = parse_codex_agent_metrics(
        stdout_log_path=run_spec.degraded.logs_dir / "agent_stdout.jsonl",
        workspace_dir=run_spec.degraded.workspace_dir,
        relevant_files=relevant_files,
    )
    clean_result = replay_oracle(
        plan=run_spec.clean,
        snapshot=snapshot,
        test_spec=test_spec,
        changed_files=_changed_files(run_spec.clean.workspace_dir),
    )
    degraded_result = replay_oracle(
        plan=run_spec.degraded,
        snapshot=snapshot,
        test_spec=test_spec,
        changed_files=_changed_files(run_spec.degraded.workspace_dir),
    )
    write_oracle_replay_result(clean_result, run_spec.clean.result_path)
    write_oracle_replay_result(degraded_result, run_spec.degraded.result_path)

    artifact = build_oracle_comparison_artifact(
        run_spec=run_spec,
        clean=clean_result,
        degraded=degraded_result,
        clean_metrics=clean_metrics,
        degraded_metrics=degraded_metrics,
        notes=["Replication run produced by scripts/run_codex_oracle_cell.py."],
    )
    output_json = artifacts_dir / f"{prefix}_oracle_comparison.json"
    output_md = artifacts_dir / f"{prefix}_oracle_comparison.md"
    write_oracle_comparison_artifact(artifact, output_json, output_md)
    return output_json


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--instance-id", required=True)
    parser.add_argument("--condition", required=True, choices=sorted(CONDITIONS))
    parser.add_argument("--replication-index", type=int, default=0)
    parser.add_argument("--output-root", type=Path, default=ROOT)
    parser.add_argument("--source-clone", type=Path, default=None)
    parser.add_argument("--snapshot-path", type=Path, default=None)
    parser.add_argument("--skip-agent", action="store_true", default=False)
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    output = run_cell(
        instance_id=args.instance_id,
        condition=args.condition,
        replication_index=args.replication_index,
        output_root=args.output_root,
        source_clone=args.source_clone,
        snapshot_path=args.snapshot_path,
        skip_agent=args.skip_agent,
    )
    print(output)


if __name__ == "__main__":
    main()
