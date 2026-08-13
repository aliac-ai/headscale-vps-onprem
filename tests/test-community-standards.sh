#!/usr/bin/env bash

set -euo pipefail

repository_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "${repository_root}"

bug_form=.github/ISSUE_TEMPLATE/bug-report.yml
feature_form=.github/ISSUE_TEMPLATE/feature-request.yml
chooser_config=.github/ISSUE_TEMPLATE/config.yml
pull_request_template=.github/pull_request_template.md

for community_file in \
    "${bug_form}" \
    "${feature_form}" \
    "${chooser_config}" \
    "${pull_request_template}"; do
    [[ -f ${community_file} ]] || {
        printf 'Missing community file: %s\n' "${community_file}" >&2
        exit 1
    }
done

rg --quiet '^blank_issues_enabled: false$' "${chooser_config}"
rg --quiet 'security' "${chooser_config}"
rg --quiet 'private vulnerability reporting' "${bug_form}"
rg --quiet 'id: reproduction-steps' "${bug_form}"
rg --quiet 'id: expected-result' "${bug_form}"
rg --quiet 'id: actual-result' "${bug_form}"
rg --quiet 'id: problem' "${feature_form}"
rg --quiet 'id: proposed-change' "${feature_form}"
rg --quiet 'scripts/validate\.sh' "${pull_request_template}"
rg --quiet 'docs/changelog\.md' "${pull_request_template}"
rg --quiet 'credentials' "${pull_request_template}"
