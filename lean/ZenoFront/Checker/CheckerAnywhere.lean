/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Symmetric.Bridge
public import ZenoFront.Checker.Checker

/-!
# The checker of format v1, for planes ending anywhere

An accepted v1 certificate also lists the front of `FeasibleAnywhere`.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n t p : ℕ}

namespace Cert

variable (C : Cert)

/-- What `check` reads off the header: `1 ≤ p ≤ t` and symmetric durations. -/
theorem check_header (h : C.check = true) : 1 ≤ C.p ∧ C.p ≤ C.t ∧ C.dbar = C.d := by
  simp only [check, headerOK, Bool.and_eq_true, decide_eq_true_eq] at h
  obtain ⟨⟨⟨⟨⟨⟨⟨⟨⟨-, hp⟩, hpt⟩, hsym⟩, -⟩, -⟩, -⟩, -⟩, -⟩, -⟩ := h
  exact ⟨hp, hpt, funext fun i => (hsym i).symm⟩

/-- If `check` accepts, every admissible partition is weakly dominated by a listed point. -/
theorem exists_le_of_admissible (h : C.check = true) {X : Groups C.n C.p} (hX : Admissible X)
    (hsize : size X = C.s) {y : ℕ × ℕ} (hload : ∀ k, 2 * load C.d (X k) ≤ y.2)
    (hcost : totalCost C.c X ≤ y.1) : ∃ x ∈ C.front, x ≤ y := by
  obtain ⟨hp, hpt, -⟩ := C.check_header h
  simp only [check, Bool.and_eq_true] at h
  obtain ⟨⟨⟨⟨⟨-, -⟩, -⟩, hfirst⟩, hlast⟩, hgaps⟩ := h
  rw [gapsCheck_eq] at hgaps
  refine exists_le_of_gapsOK (C.boundOf C.table) y C.front C.gaps
    (fun g _ M hM => ?_) hgaps (fun x hx => ?_) (fun x hx => ?_)
  · -- The gap bound.
    have hlev : ∀ k, load (scaledDurations C.d) (X k) ≤ C.gapLevel M := fun k => by
      apply load_scaled_le_of_load_le
      have := hload k
      rw [Nat.le_div_iff_mul_le Nat.two_pos]
      omega
    cases g with
    | relaxed =>
      exact (relaxedBoundAt_le_totalCost (scaledDurations C.d) C.c X
        (fun k => hX.card_pos k) hsize hlev).trans (WithTop.coe_le_coe.mpr hcost)
    | forest =>
      show C.forestGapBound C.table M ≤ _
      unfold forestGapBound
      split_ifs
      · exact (forestBoundAt_le_totalCost (scaledDurations C.d) C.c hp hpt hX hsize hlev).trans
          (WithTop.coe_le_coe.mpr hcost)
      · exact bot_le
  · -- The first makespan.
    simp only [firstOK] at hfirst
    rw [Option.mem_def] at hx
    rw [hx] at hfirst
    simp only [decide_eq_true_eq] at hfirst
    rw [hfirst]
    obtain ⟨k, hk⟩ := exists_ceil_le_card X hp
    rw [hsize] at hk
    have h₁ := card_mul_minOf_le_sum C.d (X k)
    have h₂ := hload k
    calc 2 * minOf C.d * ((C.s + C.p - 1) / C.p)
        ≤ 2 * minOf C.d * (X k).card := Nat.mul_le_mul_left _ hk
      _ = 2 * ((X k).card * minOf C.d) := by rw [mul_assoc, mul_comm (minOf C.d)]
      _ ≤ 2 * load C.d (X k) := Nat.mul_le_mul_left _ h₁
      _ ≤ y.2 := h₂
  · -- The last cost.
    simp only [lastOK] at hlast
    rw [Option.mem_def] at hx
    rw [hx] at hlast
    simp only [decide_eq_true_eq] at hlast
    rw [hlast]
    refine le_trans ?_ hcost
    rw [← hsize, size, Finset.sum_mul]
    exact Finset.sum_le_sum fun k _ => card_mul_minOf_le_sum C.c (X k)

/-- Accepted certificates list the front of plans ending anywhere, under the hub triangles. -/
theorem check_sound_anywhere_hub (h : C.check = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hL : (C.network dc).ATriHub) :
    IsParetoFront (achievableAnywhere (C.network dc) C.c C.t C.p) C.front := by
  have hF := C.check_sound_hub h dc (Or.inl hL)
  obtain ⟨-, hpt, hsym⟩ := C.check_header h
  have hS : (C.network dc).dbar = (C.network dc).d := hsym
  refine ⟨fun x hx => achievable_subset_achievableAnywhere _ _ _ _ (hF.achieved x hx),
    fun y hy => ?_, hF.antichain⟩
  obtain ⟨P, hP, rfl⟩ := hy
  obtain ⟨X, hX, hsize, hload, -, hcost⟩ := hP.exists_admissible_hub hS hL hpt
  exact C.exists_le_of_admissible h hX hsize hload (hcost C.c)

/-- On accepted certificates, both semantics have the listed points as minimal pairs. -/
theorem minimal_achievable_iff_anywhere_hub (h : C.check = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hL : (C.network dc).ATriHub) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable (C.network dc) C.c C.t C.p) x ↔
      Minimal (· ∈ achievableAnywhere (C.network dc) C.c C.t C.p) x := by
  rw [← (C.check_sound_hub h dc (Or.inl hL)).mem_iff_minimal,
    ← (C.check_sound_anywhere_hub h dc hL).mem_iff_minimal]

end Cert

end ZenoFront
