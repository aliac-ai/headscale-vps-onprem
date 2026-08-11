#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "${repository_root}"

if [[ $# -ne 1 ]]; then
    printf 'Usage: %s vX.Y.Z\n' "${0##*/}" >&2
    exit 2
fi

tag=$1
if [[ ! ${tag} =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    printf 'Release tag must use vX.Y.Z: %s\n' "${tag}" >&2
    exit 1
fi

metadata_version=$(awk '
    /^\[tool\.headscale-vps-onprem\]$/ { in_section = 1; next }
    /^\[/ { in_section = 0 }
    in_section && /^version = "[0-9]+\.[0-9]+\.[0-9]+"$/ {
        value = $0
        sub(/^version = "/, "", value)
        sub(/"$/, "", value)
        print value
    }
' pyproject.toml)

if [[ -z ${metadata_version} ]]; then
    printf '%s\n' 'Project version is missing or invalid in pyproject.toml.' >&2
    exit 1
fi

if [[ ${tag} != "v${metadata_version}" ]]; then
    printf 'Tag %s does not match project version %s.\n' \
        "${tag}" "${metadata_version}" >&2
    exit 1
fi

printf '%s\n' "${metadata_version}"
