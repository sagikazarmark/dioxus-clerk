#!/usr/bin/env bash
set -euo pipefail

args=(deploy)
if [[ $PREBUILT == true ]]; then args+=(--prebuilt); fi
if [[ -n $VERSION_TAG ]]; then args+=("--tag=$VERSION_TAG"); fi
if [[ -n $VERSION_MESSAGE ]]; then args+=("--message=$VERSION_MESSAGE"); fi
if [[ -n $PUBLIC_URL && ! $PUBLIC_URL =~ ^https?://[^[:space:]]+$ ]]; then
  echo 'Expected url to be an HTTP(S) URL.' >&2
  exit 1
fi

# cf appends one JSON object per event; stdout is the human-readable deploy log.
output=$(mktemp)
trap 'rm -f "$output"' EXIT
WRANGLER_OUTPUT_FILE_PATH="$output" ./node_modules/.bin/cf "${args[@]}"
deploy=$(jq -ces 'map(select(.type == "deploy")) | last' "$output")
version=$(jq -er '.version_id | strings | select(test("^[a-zA-Z0-9_-]+$"))' <<<"$deploy")
targets=$(jq -c '.targets // []' <<<"$deploy")

# Custom domains carry a description. Other targets can be schedules, queues or wildcard routes.
url=$PUBLIC_URL
if [[ -z $url ]]; then
  url=$(jq -r '[
    .[] | if test("^[a-zA-Z0-9.-]+ \\(custom domain") then "https://" + split(" ")[0] else . end
    | select(test("^https?://[^*[:space:]]+$"))
  ][0] // ""' <<<"$targets")
fi

summary=$(printf '%s\n' \
  '### ☁️ Cloudflare Workers deployment' \
  '' \
  '| Version | URL |' \
  '| --- | --- |' \
  "| \`$version\` | ${url:-n/a} |")
{
  printf 'url=%s\nversion-id=%s\ntargets=%s\n' "$url" "$version" "$targets"
  printf 'summary<<EOF\n%s\nEOF\n' "$summary"
} >> "$GITHUB_OUTPUT"
if [[ $WRITE_SUMMARY == true ]]; then
  printf '%s\n' "$summary" >> "$GITHUB_STEP_SUMMARY"
fi
