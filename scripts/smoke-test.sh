#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "${repository_root}"

public_network=hsref_smoke_public
service_network=hsref_smoke_service
headscale_project=hsref-smoke-headscale
restore_project=hsref-smoke-restore
vps_project=hsref-smoke-vps
onprem_project=hsref-smoke-onprem
services_project=hsref-smoke-services
denied_container=hsref-smoke-denied
vps_key=vps-proxy/secrets/auth-key.smoke
onprem_key=onprem-proxy/secrets/auth-key.smoke
backup_root=
cleanup_complete=false

headscale_compose() {
    HEADSCALE_SERVER_URL=http://headscale:8080 \
        HEADSCALE_HOSTNAME=headscale.example.com \
        HEADSCALE_DNS_BASE_DOMAIN=smoke.example.net \
        VPS_PROXY_NETWORK="${public_network}" \
        docker compose \
        --project-name "${headscale_project}" \
        --project-directory headscale-server "$@"
}

restore_compose() {
    HEADSCALE_SERVER_URL=http://headscale:8080 \
        HEADSCALE_HOSTNAME=headscale.example.com \
        HEADSCALE_DNS_BASE_DOMAIN=smoke.example.net \
        VPS_PROXY_NETWORK="${public_network}" \
        docker compose \
        --project-name "${restore_project}" \
        --project-directory headscale-server "$@"
}

vps_compose() {
    HEADSCALE_URL=http://headscale:8080 \
        DEMO_HOSTNAME=demo.example.com \
        ACME_EMAIL=operator@example.com \
        ACME_CA_SERVER=http://127.0.0.1:65535/directory \
        VPS_HOSTNAME=vps-gateway \
        VPS_PROXY_NETWORK="${public_network}" \
        TS_AUTHKEY_FILE=./secrets/auth-key.smoke \
        docker compose \
        --project-name "${vps_project}" \
        --project-directory vps-proxy \
        --file vps-proxy/compose.yaml "$@"
}

onprem_compose() {
    HEADSCALE_URL=http://headscale:8080 \
        ONPREM_HOSTNAME=onprem-gateway \
        SERVICE_PROXY_NETWORK="${service_network}" \
        TS_AUTHKEY_FILE=./secrets/auth-key.smoke \
        SMOKE_CONTROL_NETWORK="${public_network}" \
        docker compose \
        --project-name "${onprem_project}" \
        --project-directory onprem-proxy \
        --file onprem-proxy/compose.yaml \
        --file tests/fixtures/onprem-proxy.smoke.yaml "$@"
}

services_compose() {
    DEMO_HOSTNAME=demo.example.com \
        SERVICE_PROXY_NETWORK="${service_network}" \
        docker compose \
        --project-name "${services_project}" \
        --project-directory onprem-services "$@"
}

remove_volume_if_present() {
    local volume_name=$1

    if docker volume inspect "${volume_name}" >/dev/null 2>&1; then
        docker volume rm "${volume_name}" >/dev/null
    fi
}

remove_network_if_present() {
    local network_name=$1

    if docker network inspect "${network_name}" >/dev/null 2>&1; then
        docker network rm "${network_name}" >/dev/null
    fi
}

cleanup() {
    local volume_name

    if [[ ${cleanup_complete} == true ]]; then
        return
    fi
    cleanup_complete=true
    set +e

    docker rm --force "${denied_container}" >/dev/null 2>&1
    services_compose down --volumes --remove-orphans >/dev/null 2>&1
    onprem_compose down --volumes --remove-orphans >/dev/null 2>&1
    vps_compose down --volumes --remove-orphans >/dev/null 2>&1
    restore_compose down --volumes --remove-orphans >/dev/null 2>&1
    headscale_compose down --volumes --remove-orphans >/dev/null 2>&1

    for volume_name in \
        "${headscale_project}_headscale_data" \
        "${headscale_project}_headscale_run" \
        "${restore_project}_headscale_data" \
        "${restore_project}_headscale_run" \
        "${vps_project}_traefik_letsencrypt" \
        "${vps_project}_tailscale_state" \
        "${onprem_project}_tailscale_state"; do
        remove_volume_if_present "${volume_name}"
    done

    remove_network_if_present "${public_network}"
    remove_network_if_present "${service_network}"
    rm -f -- "${vps_key}" "${onprem_key}"
    if [[ -n ${backup_root} && -d ${backup_root} ]]; then
        rm -f -- "${backup_root}/headscale-data.tar.gz"
        rmdir "${backup_root}"
    fi
    set -e
}

