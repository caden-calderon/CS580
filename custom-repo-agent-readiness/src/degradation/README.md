# Custom-Repo Degradation Helpers

These helpers are used by the custom-repo backend's Stage 4 materialization path.

- `comments_docstrings.py`: strips comments/docstrings from selected Python files.
- `type_hint.py`: strips type annotations conservatively with LibCST.
- `naming_conventions.py`: performs naming degradation and dry-run symbol audits.
- `naming_audit.py`: CLI wrapper for repository-level naming readiness reports.
- `repo_readiness.py`: CLI wrapper for repository-level degradation readiness reports.
- `test_suite.py`: visible-test removal helper retained for historical compatibility.

The SWE-bench backend owns its separate transformations under
`swebench-agent-readiness/src/degradation/`.
