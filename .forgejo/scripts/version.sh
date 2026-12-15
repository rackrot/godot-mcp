#!/usr/bin/env bash
# The addon version, for the release workflows: `get`, `set <version>`, `files` (the files `set` changes).
# Run from the repo root; offline, sed only. The version lives in addons/godot_mcp/plugin.cfg (what Godot
# and the addon report) and in package.json, which are kept equal.
set -euo pipefail

cfg=addons/godot_mcp/plugin.cfg

case "${1:-}" in
  get) sed -n 's/^version="\(.*\)"$/\1/p' "$cfg" ;;
  set)
    v=${2:?usage: version.sh set <version>}
    [[ $v =~ ^[0-9]+\.[0-9]+\.[0-9]+([-+][0-9A-Za-z.-]+)?$ ]] || { echo "not a version: $v" >&2; exit 2; }
    sed -i "s/^version=\".*\"$/version=\"$v\"/" "$cfg"
    # package.json has one top-level "version" line (dependencies are in objects of their own).
    sed -i "0,/^  \"version\": \".*\",$/s//  \"version\": \"$v\",/" package.json ;;
  files) printf '%s\n' "$cfg" package.json ;;
  *) echo "usage: version.sh get | set <version> | files" >&2; exit 2 ;;
esac
