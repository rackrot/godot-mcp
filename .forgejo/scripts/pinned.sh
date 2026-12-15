#!/usr/bin/env bash
# Run a command from a tool that the repo's mise.toml pins:
#   pinned.sh <mise tool> <command> [args...]    e.g.  pinned.sh aqua:aquasecurity/trivy trivy fs .
# `mise exec` installs the pinned version when it is not there yet, so a job that never
# reaches this script downloads nothing. A tool that mise.toml does not pin would run as
# "latest", which is an error here: the pins are what Renovate keeps current.
set -euo pipefail

tool=$1
shift
[ -n "$(mise current "$tool" 2> /dev/null)" ] || { echo "mise.toml does not pin $tool." >&2; exit 1; }
exec mise exec "$tool" -- "$@"
