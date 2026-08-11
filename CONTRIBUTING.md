# Contributing

Thank you for helping improve this reference implementation.

## Before Opening a Change

Open an issue for changes that affect architecture, public configuration, or
the supported deployment model. Security concerns must follow `SECURITY.md`.

Never include real domains, public IP addresses, cloud account IDs, private
container images, credentials, certificates, or deployment state.

## Development

1. Create a branch from `develop`.
2. Make the smallest change that addresses the issue.
3. Add or update validation for observable behavior.
4. Run `scripts/validate.sh` when it becomes available.
5. Update `docs/changelog.md` for user-visible changes.
6. Open a pull request describing the purpose, verification, and limitations.

Commits should be focused and use imperative summaries. Releases are prepared
by maintainers from the changelog and are not made from contributor branches.
