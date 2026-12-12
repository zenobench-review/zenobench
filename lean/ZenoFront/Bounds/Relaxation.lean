/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Bounds.OnePlane
public import ZenoFront.Symmetric.PlanBounds
public import Mathlib.Algebra.BigOperators.Fin
public import Mathlib.Algebra.GCDMonoid.Finset
public import Mathlib.Algebra.GCDMonoid.Nat

/-!
# The relaxation `L(T)`

The cheapest way to give `p` planes non-empty groups of `s` landings with loads at most `T`,
ignoring admissibility.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n p : ℕ}

/-- The cheapest way to give `j` planes `u` landings, each at least one, `m` costing `G m`. -/
def relaxCost (G : ℕ → WithTop ℕ) : ℕ → ℕ → WithTop ℕ
  | 0, u => if u = 0 then 0 else ⊤
  | j + 1, u => (range u).inf fun m => G (m + 1) + relaxCost G j (u - (m + 1))

/-- `relaxCost` only reads `G` on `1, …, u`. -/
theorem relaxCost_congr {G G' : ℕ → WithTop ℕ} :
    ∀ (j u : ℕ), (∀ m, 1 ≤ m → m ≤ u → G m = G' m) → relaxCost G j u = relaxCost G' j u
  | 0, _, _ => rfl
  | j + 1, u, h => by
    simp only [relaxCost]
    refine Finset.inf_congr rfl fun m hm => ?_
    rw [Finset.mem_range] at hm
    rw [h (m + 1) (by omega) (by omega),
      relaxCost_congr j _ fun m' h₁ h₂ => h m' h₁ (by omega)]

theorem relaxCost_le (G : ℕ → WithTop ℕ) (c : Fin n → ℕ) :
    ∀ ys : List (Multiset (Fin n)), (∀ y ∈ ys, 1 ≤ y.card ∧ G y.card ≤ cost c y) →
      relaxCost G ys.length (ys.map Multiset.card).sum ≤ ((ys.map (cost c)).sum : ℕ)
  | [], _ => by simp [relaxCost]
  | y :: ys, h => by
    have ⟨hy, hGy⟩ := h y List.mem_cons_self
    have ih := relaxCost_le G c ys fun y' hy' => h y' (List.mem_cons_of_mem _ hy')
    simp only [List.length_cons, List.map_cons, List.sum_cons, relaxCost]
    have hm : y.card - 1 ∈ range (y.card + (ys.map Multiset.card).sum) := by
      rw [Finset.mem_range]
      omega
    refine (Finset.inf_le hm).trans ?_
    have h₁ : y.card - 1 + 1 = y.card := by omega
    rw [h₁, Nat.add_sub_cancel_left, Nat.cast_add]
    exact add_le_add hGy ih

theorem relaxCost_oneplane_le_totalCost (d c : Fin n → ℕ) {T s : ℕ} (Y : Groups n p)
    (hpos : ∀ k, 1 ≤ (Y k).card) (hsize : size Y = s) (hload : ∀ k, load d (Y k) ≤ T) :
    relaxCost (fun m => oneplane d c m T) p s ≤ (totalCost c Y : WithTop ℕ) := by
  have := relaxCost_le (fun m => oneplane d c m T) c (List.ofFn Y) fun y hy => by
    obtain ⟨k, rfl⟩ := List.mem_ofFn.mp hy
    exact ⟨hpos k, oneplane_le_cost rfl (hload k)⟩
  simp only [List.length_ofFn, List.map_ofFn, List.sum_ofFn] at this
  rw [← hsize]
  exact this

variable {t : ℕ} in
/-- A feasible plan of makespan `M` costs at least `L(⌊M/2⌋)` for the weight `min(d, d̄)`. -/
theorem Feasible.relaxCost_le_planCost {N : Network n} (c : Fin n → ℕ) {P : Plan n t p}
    (hP : Feasible N P) (hpt : p ≤ t) :
    relaxCost (fun m => oneplane N.emin c m (planMakespan P / 2)) p (2 * t - p) ≤
      (planCost c P : WithTop ℕ) := by
  obtain ⟨Y, hpos, hsize, hload, hcost⟩ := hP.exists_relaxation_emin c hpt
  refine (relaxCost_oneplane_le_totalCost N.emin c Y hpos hsize fun k => ?_).trans
    (WithTop.coe_le_coe.mpr hcost)
  rw [Nat.le_div_iff_mul_le Nat.two_pos]
  have := hload k
  omega

/-! ### Memoised rows -/

/-- Row `j + 1` of the relaxation table from row `j`, for `u = 0, …, s`. -/
def relaxNextRow (G : ℕ → WithTop ℕ) (s : ℕ) (prev : Array (WithTop ℕ)) : Array (WithTop ℕ) :=
  Array.ofFn (n := s + 1) fun u => minUpTo (fun m => G (m + 1) + prev.getD (u - (m + 1)) ⊤) u

/-- Row `j` of the relaxation table, for `u = 0, …, s`. -/
def relaxRow (G : ℕ → WithTop ℕ) (s : ℕ) : ℕ → Array (WithTop ℕ)
  | 0 => Array.ofFn (n := s + 1) fun u => if (u : ℕ) = 0 then 0 else ⊤
  | j + 1 => relaxNextRow G s (relaxRow G s j)

theorem relaxRow_getD (G : ℕ → WithTop ℕ) {s : ℕ} : ∀ (j : ℕ) {u : ℕ}, u ≤ s →
    (relaxRow G s j).getD u ⊤ = relaxCost G j u
  | 0, u, hu => by
    simp [relaxRow, relaxCost, Array.getD_eq_getD_getElem?, show u < s + 1 by omega]
  | j + 1, u, hu => by
    simp only [relaxRow, relaxNextRow, Array.getD_eq_getD_getElem?, Array.getElem?_ofFn,
      show u < s + 1 by omega, relaxCost]
    simp only [dite_true, Option.getD_some, minUpTo_eq]
    refine Finset.inf_congr rfl fun m hm => ?_
    rw [← Array.getD_eq_getD_getElem?, relaxRow_getD G j (by omega)]

/-- The relaxed bound at level `T` from a one-plane table; `0` if `T > Tmax`. -/
def relaxedBoundAt (p s Tmax : ℕ) (table : Array (Array (WithTop ℕ))) (T : ℕ) : WithTop ℕ :=
  if T ≤ Tmax then (relaxRow (fun m => (table.getD m #[]).getD T ⊤) s p).getD s ⊤ else 0

theorem relaxedBoundAt_le_totalCost (d c : Fin n → ℕ) {s Tmax T : ℕ} (Y : Groups n p)
    (hpos : ∀ k, 1 ≤ (Y k).card) (hsize : size Y = s) (hload : ∀ k, load d (Y k) ≤ T) :
    relaxedBoundAt p s Tmax (oneplaneTable d c Tmax s) T ≤ (totalCost c Y : WithTop ℕ) := by
  unfold relaxedBoundAt
  split_ifs with hT
  · rw [relaxRow_getD _ p le_rfl]
    rw [relaxCost_congr (G' := fun m => oneplane d c m T) p s fun m _ hm =>
      oneplaneTable_getD d c hm hT]
    exact relaxCost_oneplane_le_totalCost d c Y hpos hsize hload
  · exact bot_le

/-! ### Scaling by the gcd of the durations -/

/-- The gcd of the durations, or `1` if they are all `0`. -/
def durationScale (d : Fin n → ℕ) : ℕ :=
  if univ.gcd d = 0 then 1 else univ.gcd d

theorem durationScale_pos (d : Fin n → ℕ) : 0 < durationScale d := by
  unfold durationScale
  split_ifs with h
  · exact Nat.one_pos
  · exact Nat.pos_of_ne_zero h

theorem durationScale_dvd (d : Fin n → ℕ) (i : Fin n) : durationScale d ∣ d i := by
  unfold durationScale
  split_ifs with h
  · exact one_dvd _
  · exact Finset.gcd_dvd (Finset.mem_univ i)

/-- The durations divided by their scale. -/
def scaledDurations (d : Fin n → ℕ) (i : Fin n) : ℕ := d i / durationScale d

/-- Loads in original units are `scale ×` loads in scaled units. -/
theorem load_eq_scale_mul (d : Fin n → ℕ) (Y : Multiset (Fin n)) :
    load d Y = durationScale d * load (scaledDurations d) Y := by
  have h : d = fun i => durationScale d * scaledDurations d i := funext fun i =>
    (Nat.mul_div_cancel' (durationScale_dvd d i)).symm
  conv_lhs => rw [h]
  simp only [load, Multiset.sum_map_mul_left]

/-- A load at most `h` in original units is at most `⌊h / scale⌋` in scaled units. -/
theorem load_scaled_le_of_load_le (d : Fin n → ℕ) {Y : Multiset (Fin n)} {h : ℕ}
    (hY : load d Y ≤ h) : load (scaledDurations d) Y ≤ h / durationScale d := by
  rw [Nat.le_div_iff_mul_le (durationScale_pos d), mul_comm, ← load_eq_scale_mul]
  exact hY

end ZenoFront
