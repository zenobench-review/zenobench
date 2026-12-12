#!/usr/bin/env bash
# ParamILS-tuned parameters for IBEA_H on MultiZeno6 (LION 2013, "Best parameters for DaE_YAHSP on MULTIZENO6").
# --bmax-ratio=0.04: with popSize 30 the default 0.01 leaves b_max at 0 and every plan infeasible.
# Image built with PATCH_DUALIBEA=1.
# 3 seeds, 300 CPU s.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../.."
O=results/dae/original-instances/zenoMiniMulti
OD=$O/domain-zeno-time-miniRisk.pddl
AC=docker/dae/domains/domain-action-costs.pddl
T="--popSize=30 --proba-cross=0.2 --proba-mut=0.2 --w-addatom=7 --w-addgoal=10 --w-delatom=5 --w-delgoal=5 --proba-change=1.0 --proba-del-atom=1.0 --radius=5 --strategy=flip-decomposition --proba-strategy=0.5 --bmax-ratio=0.04"
SECS="${SECS:-300}"
runs=()
for s in 1 2 3; do
  runs+=("fixtuned-orig-zeno3-s$s|$OD|$O/zeno3eMiniMulti.pddl|$s|zeno3")
  runs+=("fixtuned-orig-zeno6-s$s|$OD|$O/zeno6eMiniMulti.pddl|$s|zeno6")
  runs+=("fixtuned-ours-ac-mzt3-s$s|$AC|instances/mzt3.pddl|$s|zeno3")
  runs+=("fixtuned-ours-ac-mzt6-s$s|$AC|instances/mzt6.pddl|$s|zeno6")
done
for r in "${runs[@]}"; do
  IFS='|' read -r label dom ins seed fr <<< "$r"
  DAE_IMAGE=dae-spike:arm64-ibeafix bash docker/dae/run.sh "$label" daemo debugO2 "$dom" "$ins" "$SECS" "$seed" $T > "results/dae/logs/run-$label.txt" 2>&1 &
done
wait
for r in "${runs[@]}"; do
  IFS='|' read -r label dom ins seed fr <<< "$r"
  echo "$(cat results/dae/runs/$label/exit.txt) :: $(python3 docker/dae/extract.py results/dae/runs/$label "$ins" results/dae/fronts/$fr.txt)"
  echo "    $(python3 docker/dae/anygen.py results/dae/runs/$label results/dae/fronts/$fr.txt)"
done | tee results/dae/summary-tuned-fixed.txt
