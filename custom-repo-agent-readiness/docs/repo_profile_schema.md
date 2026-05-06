# Repo Profile Schema

## Purpose

Repo profiles define historical execution knowledge outside generic workflow code.

They keep repository-specific setup, test, and degradation knowledge in data files instead of spreading special cases through Stage 2, Stage 4, and Stage 5 code.

## Design Goals

- Declarative where possible.
- Easy to audit before live reruns.
- Narrow enough to avoid arbitrary per-repo scripts.
- Expressive enough to capture real historical environment differences.

## Schema Shape

```yaml
repo: encode/httpx
profile_version: 1

runtime:
  os: ubuntu-22.04
  arch: x86_64
  python: "3.11"
  package_manager: uv

environment:
  env_commit_strategy: base_or_override
  system_packages: []
  env_vars: {}
  pre_install: []
  install_commands:
    - uv pip install -e .
  install_fallbacks:
    - pip install -e .
  post_install: []
  dependency_pins: {}

test:
  command: pytest -q
  selection_mode: explicit_nodeids
  plugin_policy:
    mode: default
    explicit_plugins: []
  env_vars: {}

historical_quirks:
  known_break_windows: []
  notes: []

degradation:
  supported_conditions:
    - type_hints
    - naming
    - comments_docstrings
    - remove_tests
  test_support_globs: []

admission:
  pilot_probe_target: 3
  pilot_min_verified_tasks: 2
```

## Field Notes

### `runtime`

Captures environment-wide execution assumptions.

### `environment`

Captures installation and dependency setup details.

Current usage includes:
- install-time env vars for historical build/version quirks
- post-install test or optional-backend dependency surfaces
- repo-specific editable-install fallback behavior

### `test`

Captures test execution policy, including plugin behavior and required env vars.

Current usage includes:
- explicit plugin loading when pytest autoload is disabled
- container/host parity for probe and real pytest execution paths

### `historical_quirks`

Captures unusual historical compatibility notes without leaking them into generic code.

### `degradation`

Captures repo-specific degradation safety and file-preservation details.

### `admission`

Stores pilot-phase thresholds without hard-coding them in the workflow engine.

## Current Use

Repo profiles are used by host-backed probing, container probe generation, repo-admission checks, live materialization, and scoring commands.

The included custom-repo backend has profiles for the ten historical repositories in the final matrix:

- `copier-org__copier.json`
- `encode__httpx.json`
- `encode__starlette.json`
- `encode__uvicorn.json`
- `hynek__structlog.json`
- `jazzband__pip-tools.json`
- `marshmallow-code__marshmallow.json`
- `pallets__click.json`
- `pydantic__pydantic-settings.json`
- `python-attrs__cattrs.json`
