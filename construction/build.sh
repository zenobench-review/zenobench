#!/usr/bin/env bash
# Build the suite from the frozen list with the binaries that certified the pool.
set -euo pipefail
S=$(cd "$(dirname "$0")" && pwd)
# ZENO: the solver's build/release/zeno; ZENO_CHECK and ZENO_FRONT: its Lean zeno-check and zeno-front.
exec python3 "$S/build.py" "${OUT:-$S/v1}" --zeno "${ZENO:?}" \
  --check "${ZENO_CHECK:?}" --front "${ZENO_FRONT:?}" \
  --greedy "$S/calibration/runs/bin/greedy" --workers "${WORKERS:-8}" "$@"
