#!/usr/bin/env bash
# Scan the repo's dependency lockfiles for known vulnerabilities (Trivy, SF-57). Run from the repo root.
# Prints every HIGH and CRITICAL finding, then fails only on a CRITICAL one that has a fix
# (--ignore-unfixed): there is nothing to do about the others yet, and HIGH is reported, not gating.
# The vulnerability database comes from the Zot mirror of ghcr.io (TRIVY_DB_REPOSITORY overrides it).
# No Java database: the templates have no JVM code.
set -euo pipefail

here=$(dirname "$0")
export TRIVY_DB_REPOSITORY=${TRIVY_DB_REPOSITORY:-registry.homelab.monster/ghcr.io/aquasecurity/trivy-db:2}
trivy() { "$here/pinned.sh" aqua:aquasecurity/trivy trivy "$@"; }
common=(fs --scanners vuln --skip-java-db-update --no-progress --skip-dirs "node_modules,.venv,target,.git,.scannerwork")

trivy "${common[@]}" --severity HIGH,CRITICAL --exit-code 0 .
trivy "${common[@]}" --severity CRITICAL --ignore-unfixed --exit-code 1 --quiet .
echo "No CRITICAL vulnerability with a fix in the dependencies."
