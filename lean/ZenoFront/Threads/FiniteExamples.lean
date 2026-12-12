/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Threads.Finite
public import ZenoFront.Threads.Examples

/-!
# Makespans and a front computed by the kernel
-/

@[expose] public section

namespace ZenoFront.ThreadExamples

namespace Shuttle

theorem config_makespanLP : config.makespanLP net = (8 : ℕ) := by decide +kernel

theorem config_makespan : config.makespan net = (8 : ℕ) :=
  config_valid.makespan_eq_makespanLP.trans config_makespanLP

set_option maxRecDepth 1000000 in
/-- The front of the `224` configurations for one plane and one route. -/
theorem threadFront_one : threadFront net c 1 1 = [(3, 12)] := by decide +kernel

theorem isParetoFront_one : IsParetoFront (achievable net c (1 + 1) 1) [(3, 12)] :=
  threadFront_one ▸ isParetoFront_achievable_threadFront net_aTri net_positive c

end Shuttle

namespace TwoThreads

theorem config_makespanLP : config.makespanLP net = (22 : ℕ) := by decide +kernel

theorem config_makespan : config.makespan net = (22 : ℕ) :=
  config_valid.makespan_eq_makespanLP.trans config_makespanLP

end TwoThreads

end ZenoFront.ThreadExamples
