# The clock encoding of MultiZenoTravel

Private. Status: **proof written, to be reviewed** (not yet checked by a second reader, not formalised).
Evidence: experiments/b4-numeric-spike (exact on every front point Tyr finished, every plan valid under VAL
for the temporal domain).

The suite's numeric baselines and its independent check of small-band fronts read MultiZenoTravel through
this encoding, because the planners of the 2023 and 2026 numeric tracks accept PDDL 2.1 level 1 only (no
durative actions). It is `experiments/b4-numeric-spike/domain-clock.pddl` with `encode.py`.

## Setting

The temporal domain (solver `pddl/multi-zeno-travel.pddl`): planes A and persons P start at C_I and
must all reach C_G; `fly(a, x, y)` is a durative action of duration d(x, y) on a route, which adds c(y) to the
cost at its end; `board(p, a, z)` and `debark(p, a, z)` are instantaneous; a plane carries at most one person
(`libre`). A plan is a set of actions with start times; its makespan is the time its last action ends. As in
the solver, makespans are taken in the limit ε → 0 of PDDL 2.1's separation: instantaneous actions may share a
time, and the plan then fixes their order.

The clock task T_M, for a bound M ≥ 0: the same objects, facts and goal; a clock k_a per plane and k_p per
person, all 0 at the start; a horizon M.
- `fly(a, x, y)`: the temporal action's propositional conditions and effects, the condition k_a + d(x, y) ≤ M,
  and the effects k_a += d(x, y), cost += c(y).
- `debark(p, a, z)`: as in the temporal domain, and k_p := k_a.
- `board-now(p, a, z)`: as `board`, with the condition k_a ≥ k_p.
- `board-wait(p, a, z)`: as `board`, with the condition k_p > k_a and the effect k_a := k_p.
- Goal: the temporal goal and k_a ≤ M for every plane. Metric: minimise the cost.

## Proposition

For every M ≥ 0, the least cost of a plan of T_M equals the least cost of a temporal plan of makespan at
most M (and one exists exactly when the other does). Plans correspond with the same multiset of flights.

**(i) From T_M to the temporal domain.** Let σ be a plan of T_M. Give each action a time: `fly(a, ·, ·)` starts
at the value of k_a just before it; `board` (either form) and `debark` happen at the value of k_a just after
them. Keep σ's order among actions at equal times.
- Along the actions of one plane, these times never decrease, since k_a only increases (`fly` adds a duration
  d ≥ 0; `board-wait` raises k_a). Each `fly` ends at the new k_a, no later than the next action of that plane.
- Along the actions of one person, the times never decrease: `debark` sets k_p to its time, and the next
  `board` of that person happens at max(k_a, k_p) ≥ k_p.
- Every fact of the domain belongs to one plane or one person, or to a pair (`in p a`), and changes only through
  actions on that plane or person. Restricted to any plane or person, the timed plan executes its actions in
  σ's order, so every condition holds at its time exactly as it held in σ. Two planes interact only through a
  person, whose actions keep σ's order.

The timed plan is therefore a temporal plan (in the ε → 0 limit, separating equal times by ε in σ's order) with
the same flights, hence the same cost. Its makespan is the largest final k_a: every action ends at a value of
its plane's clock, which never exceeds that plane's final clock, and the goal bounds those by M.

**(ii) From the temporal domain to T_M.** Let π be a temporal plan of makespan at most M. Order its actions by
start time, with π's own order among equal times, giving a sequence σ. Every plane and every person sees its
own actions in the same order in σ as in π, so σ's propositional conditions hold by the argument of (i). For the
clocks, show by induction along σ that each clock is at most the time of the action that set it in π:
- k_a after `fly` = (k_a before) + d ≤ (start of the flight) + d = its end, since k_a before is at most the end
  of a's previous action, which is at most the start of this flight;
- after `board`, k_a = max(k_a before, k_p) where k_p is the time of the person's last `debark`, which precedes
  this boarding in π; both are at most the boarding time;
- after `debark`, k_p = k_a ≤ the debarking time.

Exactly one boarding form applies at each `board` (k_a ≥ k_p or k_p > k_a). The condition of each `fly` holds:
k_a + d is at most the end of that flight in π, at most π's makespan, at most M. The goal's clock bounds hold for
the same reason, and σ has π's flights, hence its cost.

(i) and (ii) map plans to plans of the same cost in both directions, which proves the proposition. ∎

## Notes

- Without the horizon in `fly`, a flight between two cities of cost 0 (the hubs) can be repeated at no cost
  while a clock grows, so the state space of the task is infinite and a blind A* does not terminate (observed in
  the spike). With it, every clock lies in a finite set of sums of durations bounded by M.
- The proof uses only that planes share no resource but persons. A variant of the domain with city capacities or
  shared runways would break (i).
- What the encoding is used for: one task answers "least cost of a plan of makespan ≤ M", the ε-constraint
  question of the front. An optimal numeric planner evaluates it at every front makespan M_i (the answer must be
  C_i) and at M_1 − 1 (no plan): an exact front check independent of the solver and of both certificate checkers.
