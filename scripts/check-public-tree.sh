#!/usr/bin/env bash

set -euo pipefail

scan_root=${1:-.}

if [[ ! -d "${scan_root}" ]]; then
    printf 'Scan root is not a directory: %s\n' "${scan_root}" >&2
    exit 2
fi

patterns=(
    '(tskey|hskey)-(auth|api)-[A-Za-z0-9_-]{10,}'
    '-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----'
)

failed=0
for pattern in "${patterns[@]}"; do
    matches=$(rg --files-with-matches --hidden \
        --glob '!.git/**' \
        --glob '!tests/test-public-tree.sh' \
        --regexp "${pattern}" "${scan_root}" || true)
    if [[ -n "${matches}" ]]; then
        printf '%s\n' 'Sensitive or private deployment data detected in:' >&2
        printf '%s\n' "${matches}" >&2
        failed=1
    fi
done

mapfile -t domains < <(
    rg --only-matching --no-filename --ignore-case --hidden \
        --glob '!.git/**' \
        --glob '!tests/test-public-tree.sh' \
        --regexp '([a-z0-9-]+\.)+(com|net|org|eu|io|dev|cloud|ai|gr)' \
        "${scan_root}" | tr '[:upper:]' '[:lower:]' | sort --unique
)

for domain in "${domains[@]}"; do
    case "${domain}" in
        aliac.eu | \
        apache.org | *.apache.org | \
        example.com | *.example.com | \
        example.net | *.example.net | \
        example.org | *.example.org | \
        ghcr.io | \
        github.com | *.github.com | \
        inkscape.org | *.inkscape.org | \
        letsencrypt.org | *.letsencrypt.org | \
        shields.io | *.shields.io | \
        tailscale.com | *.tailscale.com | \
        traefik.docker.net | \
        w3.org | *.w3.org)
            ;;
        *)
            printf 'Unknown domain detected: %s\n' "${domain}" >&2
            failed=1
            ;;
    esac
done

exit "${failed}"
