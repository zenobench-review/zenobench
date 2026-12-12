/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Threads.ConfigPax
public import ZenoFront.Threads.Extract
public import ZenoFront.Scheduled.NSFront

/-!
# The front for `t = p + r` is that of the thread configurations

Variants replace (AΔ) by `Network.WayShortest`, or positive flights by `Network.ZeroAcyclic`.
-/

@[expose] public section

namespace ZenoFront

variable {n p r : ℕ}

/-- The point of a valid thread configuration with a timetable is the point of a feasible plan. -/
theorem threadPoints_subset_achievable (N : Network n) (c : Fin n → ℕ) :
    threadPoints N c p r ⊆ achievable N c (p + r) p := by
  rintro _ ⟨K, hK, dep, hdep, rfl⟩
  obtain ⟨P, hP, hland, hmk⟩ := ThreadConfig.exists_plan hK hdep
  exact ⟨P, hP, by rw [planCost_eq_cost_planLandings, hland, hmk, ThreadConfig.cost]⟩

theorem Feasible.exists_threadConfig_of_wayShortest {N : Network n} (hW : N.WayShortest)
    (hZ : N.ZeroAcyclic) {P : Plan n (p + r) p} (hP : Feasible N P) :
    ∃ K : ThreadConfig n p r, K.Valid ∧ ∃ dep, K.IsTimetable N dep ∧
      K.arrival N dep ≤ planMakespan P ∧ K.landings ≤ planLandings P := by
  obtain ⟨hP', hnl, hmk, hland⟩ := hP.dropLoops
  obtain ⟨S, hS, hSland⟩ := hP'.exists_threadSys hZ hnl
  obtain ⟨S', hS', hN, hland'⟩ := ThreadSys.OK.exists_normal _ _ _ S rfl rfl rfl hS
  obtain ⟨K, hK, dep, hdep, harr, hKland⟩ := hS'.exists_threadConfig hW (hS'.flown_spec hN)
  exact ⟨K, hK, dep, hdep, harr.trans hmk, hKland.trans (hland'.trans (hSland ▸ hland))⟩

theorem Feasible.exists_threadConfig_of_zeroAcyclic {N : Network n} (hA : N.ATri)
    (hZ : N.ZeroAcyclic) {P : Plan n (p + r) p} (hP : Feasible N P) :
    ∃ K : ThreadConfig n p r, K.Valid ∧ ∃ dep, K.IsTimetable N dep ∧
      K.arrival N dep ≤ planMakespan P ∧ K.landings ≤ planLandings P :=
  hP.exists_threadConfig_of_wayShortest hA.wayShortest hZ

/-- Every feasible plan gives a valid thread configuration with a timetable that is no worse. -/
theorem Feasible.exists_threadConfig {N : Network n} (hA : N.ATri) (hpos : N.Positive)
    {P : Plan n (p + r) p} (hP : Feasible N P) :
    ∃ K : ThreadConfig n p r, K.Valid ∧ ∃ dep, K.IsTimetable N dep ∧
      K.arrival N dep ≤ planMakespan P ∧ K.landings ≤ planLandings P :=
  hP.exists_threadConfig_of_zeroAcyclic hA hpos.zeroAcyclic

theorem achievable_dominated_threadPoints_of_wayShortest {N : Network n} (hW : N.WayShortest)
    (hZ : N.ZeroAcyclic)
    (c : Fin n → ℕ) : ∀ y ∈ achievable N c (p + r) p, ∃ x ∈ threadPoints N c p r, x ≤ y := by
  rintro _ ⟨P, hP, rfl⟩
  obtain ⟨K, hK, dep, hdep, harr, hland⟩ := hP.exists_threadConfig_of_wayShortest hW hZ
  exact ⟨_, ⟨K, hK, dep, hdep, rfl⟩,
    Prod.le_def.mpr ⟨cost_le_planCost_of_le_planLandings hland c, harr⟩⟩

theorem achievable_dominated_threadPoints_of_zeroAcyclic {N : Network n} (hA : N.ATri)
    (hZ : N.ZeroAcyclic)
    (c : Fin n → ℕ) : ∀ y ∈ achievable N c (p + r) p, ∃ x ∈ threadPoints N c p r, x ≤ y :=
  achievable_dominated_threadPoints_of_wayShortest hA.wayShortest hZ c

/-- The point of a feasible plan is weakly dominated by that of a thread configuration. -/
theorem achievable_dominated_threadPoints {N : Network n} (hA : N.ATri) (hpos : N.Positive)
    (c : Fin n → ℕ) : ∀ y ∈ achievable N c (p + r) p, ∃ x ∈ threadPoints N c p r, x ≤ y :=
  achievable_dominated_threadPoints_of_zeroAcyclic hA hpos.zeroAcyclic c

theorem minimal_achievable_iff_threadPoints_of_wayShortest {N : Network n} (hW : N.WayShortest)
    (hZ : N.ZeroAcyclic)
    (c : Fin n → ℕ) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable N c (p + r) p) x ↔ Minimal (· ∈ threadPoints N c p r) x :=
  (minimal_iff_of_subset_of_dominated (threadPoints_subset_achievable N c)
    (achievable_dominated_threadPoints_of_wayShortest hW hZ c) x).symm

