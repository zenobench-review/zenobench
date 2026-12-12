/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Symmetric.Admissible

/-!
# Role configurations

The abstraction of a plan used by the non-symmetric results.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n p : ℕ}

/-- Drop-off halves, pick-up halves and an odd number of crossings per plane, balanced per city. -/
structure RoleConfig (n p : ℕ) where
  /-- Drop-off halves `C_I → i → C_I`. -/
  drop : Fin p → Multiset (Fin n)
  /-- Pick-up halves `C_G → i → C_G`. -/
  pick : Fin p → Multiset (Fin n)
  /-- Crossings `C_I → i → C_G` or `C_G → i → C_I`. -/
  cross : Fin p → Multiset (Fin n)
  odd_card_cross : ∀ k, Odd (cross k).card
  sum_drop_eq_sum_pick : ∑ k, drop k = ∑ k, pick k

namespace RoleConfig

variable (R : RoleConfig n p)

def groups : Groups n p := fun k => R.drop k + R.pick k + R.cross k

theorem card_groups (k : Fin p) :
    (R.groups k).card = (R.drop k).card + (R.pick k).card + (R.cross k).card := by
  simp [groups]

end RoleConfig

namespace IsParityWitness

variable {X : Groups n p} {h : Fin p → Finset (Fin n)}

theorem val_le (hw : IsParityWitness X h) (k : Fin p) : (h k).val ≤ X k := by
  rw [Multiset.le_iff_subset (h k).nodup]
  intro i hi
  simpa using hw.subset k hi

end IsParityWitness

end ZenoFront
