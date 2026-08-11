#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "${repository_root}"

printf '%s  %s\n' \
    'e70818998f3f0ba95af61d9f7a3fd122827dfd4c824a748788aafa52a0fa842d' \
    'assets/aliac/aliac-logo-dark.svg' \
    'd5ea37ed43faa244179f8da78f168069300f23d1a9ae74edb46a7cb76bc4577f' \
    'assets/aliac/aliac-logo-light.svg' \
    | sha256sum --check --strict

rg --quiet 'assets/aliac/aliac-logo-dark\.svg' README.md
rg --quiet 'assets/aliac/aliac-logo-light\.svg' README.md
rg --quiet 'An open-source reference implementation by Aliac\.' README.md
rg --quiet 'does not imply endorsement by Aliac' NOTICE
