#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "${repository_root}"

[[ -f assets/architecture.svg ]] || {
    printf '%s\n' 'The README architecture visual is missing.' >&2
    exit 1
}

rg --quiet '#fdfcf7' assets/architecture.svg
rg --quiet '#ffffff' assets/architecture.svg
rg --quiet '#1a1f2e' assets/architecture.svg
if rg --quiet '#0a0e14|#151922' assets/architecture.svg; then
    printf '%s\n' 'The README architecture visual must use the light theme.' >&2
    exit 1
fi
if rg --quiet 'REQUEST PATH|<filter|<radialGradient|<linearGradient' \
    assets/architecture.svg; then
    printf '%s\n' 'The README visual must remain flat and editorial.' >&2
    exit 1
fi

rg --quiet '<div align="center">' README.md
rg --quiet 'assets/aliac/aliac-logo-dark\.svg' README.md
rg --quiet 'assets/aliac/aliac-logo-light\.svg' README.md
rg --quiet 'img\.shields\.io/badge/license-Apache--2\.0' README.md
rg --quiet 'img\.shields\.io/github/v/release/aliac-ai/headscale-vps-onprem' \
    README.md
if rg --quiet 'v0\.1\.0_planned' README.md; then
    printf '%s\n' 'The README must not describe a published release as planned.' >&2
    exit 1
fi
rg --quiet --fixed-strings \
    'href="https://github.com/aliac-ai/headscale-vps-onprem/actions/workflows/validate.yml"' \
    README.md
rg --quiet --fixed-strings \
    'validate.yml/badge.svg?branch=develop' README.md
rg --quiet 'git clone https://github\.com/aliac-ai/headscale-vps-onprem\.git' \
    README.md
rg --quiet 'assets/architecture\.svg' README.md
rg --quiet '^## Why this exists$' README.md
rg --quiet '^## What you get$' README.md
rg --quiet '^## Quick start$' README.md
rg --quiet '^## Project layout$' README.md
rg --quiet '^## Tested stack$' README.md
rg --quiet '^## Security model$' README.md
rg --quiet '^## Status and releases$' README.md
rg --quiet '^## Maintained by Aliac$' README.md
rg --quiet 'href="docs/deployment\.md">Deploy</a>' README.md
rg --quiet '\[Security\]\(docs/security\.md\)' README.md
rg --quiet '\[Apache License 2\.0\]\(LICENSE\)' README.md
