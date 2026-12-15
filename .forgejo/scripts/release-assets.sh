#!/usr/bin/env bash
# The release's install archive: the addon folder, laid out for a Godot project root, and its checksum.
#   release-assets.sh build <dir>            Write <dir>/godot_mcp.tar.gz and <dir>/godot_mcp.tar.gz.sha256 from the
#                                            working tree. Byte for byte the same for the same commit (sorted names,
#                                            the commit's time, no owner, no gzip name), so the checksum can be pinned.
#   release-assets.sh upload <tag> <dir>     Attach both files to the Forgejo release of <tag>; a file the release
#                                            already has is left alone, so a re-run adds nothing.
# `upload` needs TOKEN and API (the repository's API root), as api.sh does. Run from the repo root.
set -euo pipefail

name=godot_mcp.tar.gz

case "${1:-}" in
  build)
    dir=${2:?usage: release-assets.sh build <dir>}
    mkdir -p "$dir"
    mtime=$(git log -1 --format=%ct)
    tar --sort=name --mtime="@$mtime" --owner=0 --group=0 --numeric-owner \
      --pax-option=exthdr.name=%d/PaxHeaders/%f,delete=atime,delete=ctime \
      -cf - addons/godot_mcp | gzip -n > "$dir/$name"
    (cd "$dir" && sha256sum "$name" > "$name.sha256")
    echo "$name: $(wc -c < "$dir/$name") bytes, $(cut -d' ' -f1 "$dir/$name.sha256")"
    ;;
  upload)
    tag=${2:?usage: release-assets.sh upload <tag> <dir>}
    dir=${3:?usage: release-assets.sh upload <tag> <dir>}
    api=$(dirname "$0")/api.sh
    release=$($api GET "/releases/tags/$tag")
    id=$(printf '%s' "$release" | node -p 'JSON.parse(require("fs").readFileSync(0, "utf8")).id')
    have=$(printf '%s' "$release" | node -p 'JSON.parse(require("fs").readFileSync(0, "utf8")).assets.map((a) => a.name).join("\n")')
    headers=$(mktemp)
    trap 'rm -f "$headers"' EXIT
    # The token goes through a private file, not curl's command line (see api.sh).
    printf 'Authorization: token %s\n' "$TOKEN" > "$headers"
    for f in "$name" "$name.sha256"; do
      if grep -qxF "$f" <<< "$have"; then
        echo "$f is already attached to $tag."
        continue
      fi
      curl -sS --fail-with-body -H "@$headers" -F "attachment=@$dir/$f" "$API/releases/$id/assets?name=$f" > /dev/null
      echo "Attached $f to $tag."
    done
    ;;
  *) echo "usage: release-assets.sh build <dir> | upload <tag> <dir>" >&2; exit 2 ;;
esac
