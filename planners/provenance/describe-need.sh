#!/usr/bin/env bash
# Describe only the development candidates bundle.py lists as needed (BUNDLE.need), in seed order of their
# cells, writing their records into the development pool ROOT; then run bundle.py again until it picks every
# cell. The rest of the pool stays undescribed: the first certified candidate of a cell does not depend on
# the later ones.
#   bash describe-need.sh ROOT BUNDLE ZENO ZENO_CHECK DOMAIN [LADDER STEP ...]
set -eu
ROOT=$1; BUNDLE=$2; ZENO=$3; CHECK=$4; DOMAIN=$5; shift 5
HERE=$(cd "$(dirname "$0")" && pwd)
POOL=$HERE/../pool
SUB=$ROOT.sub
LADDER=(); [ $# -gt 0 ] && LADDER=(--ladder "$@")
for round in $(seq 1 20); do
  if python3 "$HERE/bundle.py" "$ROOT" "$BUNDLE" --zeno "$ZENO" --domain "$DOMAIN" "${LADDER[@]}"; then
    echo "bundle complete after $((round - 1)) description rounds"; exit 0
  fi
  NEED=$BUNDLE.need
  rm -rf "$SUB" && mkdir -p "$SUB"
  for d in instances describe certificates statsjson; do mkdir -p "$ROOT/$d"; ln -s "$ROOT/$d" "$SUB/$d"; done
  cp "$ROOT/limits.json" "$SUB/"
  python3 - "$ROOT/index.tsv" "$NEED" "$SUB/index.tsv" <<'PY'
import sys
src, need, out = sys.argv[1:]
want = set(open(need).read().split())
lines = open(src).read().splitlines()
keep = [lines[0]] + [l for l in lines[1:] if l.split("\t", 1)[0] in want]
open(out, "w").write("\n".join(keep) + "\n")
print(f"round: describing {len(keep) - 1} candidates", flush=True)
PY
  (cd "$POOL" && nice python3 build_pool.py describe "$SUB" --zeno "$ZENO" --check "$CHECK" --workers "${WORKERS:-6}")
  cat "$SUB/memwrap.log" >> "$ROOT/memwrap.log" 2>/dev/null || true
done
echo "bundle still incomplete after 20 rounds"; exit 1
