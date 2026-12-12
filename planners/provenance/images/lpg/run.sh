#!/usr/bin/env bash
# Run LPG-td 1.4 on every single-objective variant of one instance, seeds 1..3.
#   bash docker/lpg/run.sh <instance> <seconds> [parallel-jobs] [domain-file] [outdir] [variants-regex]
# One container per run: 1 CPU, 4 GB, -cputime T and a wall limit of T s (the one that fires, exit=137).
# -n 100 keeps improving until the limit; each plan goes to <outdir>/<variant>-s<seed>_<k>.SOL.
# Extra LPG options: LPG_EXTRA (e.g. LPG_EXTRA='-restarts 100000').
set -u
INST=$1; T=$2; P=${3:-6}
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
DOM=${4:-docker/lpg/domain-lpg.pddl}
OUT=${5:-results/lpg/raw}
RX=${6:-.}
mkdir -p "$ROOT/$OUT"
LPG=/usr/local/lib/python3.12/site-packages/up_lpg/lpg
one() {
  v=$1; s=$2
  docker run --rm --cpus 1 --memory 4g --memory-swap 4g \
    -v "$ROOT:/work:ro" -v "$ROOT/$OUT:/out" b3-lpg bash -c "
      cd /out
      a=\$(date +%s.%N)
      timeout -s KILL $T $LPG -o /work/$DOM -f /work/problems/$v.pddl -n 100 -seed $s -cputime $T ${LPG_EXTRA:-} -out $v-s$s > $v-s$s.log 2>&1
      rc=\$?
      b=\$(date +%s.%N)
      echo \"; RUNNER exit=\$rc wall=\$(awk -v a=\$a -v b=\$b 'BEGIN{print b-a}') limit=$T cmd='lpg -o $DOM -f problems/$v.pddl -n 100 -seed $s -cputime $T ${LPG_EXTRA:-} -out $v-s$s'\" >> $v-s$s.log" 2>/dev/null
  echo "done $v seed $s"
}
export -f one; export ROOT T DOM OUT LPG LPG_EXTRA
for v in $(ls "$ROOT/problems" | grep "^$INST-" | grep -E "$RX" | sed 's/\.pddl$//'); do
  for s in 1 2 3; do echo "$v $s"; done
done | xargs -P "$P" -L1 bash -c 'one $0 $1'
