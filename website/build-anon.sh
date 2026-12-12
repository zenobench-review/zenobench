#!/usr/bin/env bash
# ANON_SITE_URL=... ANON_REPO_URL=... [ANON_COPY_ROOT=...] bash build-anon.sh [OUT]
# Needs Quarto and Python >= 3.11. OUT (default ../docs-anon) is emptied first.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
out="$(mkdir -p "${1:-$here/../docs-anon}" && cd "${1:-$here/../docs-anon}" && pwd)"
: "${ANON_SITE_URL:?set ANON_SITE_URL, the address the copy is served at}"
: "${ANON_REPO_URL:?set ANON_REPO_URL, the repository of the review copy}"

if [[ -n "$(ls -A "$out")" && ! -f "$out/.anon-build" ]]; then
    echo "build-anon: $out is not empty and is not an earlier output of this script" >&2
    exit 1
fi
rm -rf "$out"/* "$out"/.[!.]*
quarto render "$here" --profile anon --output-dir "$out"
touch "$out/.nojekyll" "$out/.anon-build"
python3 "$here/anon_post.py" "$out"
echo "site (anonymous): $out is ready ($(find "$out" -type f | wc -l | tr -d ' ') files, $(du -sk "$out" | cut -f1) KiB)"
