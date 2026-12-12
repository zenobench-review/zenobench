/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Symmetric.Admissible

/-!
# Support bound for parity witnesses

With `2t − p` landings, a parity witness touches at most `t − p` cities.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n p : ℕ}

/-- The cities lying in some `h k`. -/
def touched (h : Fin p → Finset (Fin n)) : Finset (Fin n) := univ.biUnion h

theorem mem_touched {h : Fin p → Finset (Fin n)} {i : Fin n} :
    i ∈ touched h ↔ ∃ k, i ∈ h k := by
  simp [touched]

theorem mem_touched_of_mem {h : Fin p → Finset (Fin n)} {k : Fin p} {i : Fin n} (hi : i ∈ h k) :
    i ∈ touched h :=
  mem_touched.mpr ⟨k, hi⟩

/-- The number of edges `Σ_k |h k|` of the `T`-join. -/
def edgeCount (h : Fin p → Finset (Fin n)) : ℕ := ∑ k, (h k).card

/-- Double counting the edges, by planes and by cities. -/
theorem edgeCount_eq_sum_degree (h : Fin p → Finset (Fin n)) :
    edgeCount h = ∑ i, #{k | i ∈ h k} := by
  have hk : ∀ k, (h k).card = ∑ i, if i ∈ h k then 1 else 0 := fun k => by
    rw [← Finset.card_filter, Finset.filter_mem_eq_inter, Finset.univ_inter]
  simp only [edgeCount, hk, Finset.card_filter]
  exact Finset.sum_comm

namespace IsParityWitness

variable {X : Groups n p} {h : Fin p → Finset (Fin n)}

theorem two_mul_card_touched_le_edgeCount (hw : IsParityWitness X h) :
    2 * (touched h).card ≤ edgeCount h := by
  rw [edgeCount_eq_sum_degree, mul_comm, ← Finset.sum_const_nat fun _ _ => rfl]
  calc ∑ _i ∈ touched h, 2
      ≤ ∑ i ∈ touched h, #{k | i ∈ h k} := by
        refine Finset.sum_le_sum fun i hi => ?_
        obtain ⟨k, hk⟩ := mem_touched.mp hi
        have hpos : 0 < #{k | i ∈ h k} := Finset.card_pos.mpr ⟨k, by simpa using hk⟩
        obtain ⟨r, hr⟩ := hw.col i
        omega
    _ ≤ ∑ i, #{k | i ∈ h k} := Finset.sum_le_sum_of_subset (Finset.subset_univ _)

theorem edgeCount_add_le_size (hw : IsParityWitness X h) : edgeCount h + p ≤ size X :=
  hw.sum_card_add_le

theorem edgeCount_le (I : Instance) {X : Groups I.n I.p} {h : Fin I.p → Finset (Fin I.n)}
    (hw : IsParityWitness X h) (hs : size X = I.s) : edgeCount h ≤ 2 * (I.t - I.p) := by
  have := hw.edgeCount_add_le_size
  have := I.s_add_p
  have := I.p_le_t
  omega

theorem card_touched_le (I : Instance) {X : Groups I.n I.p} {h : Fin I.p → Finset (Fin I.n)}
    (hw : IsParityWitness X h) (hs : size X = I.s) : (touched h).card ≤ I.t - I.p := by
  have := hw.two_mul_card_touched_le_edgeCount
  have := hw.edgeCount_le I hs
  omega

end IsParityWitness

end ZenoFront
