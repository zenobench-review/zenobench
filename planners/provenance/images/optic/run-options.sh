#!/usr/bin/env bash
# OPTIC search switches on a few variants of one instance.
#   bash docker/optic/run-options.sh <instance> <wall-seconds>
# Logs -> results/optic/options/<variant>__<tag>.log
set -u
INST=$1; T=$2
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
one() {
  v=$1; tag=$2; shift 2
  docker run --rm --cpus 1 --memory 4g --memory-swap 4g \
    -v "$ROOT/instances:/work/instances:ro" -v "$ROOT/problems:/work/problems:ro" \
    -v "$ROOT/results/optic/options:/out" b3-optic bash -c "
      timeout -s KILL $T optic-clp $* /work/instances/domain.pddl /work/problems/$v.pddl > /out/${v}__$tag.log 2>&1"
  echo "$v $tag: best metric $(grep -o 'Plan found with metric [0-9.]*' "$ROOT/results/optic/options/${v}__$tag.log" | tail -1 | grep -o '[0-9.]*$'), plans $(grep -c 'Plan found' "$ROOT/results/optic/options/${v}__$tag.log")"
}
export -f one; export ROOT T
for v in $INST-time $INST-cost $INST-w05; do
  echo "$v default"; echo "$v E -E"; echo "$v cS -c -S"; echo "$v EcS -E -c -S"; echo "$v h -h"; echo "$v T -T"; echo "$v Eh -E -h"
done | xargs -P 7 -L1 bash -c 'one "$@"' _
