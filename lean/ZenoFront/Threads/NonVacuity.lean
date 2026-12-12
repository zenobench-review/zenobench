/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Threads.Examples
public import ZenoFront.Examples.Shuttle

/-!
# The thread theorem on the shuttle instance

Its hypotheses hold on a feasible plan that flies an empty central flight between crossed cities.
-/

@[expose] public section

namespace ZenoFront.Shuttle

theorem net_positive : net.Positive :=
  ThreadExamples.positive_of_forall_mem (by decide +kernel)

/-- The shuttle plan gives a valid one-route configuration, in `C_G` by `8`, of cost at most 15. -/
theorem exists_threadConfig : ∃ K : ThreadConfig 2 2 1, K.Valid ∧ ∃ dep,
    K.IsTimetable net dep ∧ K.arrival net dep ≤ 8 ∧ K.cost c ≤ 15 := by
  obtain ⟨K, hK, dep, hdep, harr, hland⟩ :=
    Feasible.exists_threadConfig (p := 2) (r := 1) net_ATri net_positive
      (plan_feasible dc rfl)
  refine ⟨K, hK, dep, hdep, by rwa [plan_makespan] at harr, ?_⟩
  have := cost_le_planCost_of_le_planLandings hland c
  rwa [plan_cost] at this

/-- The point `(15, 8)` of the front is a minimal point of the thread configurations. -/
theorem minimal_threadPoints : Minimal (· ∈ threadPoints net c 2 1) ((15, 8) : ℕ × ℕ) :=
  (minimal_achievable_iff_threadPoints (p := 2) (r := 1) net_ATri net_positive c _).mp
    (front_point net_ATri.hub2 rfl)

/-- The route `C_G → 2 → 1 → C_I`, blocks `(e₃, e₁)` and `(e₂)`, a connection through city 2. -/
def threadConfig : ThreadConfig 2 2 1 where
  route := fun _ => [1, 0]
  block := ![[(0, 2), (0, 0)], [(0, 1)]]
  via := fun _ _ => 1

def threadDep : Fin 1 × ℕ → ℕ := ThreadExamples.ofTable [[6, 3, 1]]

theorem threadConfig_valid : threadConfig.Valid := by decide

theorem threadDep_isTimetable : threadConfig.IsTimetable net threadDep := by decide +kernel

theorem threadConfig_arrival : threadConfig.arrival net threadDep = 8 := by decide +kernel

theorem threadConfig_cost : threadConfig.cost c = 15 := by decide +kernel

theorem threadConfig_makespan : threadConfig.makespan net = (8 : ℕ) := by
  have hle := threadDep_isTimetable.makespan_le
  rw [threadConfig_arrival] at hle
  obtain ⟨M, hM⟩ := WithTop.ne_top_iff_exists.mp (ne_top_of_le_ne_top WithTop.coe_ne_top hle)
  obtain ⟨dep, hdep, harr⟩ := threadConfig.exists_isTimetable_of_makespan_eq hM.symm
  have hmem : ((15, M) : ℕ × ℕ) ∈ threadPoints net c 2 1 :=
    ⟨threadConfig, threadConfig_valid, dep, hdep, by rw [threadConfig_cost, harr]⟩
  rw [← hM] at hle ⊢
  have hM8 : M ≤ 8 := WithTop.coe_le_coe.mp hle
  have := minimal_threadPoints.2 hmem (Prod.mk_le_mk.mpr ⟨le_rfl, hM8⟩)
  have h8M : 8 ≤ M := (Prod.mk_le_mk.mp this).2
  obtain rfl : M = 8 := le_antisymm hM8 h8M
  rfl

end ZenoFront.Shuttle
