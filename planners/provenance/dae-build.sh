#!/usr/bin/env bash
# Build the x86-64 MO-DaE_YAHSP for the pods on a machine with Docker (a pod cannot run Docker).
#   bash dae-build.sh   -> pod/dae/daemo and pod/dae/daemo.sha256
# The Debug -O2 daemo (only a build without NDEBUG prints the archive), with the empty-population guard
# (PATCH_DUALIBEA) and the archive-on-memory-exhaustion patch (PATCH_ARCHIVE_OOM).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
ctx="$(cd "$here/planner-images/dae" && pwd)"
bash "$ctx/fetch-sources.sh"
docker build --platform linux/amd64 --build-arg PATCH_DUALIBEA=1 --build-arg PATCH_ARCHIVE_OOM=1 -t mzt-dae:amd64-oom "$ctx"
mkdir -p "$here/pod/dae"
cid=$(docker create --platform linux/amd64 mzt-dae:amd64-oom)
trap 'docker rm "$cid" > /dev/null' EXIT
docker cp "$cid:/opt/descarwin/debugO2/dae/daemo" "$here/pod/dae/daemo"
(cd "$here/pod/dae" && shasum -a 256 daemo | tee daemo.sha256)
file "$here/pod/dae/daemo"
