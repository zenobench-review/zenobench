#!/usr/bin/env bash
# Run dae / daemo in the container on one instance.
# usage: run.sh <label> <binary: dae|daemo> <build: debug|release> <domain.pddl> <instance.pddl> <max-seconds> <seed> [extra options...]
# Paths are relative to the folder two levels up (mounted read-only at /spike).
# Outputs go to results/dae/runs/<label>/.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
spike="$(cd "$here/../.." && pwd)"
image="${DAE_IMAGE:-dae-spike:arm64}"

label="$1"; bin="$2"; build="$3"; domain="$4"; instance="$5"; secs="$6"; seed="$7"; shift 7
out="$spike/results/dae/runs/$label"
mkdir -p "$out"

cmd=(/opt/descarwin/$build/dae/$bin
     --domain="/spike/$domain" --instance="/spike/$instance"
     --seed="$seed" --max-seconds="$secs"
     --plan-file=/run/plan.soln --out-dir=/run/arch --status=/run/run.status
     --verbose=progress "$@")

{
  echo "# image: $image ($(docker image inspect "$image" --format '{{.Id}} {{.Architecture}}'))"
  echo "# date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "# (in the container, cwd /run; outputs copied to /out = results/dae/runs/$label)"
  echo "${cmd[*]}"
} > "$out/command.txt"

start=$(date +%s)
# Outputs stay in the container until the end: writing them to a macOS bind mount is slow.
# --max-seconds counts CPU seconds only, hence the wall-clock timeout.
# results/dae is mounted, not the run folder: Docker Desktop may fail to bind-mount a new folder.
docker run --rm -v "$spike:/spike:ro" -v "$spike/results/dae:/res" "$image" bash -c '
  mkdir -p /run "$1" && cd /run && ln -s "$1" /out; shift
  guard=$1; shift
  /usr/bin/time -v -o /run/time.txt timeout -s INT -k 30 "$guard" "$@" > /run/stdout.log 2> /run/stderr.log
  rc=$?
  tar czf /out/arch.tar.gz -C /run arch 2>/dev/null
  cp /run/plan.soln* /run/run.status /run/stdout.log /run/stderr.log /run/time.txt /out/ 2>/dev/null
  exit $rc' _ "/res/runs/$label" $((secs * 6 + 300)) "${cmd[@]}"
rc=$?
end=$(date +%s)
echo "exit=$rc wall=$((end - start))s" | tee "$out/exit.txt"
