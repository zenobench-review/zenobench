/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Symmetric.TriSegments

/-!
# Aligned instances and the hub triangles (T)

No pair of cities is crossed (`d_x < d_y` and `d̄_y < d̄_x`), and the triangles through a hub.
-/

@[expose] public section

namespace ZenoFront

variable {n : ℕ}

/-- No pair of cities is crossed. -/
def Network.Aligned (N : Network n) : Prop := ∀ x y, N.dbar x ≤ N.dbar y ∨ N.d y ≤ N.d x

/-- The triangles of (AΔ) through either hub. -/
def Network.ATriHub2 (N : Network n) : Prop :=
  N.ATriHub ∧ ∀ i j, N.dbar j ≤ N.dbar i + N.dc i j ∧ N.dbar i ≤ N.dc i j + N.dbar j

theorem Network.ATri.hub2 {N : Network n} (h : N.ATri) : N.ATriHub2 :=
  ⟨h.hub, fun i j =>
    ⟨h .cg (.city i) (.city j) (by simp) _ _ _ rfl rfl rfl,
      h (.city i) (.city j) .cg (by simp) _ _ _ rfl rfl rfl⟩⟩

theorem Network.aligned_of_sym {N : Network n} (hS : N.dbar = N.d) : N.Aligned := fun x y => by
  rw [hS]
  exact le_total _ _

theorem Network.aligned_iff_no_crossed {N : Network n} :
    N.Aligned ↔ ¬ ∃ x y, N.d x < N.d y ∧ N.dbar y < N.dbar x := by
  constructor
  · rintro h ⟨x, y, h₁, h₂⟩
    rcases h x y with h' | h' <;> omega
  · intro h x y
    by_contra hc
    exact h ⟨x, y, by omega, by omega⟩

theorem Network.ATriHub.hub2 {N : Network n} (hS : N.dbar = N.d) (h : N.ATriHub) : N.ATriHub2 :=
  ⟨h, fun i j => by rw [hS]; exact h i j⟩

/-- The duration between a hub and a city: `d` at `C_I`, `d̄` at `C_G`. -/
def Network.hubDur (N : Network n) (h : Loc n) (x : Fin n) : ℕ :=
  if h.isCI then N.d x else N.dbar x

@[simp] theorem Network.hubDur_ci (N : Network n) (x : Fin n) : N.hubDur .ci x = N.d x := rfl

@[simp] theorem Network.hubDur_cg (N : Network n) (x : Fin n) : N.hubDur .cg x = N.dbar x := rfl

end ZenoFront
