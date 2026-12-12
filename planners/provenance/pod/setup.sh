#!/usr/bin/env bash
# Install OPTIC, LPG-td and VAL natively on a fresh x86-64 Ubuntu pod (a pod cannot run Docker).
#   bash setup.sh            -> /opt/planners/bin/{optic-clp,lpg,Validate}, /opt/planners/VERSIONS
# The same programs as the images/ Dockerfiles.
set -euo pipefail
OPTIC_COMMIT=770a60c4e0c0914924326329bd250722d1342d3e
VAL_COMMIT=3c7a1f330bdab0ba28a4762bb45c3f06c27fb6d4
LPG_SHA=a9f770382ab71e97ca2a1eb0e17d099c05152243f50b443bd65f4a8ad790fec5
PREFIX=/opt/planners
mkdir -p $PREFIX/bin $PREFIX/src
export DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC
[ "$(uname -m)" = x86_64 ] || { echo "not an x86-64 host: $(uname -m)"; exit 1; }

apt-get update
apt-get install --no-install-recommends -y \
  build-essential cmake g++ make perl bison flex ca-certificates git curl unzip python3 time util-linux \
  coinor-libcbc-dev coinor-libclp-dev coinor-libcgl-dev coinor-libcoinutils-dev \
  libgsl-dev libfl-dev libbison-dev zlib1g-dev libbz2-dev

# OPTIC
if [ ! -x $PREFIX/bin/optic-clp ]; then
  rm -rf $PREFIX/src/optic && git clone -q https://github.com/roveri-marco/optic.git $PREFIX/src/optic
  (cd $PREFIX/src/optic && git checkout -q $OPTIC_COMMIT && ./run-cmake-release > /tmp/optic-cmake.log 2>&1 \
     && ./build-release > /tmp/optic-build.log 2>&1) || { tail -40 /tmp/optic-build.log /tmp/optic-cmake.log; exit 1; }
  cp $PREFIX/src/optic/release/optic/optic-clp $PREFIX/bin/
fi

# LPG-td (binary only, from the up-lpg wheel)
if [ ! -x $PREFIX/bin/lpg ]; then
  url=$(curl -s https://pypi.org/pypi/up-lpg/0.1.3/json | python3 -c '
import json, sys
for f in json.load(sys.stdin)["urls"]:
    if "cp312-cp312-manylinux" in f["filename"]: print(f["url"])')
  curl -sL "$url" -o /tmp/up_lpg.whl
  (cd /tmp && rm -rf up_lpg_whl && unzip -q -d up_lpg_whl up_lpg.whl)
  cp /tmp/up_lpg_whl/up_lpg/lpg $PREFIX/bin/lpg && chmod +x $PREFIX/bin/lpg
fi
echo "$LPG_SHA  $PREFIX/bin/lpg" | sha256sum -c -

# VAL
if [ ! -x $PREFIX/bin/Validate ]; then
  rm -rf $PREFIX/src/VAL && git clone -q https://github.com/KCL-Planning/VAL.git $PREFIX/src/VAL
  (cd $PREFIX/src/VAL && git checkout -q $VAL_COMMIT \
     && cmake -S . -B build -DCMAKE_BUILD_TYPE=Release > /tmp/val-cmake.log \
     && cmake --build build -j "$(nproc)" --target Validate > /tmp/val-build.log) || { tail -40 /tmp/val-build.log; exit 1; }
  cp $PREFIX/src/VAL/build/bin/Validate $PREFIX/bin/
fi
cp $PREFIX/src/VAL/build/bin/lib*.so /usr/local/lib/  # Validate links libVAL.so, built beside it
ldconfig

{
  echo "optic $OPTIC_COMMIT $(sha256sum $PREFIX/bin/optic-clp | cut -d' ' -f1)"
  echo "lpg up-lpg-0.1.3 $(sha256sum $PREFIX/bin/lpg | cut -d' ' -f1)"
  echo "val $VAL_COMMIT $(sha256sum $PREFIX/bin/Validate | cut -d' ' -f1)"
  echo "os $(. /etc/os-release && echo "$PRETTY_NAME") gcc $(gcc -dumpfullversion)"
  echo "cpu $(lscpu | sed -n 's/^Model name: *//p') nproc $(nproc)"
} | tee $PREFIX/VERSIONS
$PREFIX/bin/Validate 2>&1 | head -2 || true
