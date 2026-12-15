#!/usr/bin/env bash
# Analyse the repo with SonarQube and wait for the quality gate; a failed gate fails the job.
# Run from the repo root, after the tests wrote the coverage report that sonar-project.properties names.
# Runs only when the repository variable SONAR_PROJECT_KEY is set (the tofu that declares the
# project in SonarQube sets it); without it the script says so and exits 0, so throwaway and
# probe repos are not scanned. When it is set, a missing token or host is an error, not a skip.
# Needs: SONAR_PROJECT_KEY, SONAR_HOST_URL (a variable), SONAR_TOKEN (a secret). The scanner reads the
# token and the host from its environment, so neither is on a command line.
# The scanner is the aqua:SonarSource/sonar-scanner-cli pin in mise.toml (Renovate bumps it);
# `mise exec` installs it here, so a repo that skips the scan never downloads it.
# Pull requests: sonar.pullrequest.key/branch/base come from the event (GITHUB_REF is
# refs/pull/<n>/head on Forgejo, GITHUB_HEAD_REF and GITHUB_BASE_REF are the branches). Anything else is a
# branch analysis named by GITHUB_REF_NAME. The community branch plugin on the server reads these.
set -euo pipefail

if [ -z "${SONAR_PROJECT_KEY:-}" ]; then
  echo "SonarQube scan skipped: the repository variable SONAR_PROJECT_KEY is not set."
  exit 0
fi
: "${SONAR_HOST_URL:?SONAR_PROJECT_KEY is set, so SONAR_HOST_URL (a variable) must be too}"
: "${SONAR_TOKEN:?SONAR_PROJECT_KEY is set, so the secret SONAR_TOKEN must be too}"
[ -f sonar-project.properties ] || { echo "No sonar-project.properties in $PWD." >&2; exit 1; }
[ -n "$(mise current aqua:SonarSource/sonar-scanner-cli 2> /dev/null)" ] \
  || { echo "mise.toml does not pin aqua:SonarSource/sonar-scanner-cli." >&2; exit 1; }

args=("-Dsonar.projectKey=$SONAR_PROJECT_KEY" -Dsonar.qualitygate.wait=true -Dsonar.qualitygate.timeout=300)
if [ "${GITHUB_EVENT_NAME:-}" = pull_request ]; then
  pr=${GITHUB_REF#refs/pull/}
  pr=${pr%%/*}
  case "$pr" in '' | *[!0-9]*) echo "Cannot read the pull request number from GITHUB_REF=${GITHUB_REF:-}." >&2; exit 1 ;; esac
  args+=("-Dsonar.pullrequest.key=$pr" "-Dsonar.pullrequest.branch=${GITHUB_HEAD_REF:?}" "-Dsonar.pullrequest.base=${GITHUB_BASE_REF:?}")
else
  args+=("-Dsonar.branch.name=${GITHUB_REF_NAME:?}")
fi

exec mise exec aqua:SonarSource/sonar-scanner-cli -- sonar-scanner "${args[@]}"
