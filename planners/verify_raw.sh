#!/usr/bin/env bash
# Score the packed planner runs again and compare with the committed results.
#   bash verify_raw.sh SOLVER [PACK]
# pods.md is not compared: it reads the pods' env.txt, which the pack leaves out.
set -euo pipefail
SOLVER="$(cd "$1" && pwd)"
PACK="$(cd "$(dirname "${2:-raw-pack/raw-v1.tar.xz}")" && pwd)/$(basename "${2:-raw-pack/raw-v1.tar.xz}")"
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here"
W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT
# The pack is committed in parts under 15 MB (PACK.part-00, -01, ...); joined, it has the sha256 of PACK.sha256.
if [ -f "$PACK" ]; then cp "$PACK" "$W/raw-v1.tar.xz"; else cat "$PACK".part-* > "$W/raw-v1.tar.xz"; fi
(cd "$W" && sed 's/  .*$/  raw-v1.tar.xz/' "$PACK.sha256" | shasum -a 256 -c -)
tar -xJf "$W/raw-v1.tar.xz" -C "$W"
outs=$(sed "s|^|$W/raw-v1/|" "$W/raw-v1/ORDER")
SCORE="$SOLVER/../tools/score_front.py"
python3 eval_bundle.py ../benchmark "$W/bundle" --domain "$SOLVER/pddl/multi-zeno-travel.pddl" --shards 1
python3 collect.py "$W/bundle" $outs --score "$SCORE" --results "$W/retimed" --retimed
python3 collect.py "$W/bundle" $outs --score "$SCORE" --results "$W/printed"
for s in 1 2 3; do
  python3 collect.py "$W/bundle" $outs --score "$SCORE" --results "$W/seeds/s$s" --retimed --planners lpg,dae --seed $s
done
python3 handover_points.py "$W/bundle" $outs --results "$W/handover"
python3 planner_points.py "$W/bundle" $outs --results "$W/points"
fail=0
check() {  # committed file, regenerated file
  if cmp -s "$1" "$2"; then echo "same      $1"; else echo "DIFFERENT $1"; fail=1; fi
}
for f in retimed/instances.tsv retimed/summary.md printed/instances.tsv printed/summary.md \
         seeds/s1/instances.tsv seeds/s2/instances.tsv seeds/s3/instances.tsv \
         handover/handover_points.tsv points/points.tsv; do
  check "results/$f" "$W/$f"
done
check results/runs.tsv "$W/retimed/runs.tsv"
[ $fail = 0 ] && echo "verify_raw: every committed result is reproduced from the pack" || { echo "verify_raw: differences"; exit 1; }
