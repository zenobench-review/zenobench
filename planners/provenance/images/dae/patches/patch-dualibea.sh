#!/bin/sh
# Guard moeoExpBinaryIndicatorBasedDualFitnessAssignment::setup() against an empty population.
set -e
f=/opt/paradiseo/moeo/src/fitness/moeoExpBinaryIndicatorBasedDualFitnessAssignment.h
n=$(grep -n "void setup(const eoPop < MOEOT > & _pop)" "$f" | cut -d: -f1)
[ -n "$n" ]
sed -i "$((n + 1))a\\        if( _pop.size() == 0 ) { return; } // spike patch: nothing to bound" "$f"
sed -n "${n},$((n + 3))p" "$f"
