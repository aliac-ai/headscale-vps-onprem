#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "${repository_root}"

require_command() {
    local command_name=$1
    local installation_hint=$2

    if ! command -v "${command_name}" >/dev/null 2>&1; then
        printf 'Missing required command: %s. %s\n' \
            "${command_name}" "${installation_hint}" >&2
        exit 2
    fi
}

run_check() {
    local description=$1
    shift

    printf 'Checking %s...\n' "${description}"
    "$@"
}

render_compose_project() {
    local project_directory=$1

    docker compose \
        --project-directory "${project_directory}" \
        --env-file "${project_directory}/.env.example" \
        --file "${project_directory}/compose.yaml" \
        config --quiet
}

validate_traefik_configuration() {
    local output
    local status
    local traefik_image

    traefik_image=traefik:v3.7.1@sha256:6b9cbca6fac42ab0075f5437d8dc1685cfd188626d8d515839ea94f8b6271c42
    if ! docker image inspect "${traefik_image}" >/dev/null 2>&1; then
        docker pull --quiet "${traefik_image}" >/dev/null
    fi

    set +e
    output=$(timeout --signal=TERM --kill-after=2s 3s \
        docker run --rm \
        --volume \
        "${repository_root}/onprem-proxy/traefik.yaml:/etc/traefik/traefik.yaml:ro" \
        --volume /var/run/docker.sock:/var/run/docker.sock:ro \
        "${traefik_image}" \
        --configFile=/etc/traefik/traefik.yaml \
        --checkNewVersion=false \
        --global.sendAnonymousUsage=false 2>&1)
    status=$?
    set -e

    case ${status} in
        124|137)
            if rg --quiet '"version":"3\.7\.1"' <<<"${output}" && \
                rg --quiet 'Starting provider aggregator' <<<"${output}"; then
                return 0
            fi
            ;;
    esac

    printf '%s\n' "${output}" >&2
    printf 'Traefik exited unexpectedly with status %s.\n' "${status}" >&2
    return 1
}

require_command docker 'Install Docker Engine with the Compose plugin.'
require_command actionlint 'Install actionlint v1.7.12 or a compatible newer release.'
require_command git 'Install Git from your system package manager.'
require_command lychee 'Install lychee v0.24.2 or a compatible newer release.'
require_command markdownlint 'Install markdownlint-cli with npm.'
require_command rg 'Install ripgrep from your system package manager.'
require_command sha256sum 'Install GNU coreutils from your system package manager.'
require_command shellcheck 'Install ShellCheck from your system package manager.'
require_command timeout 'Install GNU coreutils from your system package manager.'

mapfile -d '' shell_files < <(find scripts tests -type f -name '*.sh' -print0 | sort -z)
mapfile -d '' markdown_files < <(
    find . -type f -name '*.md' -not -path './.git/*' -print0 | sort -z
)

run_check 'shell syntax' bash -n "${shell_files[@]}"
run_check 'shell quality' shellcheck "${shell_files[@]}"
run_check 'GitHub Actions workflows' actionlint .github/workflows/*.yml
run_check 'Markdown style' markdownlint "${markdown_files[@]}"
run_check 'Markdown links' lychee --no-progress "${markdown_files[@]}"

run_check 'brand assets' tests/test-brand-assets.sh
run_check 'README presentation' tests/test-readme-contract.sh
run_check 'public tree safety' tests/test-public-tree.sh
run_check 'neutral repository naming' tests/test-neutral-naming.sh
run_check 'credential patterns' docker run --rm \
    --volume "${repository_root}:/repo:ro" \
    ghcr.io/gitleaks/gitleaks:v8.27.2@sha256:ebfeb6fd4f2c37fa371d3731ebfa662fdf80f93cd37d3b4771bb82263edff8d0 \
    detect --no-banner --no-git --redact --source=/repo
history_scan_ran=false
if git rev-parse --verify HEAD >/dev/null 2>&1; then
    run_check 'Git history credentials' docker run --rm \
        --volume "${repository_root}:/repo:ro" \
        ghcr.io/gitleaks/gitleaks:v8.27.2@sha256:ebfeb6fd4f2c37fa371d3731ebfa662fdf80f93cd37d3b4771bb82263edff8d0 \
        detect --no-banner --redact --source=/repo
    history_scan_ran=true
else
    printf '%s\n' \
        'Skipping Git history credentials: repository has no commits.'
fi
run_check 'deployment contract' tests/test-deployment-contract.sh
run_check 'validation contract' tests/test-validation-contract.sh
run_check 'release contract' tests/test-release-contract.sh
run_check 'community standards contract' tests/test-community-standards.sh
run_check 'smoke test contract' tests/test-smoke-test-contract.sh

for compose_project in \
    vps-proxy \
    headscale-server \
    onprem-proxy \
    onprem-services; do
    run_check "${compose_project} Compose rendering" \
        render_compose_project "${compose_project}"
done

validation_root=$(mktemp -d \
    "${TMPDIR:-/tmp}/headscale-vps-onprem-validation.XXXXXX")
cleanup() {
    rm -rf -- "${validation_root}"
}
trap cleanup EXIT
mkdir -p "${validation_root}/headscale-data" "${validation_root}/headscale-run"

headscale_container=(
    docker run --rm
    --env HEADSCALE_SERVER_URL=https://headscale.example.com
    --env HEADSCALE_DNS_BASE_DOMAIN=tailnet.example.net
    --volume "${repository_root}/headscale-server/config:/etc/headscale:ro"
    --volume "${validation_root}/headscale-data:/var/lib/headscale"
    --volume "${validation_root}/headscale-run:/var/run/headscale"
    headscale/headscale:0.29.1@sha256:8453e47ea6bf69cd2c550d230ad23f4cf9d0e7daa31c652da3cbb88dca059c62
)

run_check 'Headscale configuration' "${headscale_container[@]}" configtest
run_check 'Headscale policy' "${headscale_container[@]}" \
    policy check \
    --force \
    --bypass-grpc-and-access-database-directly \
    --file /etc/headscale/policy.hujson

run_check 'Traefik configuration' validate_traefik_configuration

if [[ ${history_scan_ran} == true ]]; then
    printf '%s\n' 'Validation completed: 23 checks passed, 0 skipped.'
else
    printf '%s\n' \
        'Validation completed: 22 checks passed, 1 skipped (no Git history).'
fi
