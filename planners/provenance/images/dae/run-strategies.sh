#!/usr/bin/env bash
# The other YAHSP search strategies of daemo on zeno3 (original and ours), 60 s, seed 1.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../.."
O=results/dae/original-instances/zenoMiniMulti
for st in cost makespan-add makespan-max length random flip-goal; do
  bash docker/dae/run.sh "strat-orig-zeno3-$st-s1" daemo debugO2 $O/domain-zeno-time-miniRisk.pddl $O/zeno3eMiniMulti.pddl 60 1 --strategy=$st > "results/dae/logs/run-strat-orig-zeno3-$st.txt" 2>&1 &
  bash docker/dae/run.sh "strat-ours-ac-mzt3-$st-s1" daemo debugO2 docker/dae/domains/domain-action-costs.pddl instances/mzt3.pddl 60 1 --strategy=$st > "results/dae/logs/run-strat-ours-ac-mzt3-$st.txt" 2>&1 &
done
wait
for st in cost makespan-add makespan-max length random flip-goal; do
  echo "$(cat results/dae/runs/strat-orig-zeno3-$st-s1/exit.txt) :: $(python3 docker/dae/extract.py results/dae/runs/strat-orig-zeno3-$st-s1 $O/zeno3eMiniMulti.pddl results/dae/fronts/zeno3.txt)"
  echo "$(cat results/dae/runs/strat-ours-ac-mzt3-$st-s1/exit.txt) :: $(python3 docker/dae/extract.py results/dae/runs/strat-ours-ac-mzt3-$st-s1 instances/mzt3.pddl results/dae/fronts/zeno3.txt)"
done | tee results/dae/summary-strategies.txt
