# Repo Profiles

This directory is reserved for repo-specific historical execution profiles.

Profiles are intended to capture repo-owned execution knowledge outside generic
workflow code, such as:

- Python version
- package manager choice
- install commands
- dependency pins
- test command
- plugin policy
- env vars
- known historical quirks

Compatibility rule:
- profile changes should preserve existing live-rerun behavior unless a profile version or command contract changes explicitly

Current file format:
- JSON

Expected file naming:
- `owner__repo.json`

Example:
- `encode__httpx.json`
