#!/usr/bin/env bash
# Upload the CycloneDX SBOM of an image to Dependency-Track (SF-189). Dependency-Track keeps watching the components
# against new vulnerability data, which a one-off Trivy scan at build time does not.
# Usage: dt-upload.sh <sbom file | image@digest> <project name> <project version> <latest: true|false>
#   The project is created on the first upload (autoCreate). Uploading the same version again replaces its BOM, so a
#   version like "main" always holds the newest SBOM. "latest" marks this version as the project's latest one.
#   With an image@digest, the SBOM is read from the image's Cosign attestation (sbom-from-attestation.sh, which also
#   needs REGISTRY_USER, REGISTRY_TOKEN, COSIGN_PUBLIC_KEY and node) instead of a file.
# Never fails the caller: without the variable or the secret it skips with a notice, and an outage, a rejected key or a
# rejected BOM only prints a warning. A monitoring tool being down must not stop a deploy or a release. The key goes in a
# private header file, never on a command line.
set -uo pipefail

source=${1:?usage: dt-upload.sh <sbom file | image@digest> <project name> <project version> <latest: true|false>} name=${2:?need a project name} version=${3:?need a version} latest=${4:?need latest: true or false}

warn() { echo "Dependency-Track upload failed (this does not stop the job): $*" >&2; exit 0; }

if [ -z "${DEPENDENCY_TRACK_URL:-}" ] || [ -z "${DEPENDENCY_TRACK_API_KEY:-}" ]; then
  echo "Dependency-Track upload skipped: set the variable DEPENDENCY_TRACK_URL and the secret DEPENDENCY_TRACK_API_KEY."
  exit 0
fi
case "$name" in *[!A-Za-z0-9._/-]* | '') warn "bad project name: $name" ;; esac
case "$version" in *[!A-Za-z0-9._+-]* | '') warn "bad project version: $version" ;; esac
case "$latest" in true | false) ;; *) warn "latest must be true or false, not $latest" ;; esac
headers=$(mktemp) payload=$(mktemp) out=$(mktemp) sbom=$(mktemp)
trap 'rm -f "$headers" "$payload" "$out" "$sbom"' EXIT
case "$source" in
  *@sha256:*) "$(dirname "$0")/sbom-from-attestation.sh" "$source" "$sbom" || warn "could not read the SBOM from the attestation of $source" ;;
  *) [ -s "$source" ] || warn "no SBOM at $source"; cp "$source" "$sbom" ;;
esac

printf 'X-Api-Key: %s\n' "$DEPENDENCY_TRACK_API_KEY" > "$headers"
# The API takes the BOM base64-encoded inside a JSON body. The body goes through a file: a BOM is too big for an argument.
{
  printf '{"projectName":"%s","projectVersion":"%s","autoCreate":true,"isLatest":%s,"bom":"' "$name" "$version" "$latest"
  base64 -w0 < "$sbom"
  printf '"}'
} > "$payload" || warn "could not build the request"

status=$(curl -sS -m 120 -o "$out" -w '%{http_code}' -X PUT -H "@$headers" -H 'Content-Type: application/json' --data-binary "@$payload" "${DEPENDENCY_TRACK_URL%/}/api/v1/bom") \
  || warn "no answer from ${DEPENDENCY_TRACK_URL%/}"
case "$status" in
  200) echo "Uploaded the SBOM of $name $version to Dependency-Track ($(head -c 100 "$out" | tr -d '\r\n'))." ;;
  *) warn "HTTP $status: $(head -c 300 "$out" | tr -d '\r\n')" ;;
esac
