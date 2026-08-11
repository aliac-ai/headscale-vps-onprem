#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "${repository_root}"

required_files=(
    vps-proxy/compose.yaml
    vps-proxy/.env.example
    headscale-server/compose.yaml
    headscale-server/.env.example
    headscale-server/config/config.yaml
    headscale-server/config/policy.hujson
    onprem-proxy/compose.yaml
    onprem-proxy/.env.example
    onprem-proxy/traefik.yaml
    onprem-services/compose.yaml
    onprem-services/.env.example
)

for required_file in "${required_files[@]}"; do
    [[ -f "${required_file}" ]] || {
        printf 'Required deployment file is missing: %s\n' "${required_file}" >&2
        exit 1
    }
done

mapfile -t compose_images < <(
    sed -n 's/^[[:space:]]*image:[[:space:]]*//p' \
        vps-proxy/compose.yaml \
        headscale-server/compose.yaml \
        onprem-proxy/compose.yaml \
        onprem-services/compose.yaml
)

[[ ${#compose_images[@]} -eq 6 ]]
for compose_image in "${compose_images[@]}"; do
    if [[ ! ${compose_image} =~ :[^@[:space:]]+@sha256:[0-9a-f]{64}$ ]]; then
        printf 'Container image is not pinned by digest: %s\n' \
            "${compose_image}" >&2
        exit 1
    fi
done

rg --quiet -- '- 80:80' vps-proxy/compose.yaml
rg --quiet -- '- 443:443' vps-proxy/compose.yaml
rg --quiet 'traefik:v3\.7\.1@sha256:' vps-proxy/compose.yaml
rg --quiet 'headscale/headscale:0\.29\.1@sha256:' headscale-server/compose.yaml
rg --quiet 'tailscale/tailscale:v1\.98\.9@sha256:' vps-proxy/compose.yaml
rg --quiet 'tailscale/tailscale:v1\.98\.9@sha256:' onprem-proxy/compose.yaml
[[ $(rg --count 'TS_AUTH_ONCE: "true"' \
    vps-proxy/compose.yaml onprem-proxy/compose.yaml) == *:* ]]
rg --quiet 'traefik:v3\.7\.1@sha256:' onprem-proxy/compose.yaml
rg --quiet 'traefik/whoami:v1\.11\.0@sha256:' onprem-services/compose.yaml
rg --quiet 'tag:vps-gateway' headscale-server/config/policy.hujson
rg --quiet 'tag:onprem-gateway' headscale-server/config/policy.hujson
rg --quiet 'empty mode-0600 sentinel' docs/deployment.md
rg --quiet 'certificatesresolvers\.letsencrypt\.acme\.httpchallenge\.entrypoint=web' \
    vps-proxy/compose.yaml
rg --quiet 'traefik\.http\.routers\.public-headscale\.rule' \
    headscale-server/compose.yaml
rg --quiet 'loadbalancer\.server\.port: "8080"' headscale-server/compose.yaml
rg --quiet 'traefik\.http\.routers\.public-demo\.rule' vps-proxy/compose.yaml
rg --quiet 'loadbalancer\.server\.url: http://onprem-gateway:80' \
    vps-proxy/compose.yaml
rg --quiet 'ACME_EMAIL' vps-proxy/.env.example
rg --quiet 'ACME_CA_SERVER' vps-proxy/.env.example
rg --quiet 'HEADSCALE_HOSTNAME' headscale-server/.env.example
rg --quiet 'DEMO_HOSTNAME' vps-proxy/.env.example

if rg --quiet 'insecureSkipVerify:\s*true' onprem-proxy/traefik.yaml; then
    printf '%s\n' 'Traefik TLS verification must not be disabled.' >&2
    exit 1
fi
