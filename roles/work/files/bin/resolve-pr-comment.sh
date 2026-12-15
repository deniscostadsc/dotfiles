#!/usr/bin/env bash

set -euo pipefail

if [[ $# -lt 1 ]]; then
    echo "Usage: resolve-pr-comment <thread-id | REVIEW-<node-id>>" >&2
    exit 1
fi

thread_id=$1

if [[ "${thread_id}" == REVIEW-* ]]; then
    # these are not shell variables, they're GraphQL variables
    # shellcheck disable=SC2016
    gh api graphql -f query='
    mutation($id: ID!) {
      minimizeComment(input: {subjectId: $id, classifier: RESOLVED}) {
        minimizedComment {
          isMinimized
        }
      }
    }' -f id="${thread_id#REVIEW-}" |
        jq -r '"minimized: \(.data.minimizeComment.minimizedComment.isMinimized)"'
    exit 0
fi

# these are not shell variables, they're GraphQL variables
# shellcheck disable=SC2016
gh api graphql -f query='
mutation($threadId: ID!) {
  resolveReviewThread(input: {threadId: $threadId}) {
    thread {
      isResolved
    }
  }
}' -f threadId="${thread_id}" | jq -r '"resolved: \(.data.resolveReviewThread.thread.isResolved)"'
