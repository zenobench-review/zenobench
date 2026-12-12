#!/usr/bin/env bash
# Download the two pinned source tarballs into src/.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$here/src"

DESCARWIN_SHA=cf58125e040b6fe99309554c92c64e2319cfc486   # descarwin, 2014-01-15 (last commit)
# DESCARWIN_REPO: account/name of the descarwin repository on GitHub
DESCARWIN_REPO="${DESCARWIN_REPO:?set DESCARWIN_REPO to the descarwin repository, account/name}"
PARADISEO_SHA=84b3601f9027b2fd2241c543db13f0d64ec6380d   # nojhan/paradiseo, 2013-11-22 (last commit before descarwin's)

fetch() { # repo sha outfile
  if [ ! -s "$3" ]; then
    curl -fsSL "https://github.com/$1/archive/$2.tar.gz" -o "$3"
  fi
}
fetch "$DESCARWIN_REPO" "$DESCARWIN_SHA" "$here/src/descarwin-$DESCARWIN_SHA.tar.gz"
fetch nojhan/paradiseo "$PARADISEO_SHA" "$here/src/paradiseo-$PARADISEO_SHA.tar.gz"
ls -la "$here/src"
shasum -a 256 "$here"/src/*.tar.gz
