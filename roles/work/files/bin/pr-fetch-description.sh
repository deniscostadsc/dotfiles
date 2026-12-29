#!/usr/bin/env bash

set -euo pipefail

description_file=$(pr-current-ticket-description-file)
repository_root=$(git rev-parse --show-toplevel)

# Cleanup: remove description files not modified in over 30 days
find "${HOME}/.pr-description" -name "*.md" -mtime +30 -delete 2>/dev/null || true

if gh pr view --json number &>/dev/null; then
    gh pr view --json body --jq '.body' >"${description_file}"
else
    cp "${repository_root}/.github/PULL_REQUEST_TEMPLATE.md" "${description_file}"
fi