require_command() {
    local command_name=$1

    if ! command -v "${command_name}" >/dev/null 2>&1; then
        printf 'Missing required command: %s.\n' "${command_name}" >&2
        exit 2
    fi
}

wait_for_headscale() {
    local _attempt

    for _attempt in $(seq 1 30); do
        if docker run --rm --network "${public_network}" \
            busybox:1.37.0@sha256:9db7b59979c38555a39def84a31fb98b5296952f9e3afd4f6f11f05b07adfab0 \
            wget -qO- http://headscale:8080/health >/dev/null 2>&1; then
            return 0
        fi
        sleep 1
    done
    printf '%s\n' 'Headscale did not become healthy within 30 seconds.' >&2
    return 1
}

wait_for_online_nodes() {
    local _attempt
    local max_attempts=30
    local online_count

    for _attempt in $(seq 1 "${max_attempts}"); do
        online_count=$(restore_or_headscale_nodes | \
            jq '[.[] | select(.online == true)] | length')
        if [[ ${online_count} -eq 2 ]]; then
            return 0
        fi
        sleep 1
    done
    printf 'Expected 2 online nodes within %s seconds, found %s.\n' \
        "${max_attempts}" "${online_count}" >&2
    return 1
}

wait_for_gateway_ips() {
    local _attempt
    local max_attempts=30

    for _attempt in $(seq 1 "${max_attempts}"); do
        if docker exec "${vps_project}-tailscale-1" \
            tailscale ip --4 >/dev/null 2>&1 && \
            docker exec "${onprem_project}-tailscale-1" \
            tailscale ip --4 >/dev/null 2>&1; then
            return 0
        fi
        sleep 1
    done
    printf 'Gateway Tailscale addresses did not recover within %s seconds.\n' \
        "${max_attempts}" >&2
    return 1
}

restore_or_headscale_nodes() {
    if docker ps --quiet --filter \
        "name=^/${restore_project}-headscale-1$" | rg --quiet '.'; then
        restore_compose exec --no-TTY headscale \
            headscale --output json nodes list
        return
    fi
    headscale_compose exec --no-TTY headscale \
        headscale --output json nodes list
}

verify_vps_traefik_magic_dns() {
    docker exec "${vps_project}-traefik-1" \
        getent hosts onprem-gateway.smoke.example.net >/dev/null
}

