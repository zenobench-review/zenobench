#!/usr/bin/env bash
# Launch the batch in parallel (one container per run), then extract the fronts.
# debugO2: only non-NDEBUG builds print the final archive.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../.."
O=results/dae/original-instances/zenoMiniMulti
OD=$O/domain-zeno-time-miniRisk.pddl
AC=docker/dae/domains/domain-action-costs.pddl
B=debugO2

# label | domain | instance | seconds | seed
runs=(
"mo-orig-zeno3-s1|$OD|$O/zeno3eMiniMulti.pddl|60|1"
"mo-orig-zeno3-s2|$OD|$O/zeno3eMiniMulti.pddl|60|2"
"mo-orig-zeno3-s3|$OD|$O/zeno3eMiniMulti.pddl|60|3"
"mo-orig-zeno3-s1-300s|$OD|$O/zeno3eMiniMulti.pddl|300|1"
"mo-orig-zeno6-s1-300s|$OD|$O/zeno6eMiniMulti.pddl|300|1"
"mo-ours-fluents-mzt3-s1|instances/domain.pddl|instances/mzt3.pddl|60|1"
"mo-ours-ac-mzt3-s1|$AC|instances/mzt3.pddl|60|1"
"mo-ours-ac-mzt3-s2|$AC|instances/mzt3.pddl|60|2"
"mo-ours-ac-mzt3-s3|$AC|instances/mzt3.pddl|60|3"
"mo-ours-ac-mzt3-s1-300s|$AC|instances/mzt3.pddl|300|1"
"mo-ours-ac-mzt6-s1-300s|$AC|instances/mzt6.pddl|300|1"
)
for r in "${runs[@]}"; do
  IFS='|' read -r label dom ins secs seed <<< "$r"
  bash docker/dae/run.sh "$label" daemo "$B" "$dom" "$ins" "$secs" "$seed" > "results/dae/logs/run-$label.txt" 2>&1 &
done
wait
for r in "${runs[@]}"; do
  IFS='|' read -r label dom ins secs seed <<< "$r"
  case "$ins" in *3*) fr=results/dae/fronts/zeno3.txt;; *) fr=results/dae/fronts/zeno6.txt;; esac
  echo "$(cat results/dae/runs/$label/exit.txt) :: $(python3 docker/dae/extract.py results/dae/runs/$label "$ins" "$fr")"
done | tee results/dae/summary.txt