theorem minimal_achievable_iff_threadPoints_of_zeroAcyclic {N : Network n} (hA : N.ATri)
    (hZ : N.ZeroAcyclic)
    (c : Fin n → ℕ) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable N c (p + r) p) x ↔ Minimal (· ∈ threadPoints N c p r) x :=
  minimal_achievable_iff_threadPoints_of_wayShortest hA.wayShortest hZ c x

/-- The minimal points of the feasible plans are those of the thread configurations. -/
theorem minimal_achievable_iff_threadPoints {N : Network n} (hA : N.ATri) (hpos : N.Positive)
    (c : Fin n → ℕ) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable N c (p + r) p) x ↔ Minimal (· ∈ threadPoints N c p r) x :=
  minimal_achievable_iff_threadPoints_of_zeroAcyclic hA hpos.zeroAcyclic c x

theorem isParetoFront_achievable_iff_threadPoints_of_wayShortest {N : Network n}
    (hW : N.WayShortest)
    (hZ : N.ZeroAcyclic) (c : Fin n → ℕ) (F : List (ℕ × ℕ)) :
    IsParetoFront (achievable N c (p + r) p) F ↔ IsParetoFront (threadPoints N c p r) F :=
  (isParetoFront_iff_of_subset_of_dominated (threadPoints_subset_achievable N c)
    (achievable_dominated_threadPoints_of_wayShortest hW hZ c) F).symm

theorem isParetoFront_achievable_iff_threadPoints_of_zeroAcyclic {N : Network n} (hA : N.ATri)
    (hZ : N.ZeroAcyclic) (c : Fin n → ℕ) (F : List (ℕ × ℕ)) :
    IsParetoFront (achievable N c (p + r) p) F ↔ IsParetoFront (threadPoints N c p r) F :=
  isParetoFront_achievable_iff_threadPoints_of_wayShortest hA.wayShortest hZ c F

theorem isParetoFront_achievable_iff_threadPoints {N : Network n} (hA : N.ATri)
    (hpos : N.Positive) (c : Fin n → ℕ) (F : List (ℕ × ℕ)) :
    IsParetoFront (achievable N c (p + r) p) F ↔ IsParetoFront (threadPoints N c p r) F :=
  isParetoFront_achievable_iff_threadPoints_of_zeroAcyclic hA hpos.zeroAcyclic c F

theorem achievable_le_iff_threadPoints_of_wayShortest {N : Network n} (hW : N.WayShortest)
    (hZ : N.ZeroAcyclic)
    (c : Fin n → ℕ) (y : ℕ × ℕ) :
    (∃ x ∈ achievable N c (p + r) p, x ≤ y) ↔ ∃ x ∈ threadPoints N c p r, x ≤ y :=
  ⟨fun ⟨x, hx, hxy⟩ =>
      let ⟨x', hx', hle⟩ := achievable_dominated_threadPoints_of_wayShortest hW hZ c x hx
      ⟨x', hx', hle.trans hxy⟩,
    fun ⟨x, hx, hxy⟩ => ⟨x, threadPoints_subset_achievable N c hx, hxy⟩⟩

