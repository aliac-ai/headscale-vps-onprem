# Repository Instructions

These rules apply to all work in this repository.

## Safety and Publication

- Never read, print, copy, summarize, or search the contents of a `.env` file.
- Never commit credentials, certificates, private deployment state, active
  organization identifiers, or private container references.
- Use only reserved example domains in tracked configuration and documentation.
- Do not create subagents unless the user explicitly requests them.
- Never use em dashes or emojis in generated repository content.
- Do not run `git commit` or `git push` unless the user explicitly requests
  publication or a release.

## Changes

- Read complete target files, relevant tests, callers, and configuration before
  editing.
- Make the smallest change that satisfies the requested behavior.
- Add a failing contract or regression test before changing behavior.
- Keep all container references pinned to a readable version and immutable
  manifest digest.
- Treat Docker socket access as privileged even when mounted read-only.

## Documentation

- Keep product documentation as flat Markdown files under `docs/`.
- Do not store internal planning documents in this public repository.
- Update `docs/changelog.md` for operator-visible changes.
- Keep examples generic and ensure instructions match tested configuration.
- Run Markdown lint and link checking through the repository validation gate.

## Verification

Run the complete local gate before claiming readiness:

```bash
scripts/validate.sh
```

Run the privileged disposable integration rehearsal on an otherwise idle Linux
Docker host when deployment behavior changes:

```bash
scripts/smoke-test.sh
```

Report exact passes, failures, skips, and environments not executed. A release
also requires clean-host public DNS and ACME testing, credential rotation, and
an independent public-history scan.

## Releases

- For every release request, read and follow
  `.agents/skills/release-headscale-vps-onprem/SKILL.md`.
- This repository skill overrides a generic release skill when their procedures
  differ.
- Do not create or push a release tag until the repository preflight passes on
  the exact clean candidate commit.
- Never use a missing `tox.ini` to skip `scripts/validate.sh`.
- If a tagged workflow fails, inspect the failure and obtain explicit approval
  before deleting or replacing the remote tag.
