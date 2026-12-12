#!/usr/bin/env bash
# Seeds 2 and 3 of the default-parameter runs at 300 CPU s (seed 1 is in run-all.sh).
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../.."
O=results/dae/original-instances/zenoMiniMulti
OD=$O/domain-zeno-time-miniRisk.pddl
AC=docker/dae/domains/domain-action-costs.pddl
runs=()
for s in 2 3; do
  runs+=("mo-orig-zeno3-s$s-300s|$OD|$O/zeno3eMiniMulti.pddl|$s|zeno3")
  runs+=("mo-orig-zeno6-s$s-300s|$OD|$O/zeno6eMiniMulti.pddl|$s|zeno6")
  runs+=("mo-ours-ac-mzt3-s$s-300s|$AC|instances/mzt3.pddl|$s|zeno3")
  runs+=("mo-ours-ac-mzt6-s$s-300s|$AC|instances/mzt6.pddl|$s|zeno6")
done
for r in "${runs[@]}"; do
  IFS='|' read -r label dom ins seed fr <<< "$r"
  bash docker/dae/run.sh "$label" daemo debugO2 "$dom" "$ins" 300 "$seed" > "results/dae/logs/run-$label.txt" 2>&1 &
done
wait
for r in "${runs[@]}"; do
  IFS='|' read -r label dom ins seed fr <<< "$r"
  echo "$(cat results/dae/runs/$label/exit.txt) :: $(python3 docker/dae/extract.py results/dae/runs/$label "$ins" results/dae/fronts/$fr.txt)"
  echo "    $(python3 docker/dae/anygen.py results/dae/runs/$label results/dae/fronts/$fr.txt)"
done | tee results/dae/summary-default-seeds23.txt
