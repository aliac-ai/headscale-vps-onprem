# Releases

The project uses Semantic Versioning. The version is stored in `pyproject.toml`,
and release notes are sourced from [the changelog](changelog.md).

## Tested Compatibility for 0.1.0

| Component | Tested version |
| --- | --- |
| Headscale | 0.29.1 |
| Tailscale container | 1.98.9 |
| Traefik | 3.7.1 |
| Traefik Whoami | 1.11.0 |
| Docker Engine | 29.2.0 |
| Docker Compose | 5.0.2 |

These are verified versions, not implied minimums or compatibility guarantees
for other combinations. Headscale's container deployment has different
operational tradeoffs from its recommended native packages. Upstream Headscale
does not officially support container deployment; the tested configuration in
this repository defines the maintained integration boundary.

## Maintainer Procedure

1. Confirm the release section in `docs/changelog.md` is complete and dated.
2. Confirm `pyproject.toml` and the intended annotated `vX.Y.Z` tag match.
3. Run the complete validation gate on a clean checkout.
4. Run `scripts/smoke-test.sh` on an otherwise idle Linux Docker host, then
   complete a separate clean-host deployment rehearsal.
5. Commit the dated changelog on `develop`, merge `develop` into `master`, and
   create an annotated `vX.Y.Z` tag on `master`.
6. Push `develop` and `master` before pushing the tag so GitHub registers the
   release workflow before its tag event arrives.
7. Confirm the tag workflow validates the snapshot and publishes checksums and
   changelog-derived notes.

Normal development work must not create commits, tags, pushes, or releases.
