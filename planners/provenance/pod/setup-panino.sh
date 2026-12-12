#!/usr/bin/env bash
# Install Panino and VAL on a fresh x86-64 Ubuntu 22.04 pod.
#   bash setup-panino.sh   -> /opt/src/team-3/src/jpddlplus-private/jpddlplus.jar (panino.py's default --jar),
#                             /opt/planners/bin/Validate, lines appended to /opt/planners/VERSIONS
# The Panino jar is not reproducible byte for byte; its sha256 is recorded per pod.
# Panino needs Java 21 (jammy-updates), hence Ubuntu 22.04, whose python3 (3.10) runs panino.py and run.py val:
#   python3 panino.py run --bundle B --out O --jobs P; PLANNERS=/opt/planners/bin python3 run.py val ... --planners panino
set -euo pipefail
TEAM3_COMMIT=67c8c08a1ccca8538bfaaa236534ebd6cf1d778e
VAL_COMMIT=3c7a1f330bdab0ba28a4762bb45c3f06c27fb6d4
PREFIX=/opt/planners
export DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC
[ "$(uname -m)" = x86_64 ] || { echo "not an x86-64 host: $(uname -m)"; exit 1; }
. /etc/os-release; [ "$VERSION_ID" = 22.04 ] || { echo "not Ubuntu 22.04: $VERSION_ID"; exit 1; }
mkdir -p $PREFIX/bin /opt/src

apt-get update
apt-get install -y --no-install-recommends python3 git ca-certificates curl unzip openjdk-21-jdk-headless \
  build-essential cmake flex bison time util-linux

cd /opt/src
[ -d team-3 ] || git clone -q https://github.com/ipc2026-numeric/team-3
git -C team-3 checkout -q $TEAM3_COMMIT
(cd team-3/src/jpddlplus-private && ./compile.sh > /tmp/panino-build.log 2>&1) || { tail -30 /tmp/panino-build.log; exit 1; }

if [ ! -x $PREFIX/bin/Validate ]; then
  [ -d VAL ] || git clone -q https://github.com/KCL-Planning/VAL.git
  (cd VAL && git checkout -q $VAL_COMMIT && cmake -S . -B build -DCMAKE_BUILD_TYPE=Release > /tmp/val.log \
     && cmake --build build -j "$(nproc)" --target Validate >> /tmp/val.log) || { tail -30 /tmp/val.log; exit 1; }
  cp VAL/build/bin/Validate $PREFIX/bin/ && cp VAL/build/bin/lib*.so /usr/local/lib/ && ldconfig
fi

{
  echo "panino ipc2026-numeric/team-3 $(git -C team-3 rev-parse HEAD) jar $(sha256sum team-3/src/jpddlplus-private/jpddlplus.jar | cut -d' ' -f1)"
  echo "java $(java -version 2>&1 | head -1)"
  echo "val $VAL_COMMIT"
  echo "python $(python3 -c 'import platform; print(platform.python_version())')"
} | tee -a $PREFIX/VERSIONS
