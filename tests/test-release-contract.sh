#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "${repository_root}"

required_files=(
    pyproject.toml
    scripts/check-release.sh
    scripts/release-notes.sh
    .github/workflows/release.yml
    .agents/skills/release-headscale-vps-onprem/SKILL.md
    .agents/skills/release-headscale-vps-onprem/scripts/preflight.sh
)

for required_file in "${required_files[@]}"; do
    [[ -f "${required_file}" ]] || {
        printf 'Required release file is missing: %s\n' "${required_file}" >&2
        exit 1
    }
done

[[ -x scripts/check-release.sh ]]
[[ -x scripts/release-notes.sh ]]
[[ -x .agents/skills/release-headscale-vps-onprem/scripts/preflight.sh ]]

project_version=$(sed -n 's/^version = "\([0-9]*\.[0-9]*\.[0-9]*\)"$/\1/p' \
    pyproject.toml)

# Release validation must follow project metadata across version changes.
scripts/check-release.sh "v${project_version}"
if scripts/check-release.sh v999.999.999 >/dev/null 2>&1; then
    printf '%s\n' 'A tag that differs from project metadata must fail.' >&2
    exit 1
fi

release_notes=$(scripts/release-notes.sh 0.1.0)
rg --quiet '^### Added$' <<<"${release_notes}"
rg --quiet 'Docker-backed local validation' <<<"${release_notes}"
rg --quiet '^## \[0\.1\.0\] - 2026-08-11$' docs/changelog.md

release_notes=$(scripts/release-notes.sh 0.1.1)
rg --quiet 'Structured bug and feature request forms' <<<"${release_notes}"

rg --quiet 'scripts/validate\.sh' .github/workflows/release.yml
rg --quiet --fixed-strings 'sudo apt-get install --yes ripgrep shellcheck' \
    .github/workflows/release.yml
rg --quiet 'scripts/check-release\.sh' .github/workflows/release.yml
rg --quiet 'scripts/release-notes\.sh' .github/workflows/release.yml
rg --quiet 'git cat-file -t' .github/workflows/release.yml
rg --quiet 'gh release create' .github/workflows/release.yml
rg --quiet 'release-headscale-vps-onprem' AGENTS.md
rg --quiet 'scripts/validate\.sh' \
    .agents/skills/release-headscale-vps-onprem/scripts/preflight.sh
rg --quiet 'scripts/release-notes\.sh' \
    .agents/skills/release-headscale-vps-onprem/scripts/preflight.sh
rg --quiet 'git archive' \
    .agents/skills/release-headscale-vps-onprem/scripts/preflight.sh
rg --quiet -- '--repair-tag' \
    .agents/skills/release-headscale-vps-onprem/scripts/preflight.sh

if rg --quiet 'authorized Aliac release procedure' AGENTS.md docs/releases.md; then
    printf '%s\n' 'Public releases must not depend on an internal procedure.' >&2
    exit 1
fi
