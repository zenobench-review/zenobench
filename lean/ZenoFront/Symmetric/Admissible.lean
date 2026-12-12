/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Model.Model
public import Mathlib.Algebra.BigOperators.Ring.Nat
public import Mathlib.Algebra.Order.BigOperators.Group.Finset
public import Mathlib.Data.Fin.VecNotation
public import Mathlib.Data.Fintype.Pi
public import Mathlib.Data.Fintype.Powerset

/-!
# Admissible groupings

A grouping is admissible when it has a parity witness: a `T`-join of the plane–city graph,
`T` being the planes with an even number of landings.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n p : ℕ}

/-- `h k ⊆ X_k` has the parity of `|X_k| + 1`, and every city lies in an even number of `h k`. -/
structure IsParityWitness (X : Groups n p) (h : Fin p → Finset (Fin n)) : Prop where
  subset : ∀ k, h k ⊆ (X k).toFinset
  row : ∀ k, (h k).card % 2 = ((X k).card + 1) % 2
  col : ∀ i, Even #{k | i ∈ h k}

def Admissible (X : Groups n p) : Prop := ∃ h, IsParityWitness X h

theorem isParityWitness_iff (X : Groups n p) (h : Fin p → Finset (Fin n)) :
    IsParityWitness X h ↔
      (∀ k, h k ⊆ (X k).toFinset) ∧ (∀ k, (h k).card % 2 = ((X k).card + 1) % 2) ∧
        ∀ i, Even #{k | i ∈ h k} :=
  ⟨fun hw => ⟨hw.subset, hw.row, hw.col⟩, fun ⟨h₁, h₂, h₃⟩ => ⟨h₁, h₂, h₃⟩⟩

instance (X : Groups n p) : DecidablePred (IsParityWitness X) := fun h =>
  decidable_of_iff _ (isParityWitness_iff X h).symm

/-- Every `h` with `h k ⊆ supp X_k`. -/
def witnessCandidates (X : Groups n p) : Finset (Fin p → Finset (Fin n)) :=
  Fintype.piFinset fun k => (X k).toFinset.powerset

theorem IsParityWitness.mem_witnessCandidates {X : Groups n p} {h : Fin p → Finset (Fin n)}
    (hw : IsParityWitness X h) : h ∈ witnessCandidates X := by
  simpa [witnessCandidates] using hw.subset

theorem admissible_iff_exists_mem_witnessCandidates (X : Groups n p) :
    Admissible X ↔ ∃ h ∈ witnessCandidates X, IsParityWitness X h :=
  ⟨fun ⟨h, hw⟩ => ⟨h, hw.mem_witnessCandidates, hw⟩, fun ⟨h, _, hw⟩ => ⟨h, hw⟩⟩

instance (X : Groups n p) : Decidable (Admissible X) :=
  decidable_of_iff _ (admissible_iff_exists_mem_witnessCandidates X).symm

namespace IsParityWitness

variable {X : Groups n p} {h : Fin p → Finset (Fin n)}

theorem card_le_card_toFinset (hw : IsParityWitness X h) (k : Fin p) :
    (h k).card ≤ (X k).toFinset.card :=
  card_le_card (hw.subset k)

theorem card_add_one_le (hw : IsParityWitness X h) (k : Fin p) :
    (h k).card + 1 ≤ (X k).card := by
  have h₁ := hw.card_le_card_toFinset k
  have h₂ := Multiset.toFinset_card_le (X k)
  have h₃ := hw.row k
  omega

theorem sum_card_add_le (hw : IsParityWitness X h) :
    ∑ k, (h k).card + p ≤ size X := by
  have := Finset.sum_le_sum fun k (_ : k ∈ (univ : Finset (Fin p))) => hw.card_add_one_le k
  simpa [size, Finset.sum_add_distrib] using this

end IsParityWitness

theorem Admissible.card_pos {X : Groups n p} (hX : Admissible X) (k : Fin p) :
    0 < (X k).card := by
  obtain ⟨h, hw⟩ := hX
  have := hw.card_add_one_le k
  omega

theorem card_filter_odd_mod_two {ι : Type*} (s : Finset ι) (f : ι → ℕ) :
    #{x ∈ s | Odd (f x)} % 2 = (∑ x ∈ s, f x) % 2 := by
  have := Finset.even_sum_iff_even_card_odd (s := s) f
  rw [Nat.even_iff, Nat.even_iff] at this
  omega

/-- Admissibility with a matrix of naturals bounded by the multiplicities. -/
theorem admissible_iff_exists_natWitness (X : Groups n p) :
    Admissible X ↔ ∃ w : Fin p → Fin n → ℕ, (∀ k i, w k i ≤ (X k).count i) ∧
      (∀ k, (∑ i, w k i) % 2 = ((X k).card + 1) % 2) ∧ ∀ i, Even (∑ k, w k i) := by
  constructor
  · rintro ⟨h, hw⟩
    refine ⟨fun k i => if i ∈ h k then 1 else 0, fun k i => ?_, fun k => ?_, fun i => ?_⟩
    · dsimp only
      split_ifs with hi
      · exact Multiset.one_le_count_iff_mem.mpr (Multiset.mem_toFinset.mp (hw.subset k hi))
      · exact Nat.zero_le _
    · rw [← Finset.card_filter, Finset.filter_mem_eq_inter, Finset.univ_inter]
      exact hw.row k
    · rw [← Finset.card_filter]
      exact hw.col i
  · rintro ⟨w, hle, hrow, hcol⟩
    refine ⟨fun k => {i | Odd (w k i)}, fun k i hi => ?_, fun k => ?_, fun i => ?_⟩
    · have hodd : Odd (w k i) := (Finset.mem_filter.mp hi).2
      exact Multiset.mem_toFinset.mpr
        (Multiset.one_le_count_iff_mem.mp (hodd.pos.trans_le (hle k i)))
    · rw [card_filter_odd_mod_two, hrow k]
    · have h₁ : #{k | i ∈ ({j | Odd (w k j)} : Finset (Fin n))} = #{k | Odd (w k i)} := by
        congr 1
        ext k
        simp
      rw [h₁, Nat.even_iff, card_filter_odd_mod_two, ← Nat.even_iff]
      exact hcol i

/-! ### Examples -/

section Examples

example : ¬ Admissible (n := 2) (p := 1) ![{0, 1}] := by decide

example : Admissible (n := 2) (p := 1) ![{0, 1, 1}] := by decide

example : ¬ Admissible (n := 2) (p := 2) ![{0, 0}, {1, 1}] := by decide

example : Admissible (n := 2) (p := 2) ![{0}, {0, 1, 1}] := by decide

example : Admissible (n := 2) (p := 2) ![{0, 1}, {1, 1}] := by decide

example : ¬ Admissible (n := 2) (p := 2) ![{0, 1}, {0}] := by decide

example : ¬ Admissible (n := 1) (p := 2) ![0, {0}] := by decide

/-- Two even planes with disjoint supports, linked through an odd plane. -/
example : IsParityWitness (n := 4) (p := 3) ![{2, 2}, {0, 3}, {0, 1, 2}] ![{2}, {0}, {0, 2}] := by
  decide

example : Admissible (n := 4) (p := 3) ![{2, 2}, {0, 3}, {0, 1, 2}] := by decide

end Examples

end ZenoFront
