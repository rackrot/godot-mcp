#!/usr/bin/env bash
# Run a command with git credentials for this one command. Workflows check out
# with persist-credentials: false, so the token isn't in .git/config for every
# later step (some of which run repo code); it exists only while this runs.
# Usage: with-git-token.sh <command>...   (needs GIT_TOKEN)
set -euo pipefail

askpass=$(mktemp)
trap 'rm -f "$askpass"' EXIT
printf '%s\n' '#!/bin/sh' 'case "$1" in Username*) echo x-access-token ;; *) echo "$GIT_TOKEN" ;; esac' > "$askpass"
chmod 700 "$askpass"

GIT_ASKPASS=$askpass GIT_TERMINAL_PROMPT=0 "$@"
