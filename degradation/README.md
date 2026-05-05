# Shared Degradation Helpers

This folder is intentionally retained. Some LLM-J tests and historical pipeline modules import these root-level degradation helpers directly.

The newer SWE-bench backend keeps its own package-local transformations under `swebench-agent-readiness/src/degradation/`, but this root folder remains part of the custom-repo compatibility surface.
