#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "${repository_root}"

if [[ $# -ne 1 ]]; then
    printf 'Usage: %s X.Y.Z\n' "${0##*/}" >&2
    exit 2
fi

version=$1
if [[ ! ${version} =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    printf 'Version must use X.Y.Z: %s\n' "${version}" >&2
    exit 1
fi

notes=$(awk -v version="${version}" '
    $0 ~ "^## \\[" version "\\] - " { found = 1; next }
    found && /^## \[/ { exit }
    found { print }
' docs/changelog.md)

if [[ -z ${notes//[[:space:]]/} ]]; then
    printf 'No changelog section found for version %s.\n' "${version}" >&2
    exit 1
fi

printf '%s\n' "${notes}"
