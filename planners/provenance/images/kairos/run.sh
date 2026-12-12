#!/bin/bash
# Inside the mzt-kairos container, from /work:
#   run.sh OUT DOMAIN PROBDIR GLOB TIMEOUT THREADS JOBS [kairos options]
# Runs every PROBDIR/GLOB.pddl, JOBS at a time, and keeps every plan Kairos prints (anytime).
# Kairos ignores --seed, so there is one run per problem.
out=results/kairos/$1; domain=$2; dir=$3; glob=$4; timeout=$5; threads=$6; jobs=$7; shift 7
mkdir -p $out
one() {
  v=$(basename $1 .pddl); shift
  kairos solve "$domain" "$dir/$v.pddl" --timeout $timeout --threads $threads --memory ${KAIROS_MEMORY:-1500} -v \
    --output $out/$v.plan "$@" > /dev/null 2> $out/$v.log
  echo "$v exit $? $(grep -o 'solved ([a-z ]*)' $out/$v.log | tail -1)"
}
export -f one; export out domain dir timeout threads
ls $dir/$glob.pddl | xargs -P $jobs -I{} bash -c 'one {} "$@"' _ "$@"
