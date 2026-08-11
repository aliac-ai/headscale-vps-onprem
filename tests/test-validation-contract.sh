#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "${repository_root}"

[[ -x scripts/validate.sh ]] || {
    printf '%s\n' 'scripts/validate.sh must exist and be executable.' >&2
    exit 1
}

[[ -f .github/workflows/validate.yml ]] || {
    printf '%s\n' 'The validation workflow is missing.' >&2
    exit 1
}

rg --quiet 'scripts/validate\.sh' .github/workflows/validate.yml
rg --quiet --fixed-strings 'sudo apt-get install --yes ripgrep shellcheck' \
    .github/workflows/validate.yml
rg --quiet 'test-deployment-contract\.sh' scripts/validate.sh
rg --quiet 'test-readme-contract\.sh' scripts/validate.sh
rg --quiet 'test-neutral-naming\.sh' scripts/validate.sh
rg --quiet 'docker compose' scripts/validate.sh
rg --quiet 'headscale/headscale:0\.29\.1' scripts/validate.sh
rg --quiet 'markdownlint' scripts/validate.sh
rg --quiet 'lychee' scripts/validate.sh
rg --quiet 'gitleaks/gitleaks:v8\.27\.2' scripts/validate.sh
rg --quiet 'actionlint' scripts/validate.sh
rg --quiet 'git rev-parse --verify HEAD' scripts/validate.sh
rg --quiet 'docker image inspect' scripts/validate.sh
rg --quiet 'Starting provider aggregator' scripts/validate.sh
rg --quiet --fixed-strings '124|137)' scripts/validate.sh
