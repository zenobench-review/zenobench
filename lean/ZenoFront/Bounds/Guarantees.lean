/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.NoHandover.NoHandover
public import ZenoFront.Bounds.WorkBound
public import ZenoFront.Symmetric.Bridge

/-!
# Guarantees

A route ends no later than any bound on the arrivals of its legs.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n t p : ℕ}

theorem endTime_le_of_forall_arr_le {B : ℕ} : ∀ (legs : List (Leg n t)) (τ : ℕ), τ ≤ B →
    (∀ ℓ ∈ legs, ℓ.arr ≤ B) → endTime τ legs ≤ B
  | [], _, hτ, _ => hτ
  | ℓ :: rest, _, _, h =>
    endTime_le_of_forall_arr_le rest ℓ.arr (h ℓ List.mem_cons_self)
      fun m hm => h m (List.mem_cons_of_mem _ hm)

end ZenoFront
