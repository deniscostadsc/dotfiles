#!/usr/bin/env bash

set -euo pipefail

gh pr edit --body-file "$(pr-current-ticket-description-file)"
