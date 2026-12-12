#!/usr/bin/env bash
# Remove the exploratory checkouts (the image is built from src/*.tar.gz only).
here="$(cd "$(dirname "$0")" && pwd)"
rm -rf "$here/paradiseo" "$here/src-paradiseo" "$here/descarwin" "$here/paradiseo-84b3601.tar.gz"
