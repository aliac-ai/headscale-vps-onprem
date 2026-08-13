---
name: release-headscale-vps-onprem
description: Use when preparing, cutting, repairing, or verifying a release of the headscale-vps-onprem repository.
---

# Release headscale-vps-onprem

## Principle

Prove the exact candidate snapshot can validate, produce notes, and build an
archive before creating or pushing a tag.

## Procedure

1. Work on `develop`. Complete the `X.Y.Z - Unreleased` changelog section and
   set the same version in `pyproject.toml`.
2. Commit the release candidate. The preflight rejects a dirty tree.
3. Run `.agents/skills/release-headscale-vps-onprem/scripts/preflight.sh`.
   Never skip or weaken this gate.
4. Read and invoke the current `aliac-release` skill. Confirm its `--check`
   plan matches the preflight version before running its release script.
5. Monitor both release and validation workflows for the new tag.
6. Compare `gh release view vX.Y.Z --json body --jq .body` with
   `scripts/release-notes.sh X.Y.Z`. Confirm the archive and `SHA256SUMS` assets
   exist.

## Failure rules

- Stop on any local or CI failure. Inspect the failing step before changing
  code or release state.
- Do not publish manually when the workflow fails.
- Do not move or delete a pushed tag without explicit user approval.
- After a repair, rerun the complete preflight on the exact replacement tag
  candidate with `preflight.sh --repair-tag vX.Y.Z` from clean `master`. Use
  this mode only after the user explicitly approves replacing the pushed tag.
- Never treat a missing `tox.ini` as evidence that this repository has no
  tests. `scripts/validate.sh` is the release gate.

## Completion evidence

Report the version, tag commit, branch commits, preflight result, GitHub Actions
run URL and conclusion, release URL, published assets, skipped environments,
and any tag replacement.
