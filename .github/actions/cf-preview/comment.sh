#!/usr/bin/env bash
set -euo pipefail

# Scope the comment to both the authenticated author and this particular preview.
marker="<!-- cf-preview:$PREVIEW_ID -->"
body=$(printf '%s\n%s' "$marker" "$SUMMARY")
# GraphQL binds the query variables from gh's -f and -F arguments.
# shellcheck disable=SC2016
comment=$(gh api graphql --paginate \
  -f owner="${GITHUB_REPOSITORY%/*}" -f repo="${GITHUB_REPOSITORY#*/}" -F number="$PR_NUMBER" \
  -f query='
    query($owner: String!, $repo: String!, $number: Int!, $endCursor: String) {
      repository(owner: $owner, name: $repo) {
        pullRequest(number: $number) {
          comments(first: 100, after: $endCursor) {
            nodes { fullDatabaseId viewerDidAuthor body }
            pageInfo { hasNextPage endCursor }
          }
        }
      }
    }' | jq -sr --arg marker "$marker" '
      first(.[].data.repository.pullRequest.comments.nodes[]
        | select(.viewerDidAuthor and (.body | startswith($marker)))
        | .fullDatabaseId) // empty')

if [[ -n $comment ]]; then
  gh api --silent --method PATCH "repos/$GITHUB_REPOSITORY/issues/comments/$comment" -f body="$body"
else
  gh api --silent --method POST "repos/$GITHUB_REPOSITORY/issues/$PR_NUMBER/comments" -f body="$body"
fi
