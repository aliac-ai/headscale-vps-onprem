#!/usr/bin/env bash

set -euo pipefail

script_directory=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
repository_root=$(git -C "${script_directory}" rev-parse --show-toplevel)
cd "${repository_root}"

mode=release
release_tag=
case $# in
    0) ;;
    2)
        if [[ $1 != --repair-tag ]]; then
            printf 'Usage: %s [--repair-tag vX.Y.Z]\n' "${0##*/}" >&2
            exit 2
        fi
        mode=repair
        release_tag=$2
        ;;
    *)
        printf 'Usage: %s [--repair-tag vX.Y.Z]\n' "${0##*/}" >&2
        exit 2
        ;;
esac

branch=$(git branch --show-current)
required_branch=develop
if [[ ${mode} == repair ]]; then
    required_branch=master
fi
if [[ ${branch} != "${required_branch}" ]]; then
    printf 'Release preflight requires %s; current branch is %s.\n' \
        "${required_branch}" "${branch}" >&2
    exit 1
fi

if [[ -n $(git status --short) ]]; then
    printf '%s\n' 'Release preflight requires a clean working tree.' >&2
    exit 1
fi

project_version=$(sed -n 's/^version = "\([0-9]*\.[0-9]*\.[0-9]*\)"$/\1/p' \
    pyproject.toml)
if [[ ${mode} == release ]]; then
    changelog_version=$(sed -n \
        's/^## \([0-9]*\.[0-9]*\.[0-9]*\) - Unreleased$/\1/p' \
        docs/changelog.md | head -n 1)
    if [[ -z ${project_version} || ${project_version} != "${changelog_version}" ]]; then
        printf 'Version mismatch: project=%s changelog=%s.\n' \
            "${project_version:-missing}" "${changelog_version:-missing}" >&2
        exit 1
    fi
    release_tag="v${project_version}"
    if git show-ref --verify --quiet "refs/tags/${release_tag}" || \
        git ls-remote --exit-code --tags origin "refs/tags/${release_tag}" \
            >/dev/null 2>&1; then
        printf 'Release tag already exists: %s.\n' "${release_tag}" >&2
        exit 1
    fi
else
    if [[ ${release_tag} != "v${project_version}" ]]; then
        printf 'Repair tag %s does not match project version %s.\n' \
            "${release_tag}" "${project_version:-missing}" >&2
        exit 1
    fi
    if ! git show-ref --verify --quiet "refs/tags/${release_tag}" || \
        ! git ls-remote --exit-code --tags origin "refs/tags/${release_tag}" \
            >/dev/null 2>&1; then
        printf 'Repair tag must exist locally and on origin: %s.\n' \
            "${release_tag}" >&2
        exit 1
    fi
fi

scripts/validate.sh
scripts/release-notes.sh "${project_version}" >/dev/null

artifact_root=$(mktemp -d \
    "${TMPDIR:-/tmp}/headscale-vps-onprem-release.XXXXXX")
cleanup() {
    rm -rf -- "${artifact_root}"
}
trap cleanup EXIT

artifact="${artifact_root}/headscale-vps-onprem-${project_version}.tar.gz"
git archive --format=tar.gz \
    --prefix="headscale-vps-onprem-${project_version}/" \
    --output="${artifact}" HEAD
tar --list --gzip --file "${artifact}" >/dev/null

printf 'Release preflight passed: %s at %s.\n' \
    "${release_tag}" "$(git rev-parse --short HEAD)"