verify_public_traefik_routes() {
    local headscale_ready=false
    local redirect_status=000
    local _attempt

    for _attempt in $(seq 1 60); do
        if curl --silent --show-error --fail --insecure --noproxy '*' \
            --resolve headscale.example.com:443:127.0.0.1 \
            https://headscale.example.com/health >/dev/null 2>&1; then
            headscale_ready=true
            break
        fi
        sleep 1
    done
    if [[ ${headscale_ready} != true ]]; then
        vps_compose logs --no-color traefik >&2
        return 1
    fi
    if ! curl --silent --show-error --fail --insecure --noproxy '*' \
        --resolve demo.example.com:443:127.0.0.1 \
        https://demo.example.com | rg --quiet '^Hostname:'; then
        vps_compose logs --no-color traefik >&2
        return 1
    fi
    redirect_status=$(curl --silent --output /dev/null --noproxy '*' \
        --resolve demo.example.com:80:127.0.0.1 \
        --write-out '%{http_code}' http://demo.example.com)
    [[ ${redirect_status} == 301 || ${redirect_status} == 308 ]]
}

verify_acl_denial() {
    local denied_status
    local onprem_ip

    docker run --detach --name "${denied_container}" \
        --network "container:${onprem_project}-tailscale-1" \
        busybox:1.37.0@sha256:9db7b59979c38555a39def84a31fb98b5296952f9e3afd4f6f11f05b07adfab0 \
        httpd -f -p 8080 >/dev/null
    docker exec "${onprem_project}-tailscale-1" \
        nc -z -w 2 127.0.0.1 8080
    onprem_ip=$(docker exec "${onprem_project}-tailscale-1" tailscale ip --4)
    set +e
    docker exec "${vps_project}-tailscale-1" \
        nc -z -w 3 "${onprem_ip}" 8080
    denied_status=$?
    set -e
    docker rm --force "${denied_container}" >/dev/null
    [[ ${denied_status} -ne 0 ]]
}

for required_command in curl docker install jq rg seq tar; do
    require_command "${required_command}"
done

[[ -c /dev/net/tun ]] || {
    printf '%s\n' '/dev/net/tun is required for the kernel-mode smoke test.' >&2
    exit 2
}

[[ ! -e ${vps_key} && ! -e ${onprem_key} ]] || {
    printf '%s\n' 'A smoke key file already exists; refusing to overwrite it.' >&2
    exit 2
}

for reserved_network in "${public_network}" "${service_network}"; do
    if docker network inspect "${reserved_network}" >/dev/null 2>&1; then
        printf 'Reserved smoke network already exists: %s\n' \
            "${reserved_network}" >&2
        exit 2
    fi
done

if docker ps --all --format '{{.Names}}' | rg --quiet '^hsref-smoke-'; then
    printf '%s\n' 'A reserved smoke container already exists.' >&2
    exit 2
fi

trap cleanup EXIT INT TERM
backup_root=$(mktemp -d /tmp/hsref-smoke-backup.XXXXXX)
chmod 0700 "${backup_root}"

docker network create "${public_network}" >/dev/null
docker network create "${service_network}" >/dev/null
headscale_compose up --detach
wait_for_headscale

headscale_compose exec --no-TTY headscale headscale users create admin >/dev/null
install -m 0600 /dev/null "${vps_key}"
install -m 0600 /dev/null "${onprem_key}"
headscale_compose exec --no-TTY headscale \
    headscale --output json preauthkeys create \
    --expiration 10m --tags tag:vps-gateway | \
    jq --exit-status --raw-output '.key' > "${vps_key}"
headscale_compose exec --no-TTY headscale \
    headscale --output json preauthkeys create \
    --expiration 10m --tags tag:onprem-gateway | \
    jq --exit-status --raw-output '.key' > "${onprem_key}"
chmod 0600 "${vps_key}" "${onprem_key}"

vps_compose up --detach
onprem_compose up --detach
services_compose up --detach
wait_for_gateway_ips
wait_for_online_nodes
verify_vps_traefik_magic_dns
verify_public_traefik_routes

install -m 0600 /dev/null "${vps_key}"
install -m 0600 /dev/null "${onprem_key}"
vps_compose up --detach --force-recreate
onprem_compose up --detach --force-recreate
wait_for_gateway_ips
wait_for_online_nodes
verify_vps_traefik_magic_dns
verify_public_traefik_routes
printf '%s\n' 'Gateway recreation with empty key sentinels passed.'
verify_acl_denial

headscale_compose stop headscale
docker run --rm \
    --volume "${headscale_project}_headscale_data:/source:ro" \
    --volume "${backup_root}:/backup" \
    busybox:1.37.0@sha256:9db7b59979c38555a39def84a31fb98b5296952f9e3afd4f6f11f05b07adfab0 \
    tar -czf /backup/headscale-data.tar.gz -C /source .
tar -tzf "${backup_root}/headscale-data.tar.gz" >/dev/null

docker volume create "${restore_project}_headscale_data" >/dev/null
docker run --rm \
    --volume "${restore_project}_headscale_data:/restore" \
    --volume "${backup_root}:/backup:ro" \
    busybox:1.37.0@sha256:9db7b59979c38555a39def84a31fb98b5296952f9e3afd4f6f11f05b07adfab0 \
    tar -xzf /backup/headscale-data.tar.gz -C /restore
headscale_compose down
restore_compose up --detach
wait_for_headscale
user_count=$(restore_compose exec --no-TTY headscale \
    headscale --output json users list | jq 'length')
[[ ${user_count} -eq 1 ]]
restored_nodes=$(restore_compose exec --no-TTY headscale \
    headscale --output json nodes list)
jq --exit-status '
    length == 2 and
    any(.[]; .name == "vps-gateway" and
        (.tags | index("tag:vps-gateway"))) and
    any(.[]; .name == "onprem-gateway" and
        (.tags | index("tag:onprem-gateway")))
' <<<"${restored_nodes}" >/dev/null

cleanup
printf '%s\n' \
    'Smoke test passed: live route, ACLs, data restore, and teardown.'
