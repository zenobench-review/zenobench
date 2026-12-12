#!/usr/bin/env bash
# Install Python 3.12 with Kairos 1.0.7, and MO-DaE_YAHSP, on a pod prepared by setup.sh.
#   bash setup-extra.sh [DAEMO]   DAEMO: the daemo built by ../dae-build.sh (default: dae/daemo), checked
#                                 against dae/daemo.sha256
#   -> /opt/py/bin/{python,kairos}, /opt/planners/bin/daemo, lines appended to /opt/planners/VERSIONS
# Ubuntu 20.04 has Python 3.8; Kairos and retime_plan.py need 3.10 or later, so uv installs 3.12 in /opt/py.
# daemo was built on ubuntu:14.04; it links gmp and ncurses 5 dynamically.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
DAEMO="${1:-$here/dae/daemo}"
KAIROS_VERSION=1.0.7
PY_VERSION=3.12
PREFIX=/opt/planners
export DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC
[ "$(uname -m)" = x86_64 ] || { echo "not an x86-64 host: $(uname -m)"; exit 1; }
mkdir -p $PREFIX/bin

apt-get update
apt-get install --no-install-recommends -y ca-certificates curl libgmp10 libncurses5 libtinfo5

# Python 3.12 and Kairos
if [ ! -x /opt/py/bin/kairos ]; then
  curl -LsSf https://astral.sh/uv/install.sh | env UV_INSTALL_DIR=/opt/uv UV_NO_MODIFY_PATH=1 sh
  export UV_PYTHON_INSTALL_DIR=/opt/uv/python
  /opt/uv/uv venv --python "$PY_VERSION" /opt/py
  /opt/uv/uv pip install --python /opt/py/bin/python "kairos-planner==$KAIROS_VERSION"
fi
/opt/py/bin/kairos --help > /dev/null

# MO-DaE_YAHSP
(cd "$(dirname "$DAEMO")" && sha256sum -c "$here/dae/daemo.sha256" 2>/dev/null) \
  || { echo "$DAEMO does not match dae/daemo.sha256"; exit 1; }
install -m 755 "$DAEMO" $PREFIX/bin/daemo
if ldd $PREFIX/bin/daemo | grep -q "not found"; then ldd $PREFIX/bin/daemo; exit 1; fi

{
  echo "python $(/opt/py/bin/python -c 'import platform; print(platform.python_version())') (uv standalone)"
  echo "kairos $(/opt/py/bin/python -c 'import importlib.metadata as m; print(m.version("kairos-planner"))')"
  echo "daemo descarwin cf58125e debugO2 empty-population-guard archive-on-oom $(sha256sum $PREFIX/bin/daemo | cut -d' ' -f1)"
} | tee -a $PREFIX/VERSIONS
