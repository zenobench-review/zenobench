#!/bin/bash
# Inside the mzt-val container, from /work: validate.sh DIR
# Validates every DIR/<variant>.plan* against problems/<variant>.pddl with epsilon 0.001.
ok=0; bad=0
for plan in $1/*.plan*; do
  v=$(basename $plan); v=${v%%.plan*}
  if Validate -t 0.001 instances/domain.pddl problems/$v.pddl $plan 2>&1 | grep -q "Plan valid"; then
    ok=$((ok+1))
  else
    bad=$((bad+1)); echo "INVALID $plan"
  fi
done
echo "VAL $(cat /VAL_COMMIT | cut -c1-10): $ok valid, $bad invalid in $1"
