#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
temporary_root=$(mktemp -d)
trap 'rm -rf "${temporary_root}"' EXIT

mkdir -p \
    "${temporary_root}/safe" \
    "${temporary_root}/unsafe" \
    "${temporary_root}/unsafe-domain"
printf '%s\n' 'server_url=https://headscale.example.com' > "${temporary_root}/safe/config.txt"
printf '%s\n' 'image=registry.customer-production.io/team/private-app:v1' > \
    "${temporary_root}/unsafe/config.txt"
printf '%s\n' 'url=https://customer-production.io' > \
    "${temporary_root}/unsafe-domain/config.txt"

"${repository_root}/scripts/check-public-tree.sh" "${temporary_root}/safe"

if "${repository_root}/scripts/check-public-tree.sh" "${temporary_root}/unsafe" \
    > /dev/null 2>&1; then
    printf '%s\n' 'Expected the scanner to reject a private registry.' >&2
    exit 1
fi

if "${repository_root}/scripts/check-public-tree.sh" \
    "${temporary_root}/unsafe-domain" > /dev/null 2>&1; then
    printf '%s\n' 'Expected the scanner to reject an unknown domain.' >&2
    exit 1
fi
