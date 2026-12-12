#!/usr/bin/env bash
# Run OPTIC on every single-objective variant of one instance.
#   bash docker/optic/run.sh <instance> <wall-seconds> [parallel-jobs]
# One container per run: 1 CPU, 4 GB (docker --memory and ulimit -v), wall limit by timeout(1).
# Log (the whole anytime stream) -> results/optic/logs/<variant>.log
set -u
INST=$1; T=$2; P=${3:-3}
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
mkdir -p "$ROOT/results/optic/logs"
one() {
  v=$1
  docker run --rm --cpus 1 --memory 4g --memory-swap 4g \
    -v "$ROOT/instances:/work/instances:ro" -v "$ROOT/problems:/work/problems:ro" \
    -v "$ROOT/results/optic/logs:/out" b3-optic bash -c "
      ulimit -v 4000000
      s=\$(date +%s.%N)
      timeout -s KILL $T optic-clp /work/instances/domain.pddl /work/problems/$v.pddl > /out/$v.log 2>&1
      rc=\$?
      e=\$(date +%s.%N)
      echo \"; RUNNER exit=\$rc wall=\$(echo \"\$e - \$s\" | bc -l 2>/dev/null || awk -v a=\$s -v b=\$e 'BEGIN{print b-a}') limit=$T cmd='optic-clp domain.pddl $v.pddl'\" >> /out/$v.log"
  echo "done $v"
}
export -f one; export ROOT T
ls "$ROOT/problems" | grep "^$INST-" | sed 's/\.pddl$//' | xargs -P "$P" -I{} bash -c 'one {}'
