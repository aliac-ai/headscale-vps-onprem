#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "${repository_root}"

[[ -x scripts/smoke-test.sh ]] || {
    printf '%s\n' 'scripts/smoke-test.sh must exist and be executable.' >&2
    exit 1
}

rg --quiet 'preauthkeys create' scripts/smoke-test.sh
rg --quiet 'tag:vps-gateway' scripts/smoke-test.sh
rg --quiet 'tag:onprem-gateway' scripts/smoke-test.sh
rg --quiet 'headscale-data\.tar\.gz' scripts/smoke-test.sh
rg --quiet 'hsref-smoke-denied' scripts/smoke-test.sh
rg --quiet 'cleanup' scripts/smoke-test.sh
rg --quiet 'onprem-proxy\.smoke\.yaml' scripts/smoke-test.sh
rg --quiet -- '--force-recreate' scripts/smoke-test.sh
rg --quiet 'empty key sentinels' scripts/smoke-test.sh
rg --quiet 'verify_public_traefik_routes' scripts/smoke-test.sh
rg --quiet 'vps-proxy' scripts/smoke-test.sh
if rg --quiet --fixed-strings 'local max_attempts=${1:-30}' \
    scripts/smoke-test.sh; then
    printf '%s\n' 'Smoke wait helpers must not expose unused parameters.' >&2
    exit 1
fi
