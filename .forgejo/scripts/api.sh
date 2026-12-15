#!/usr/bin/env bash
# Call the Forgejo API without the token on curl's command line, where any
# process on the runner could read it with `ps`: the header goes through a
# private file instead.
# Usage: api.sh <METHOD> <path> [json-body]   (needs TOKEN and API; path is
# relative to API, e.g. /pulls). Prints the response body. Exit status: 0 for
# 2xx, 44 for 404, 1 for any other failure.
set -euo pipefail

method=$1 path=$2 body=${3:-}

headers=$(mktemp) out=$(mktemp)
trap 'rm -f "$headers" "$out"' EXIT
printf 'Authorization: token %s\nContent-Type: application/json\n' "$TOKEN" > "$headers"

args=(-sS -o "$out" -w '%{http_code}' -X "$method" -H "@$headers")
if [ -n "$body" ]; then args+=(--data-binary @-); fi
status=$(printf '%s' "$body" | curl "${args[@]}" "$API$path")

cat "$out"
case "$status" in
  2??) ;;
  404) exit 44 ;;
  *) echo "$method $path: HTTP $status: $(head -c 300 "$out" | tr -d '\r\n')" >&2; exit 1 ;;
esac
