#!/usr/bin/env bash
# Effect of the YAHSP node budget b_max with default and tuned EA parameters. zeno3e, seed 1, 60 CPU s.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../.."
O=results/dae/original-instances/zenoMiniMulti
T="--popSize=30 --proba-cross=0.2 --proba-mut=0.2 --w-addatom=7 --w-addgoal=10 --w-delatom=5 --w-delgoal=5 --proba-change=1.0 --proba-del-atom=1.0 --radius=5"
labels=()
for b in 100 1000 10000; do
  l="bmax-orig-zeno3-default-b$b-s1"; labels+=("$l")
  bash docker/dae/run.sh "$l" daemo debugO2 $O/domain-zeno-time-miniRisk.pddl $O/zeno3eMiniMulti.pddl 60 1 --bmax-fixed=$b > "results/dae/logs/run-$l.txt" 2>&1 &
  l="bmax-orig-zeno3-tuned-b$b-s1"; labels+=("$l")
  bash docker/dae/run.sh "$l" daemo debugO2 $O/domain-zeno-time-miniRisk.pddl $O/zeno3eMiniMulti.pddl 60 1 --bmax-fixed=$b $T > "results/dae/logs/run-$l.txt" 2>&1 &
done
wait
for l in "${labels[@]}"; do
  echo "$(cat results/dae/runs/$l/exit.txt) :: $(python3 docker/dae/extract.py results/dae/runs/$l $O/zeno3eMiniMulti.pddl results/dae/fronts/zeno3.txt)"
  echo "    last log line: $(grep '^Eval' results/dae/runs/$l/stderr.log | tail -1 | cut -c1-110)"
done | tee results/dae/summary-bmax.txt
