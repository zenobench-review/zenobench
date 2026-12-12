#!/bin/bash
# Inside the mzt-val container, from /work: validate-flat.sh DIR [TOLERANCE]
# For plan files named <variant>[-sN].<k>.plan: validates each against problems/<variant>.pddl
# and the original domain. Prints the counts and the first invalid plans.
tol=${2:-0.001}; ok=0; bad=0; first=""
for plan in $1/*.plan; do
  v=$(basename $plan .plan); v=${v%.*}; v=$(echo $v | sed -E 's/-s[0-9]+$//')
  if Validate -t $tol instances/domain.pddl problems/$v.pddl $plan 2>&1 | grep -q "Plan valid"; then
    ok=$((ok+1))
  else
    bad=$((bad+1)); [ $bad -le 5 ] && first="$first $plan"
  fi
done
echo "VAL $(cut -c1-10 /VAL_COMMIT), tolerance $tol: $ok valid, $bad invalid in $1"
[ -n "$first" ] && echo "first invalid:$first"
exit 0
