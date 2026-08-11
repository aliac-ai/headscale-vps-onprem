#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "${repository_root}"

removed_term='off''ice'

if find . -path './.git' -prune -o -iname "*${removed_term}*" -print | \
    rg --quiet '.'; then
    printf 'Removed deployment naming remains in a path.\n' >&2
    exit 1
fi

if rg --quiet --hidden --glob '!.git/**' --ignore-case \
    "${removed_term}" .; then
    printf 'Removed deployment naming remains in repository content.\n' >&2
    exit 1
fi

if [[ -d docs/plans ]]; then
    printf '%s\n' 'docs/plans must not be included in the public repository.' >&2
    exit 1
fi