theorem achievable_le_iff_threadPoints_of_zeroAcyclic {N : Network n} (hA : N.ATri)
    (hZ : N.ZeroAcyclic)
    (c : Fin n → ℕ) (y : ℕ × ℕ) :
    (∃ x ∈ achievable N c (p + r) p, x ≤ y) ↔ ∃ x ∈ threadPoints N c p r, x ≤ y :=
  achievable_le_iff_threadPoints_of_wayShortest hA.wayShortest hZ c y

/-- `F(M)` is the least cost of a thread configuration with a timetable arriving by `M`. -/
theorem achievable_le_iff_threadPoints {N : Network n} (hA : N.ATri) (hpos : N.Positive)
    (c : Fin n → ℕ) (y : ℕ × ℕ) :
    (∃ x ∈ achievable N c (p + r) p, x ≤ y) ↔ ∃ x ∈ threadPoints N c p r, x ≤ y :=
  achievable_le_iff_threadPoints_of_zeroAcyclic hA hpos.zeroAcyclic c y

/-- Points (cost, makespan) of the valid configurations with a timetable. -/
def threadMakespanPoints (N : Network n) (c : Fin n → ℕ) (p r : ℕ) : Set (ℕ × ℕ) :=
  {x | ∃ K : ThreadConfig n p r, K.Valid ∧ K.makespan N = (x.2 : WithTop ℕ) ∧ K.cost c = x.1}

theorem threadMakespanPoints_subset (N : Network n) (c : Fin n → ℕ) :
    threadMakespanPoints N c p r ⊆ threadPoints N c p r := by
  rintro ⟨C, M⟩ ⟨K, hK, hM, hC⟩
  obtain ⟨dep, hdep, harr⟩ := K.exists_isTimetable_of_makespan_eq hM
  exact ⟨K, hK, dep, hdep, by rw [hC, harr]⟩

theorem threadPoints_dominated (N : Network n) (c : Fin n → ℕ) :
    ∀ y ∈ threadPoints N c p r, ∃ x ∈ threadMakespanPoints N c p r, x ≤ y := by
  rintro _ ⟨K, hK, dep, hdep, rfl⟩
  have hle := hdep.makespan_le
  obtain ⟨M, hM⟩ := WithTop.ne_top_iff_exists.mp (ne_top_of_le_ne_top WithTop.coe_ne_top hle)
  refine ⟨(K.cost c, M), ⟨K, hK, hM.symm, rfl⟩, Prod.le_def.mpr ⟨le_rfl, ?_⟩⟩
  rw [← hM] at hle
  exact WithTop.coe_le_coe.mp hle

theorem minimal_achievable_iff_threadMakespanPoints_of_wayShortest {N : Network n}
    (hW : N.WayShortest)
    (hZ : N.ZeroAcyclic) (c : Fin n → ℕ) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable N c (p + r) p) x ↔ Minimal (· ∈ threadMakespanPoints N c p r) x :=
  (minimal_achievable_iff_threadPoints_of_wayShortest hW hZ c x).trans
    (minimal_iff_of_subset_of_dominated (threadMakespanPoints_subset N c)
      (threadPoints_dominated N c) x).symm

theorem minimal_achievable_iff_threadMakespanPoints_of_zeroAcyclic {N : Network n} (hA : N.ATri)
    (hZ : N.ZeroAcyclic) (c : Fin n → ℕ) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable N c (p + r) p) x ↔ Minimal (· ∈ threadMakespanPoints N c p r) x :=
  minimal_achievable_iff_threadMakespanPoints_of_wayShortest hA.wayShortest hZ c x

theorem minimal_achievable_iff_threadMakespanPoints {N : Network n} (hA : N.ATri)
    (hpos : N.Positive) (c : Fin n → ℕ) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable N c (p + r) p) x ↔ Minimal (· ∈ threadMakespanPoints N c p r) x :=
  minimal_achievable_iff_threadMakespanPoints_of_zeroAcyclic hA hpos.zeroAcyclic c x

end ZenoFront
