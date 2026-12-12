/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import Mathlib.Algebra.BigOperators.Group.Finset.Basic
public import Mathlib.Algebra.Order.BigOperators.Group.Multiset
public import Mathlib.Data.Fintype.BigOperators

/-!
# The symmetric MultiZenoTravel model

Instances, groupings of landings into planes, and their loads and costs.
-/

@[expose] public section

namespace ZenoFront

/-- A symmetric MultiZenoTravel instance, restricted to its combinatorial data. -/
structure Instance where
  /-- Number of central cities. -/
  n : ℕ
  /-- Number of passengers. -/
  t : ℕ
  /-- Number of planes. -/
  p : ℕ
  /-- One-way duration between a hub and each central city. -/
  d : Fin n → ℕ
  /-- Landing cost of each central city. -/
  c : Fin n → ℕ
  one_le_p : 1 ≤ p
  p_le_t : p ≤ t

/-- The number of landings of a front plan, `s = 2t − p`. -/
def Instance.s (I : Instance) : ℕ := 2 * I.t - I.p

theorem Instance.s_add_p (I : Instance) : I.s + I.p = 2 * I.t := by
  have := I.p_le_t
  unfold Instance.s
  omega

/-- A grouping of landings: one multiset of central cities per plane. -/
abbrev Groups (n p : ℕ) := Fin p → Multiset (Fin n)

variable {n p : ℕ}

/-- The load `δ(Y) = Σ_{w ∈ Y} d w` of a multiset of landings. -/
def load (d : Fin n → ℕ) (Y : Multiset (Fin n)) : ℕ := (Y.map d).sum

/-- The cost `c(Y) = Σ_{w ∈ Y} c w` of a multiset of landings. -/
def cost (c : Fin n → ℕ) (Y : Multiset (Fin n)) : ℕ := (Y.map c).sum

@[simp] theorem load_zero (d : Fin n → ℕ) : load d 0 = 0 := by simp [load]

@[simp] theorem load_cons (d : Fin n → ℕ) (i : Fin n) (Y : Multiset (Fin n)) :
    load d (i ::ₘ Y) = d i + load d Y := by simp [load]

@[simp] theorem load_add (d : Fin n → ℕ) (Y Z : Multiset (Fin n)) :
    load d (Y + Z) = load d Y + load d Z := by simp [load]

theorem load_add_fun (f g : Fin n → ℕ) (Y : Multiset (Fin n)) :
    load (fun i => f i + g i) Y = load f Y + load g Y := by
  simp [load, Multiset.sum_map_add]

@[simp] theorem cost_zero (c : Fin n → ℕ) : cost c 0 = 0 := by simp [cost]

@[simp] theorem cost_cons (c : Fin n → ℕ) (i : Fin n) (Y : Multiset (Fin n)) :
    cost c (i ::ₘ Y) = c i + cost c Y := by simp [cost]

@[simp] theorem cost_add (c : Fin n → ℕ) (Y Z : Multiset (Fin n)) :
    cost c (Y + Z) = cost c Y + cost c Z := by simp [cost]

theorem load_mono (d : Fin n → ℕ) {Y Z : Multiset (Fin n)} (h : Y ≤ Z) :
    load d Y ≤ load d Z := by
  obtain ⟨W, rfl⟩ := Multiset.le_iff_exists_add.mp h
  simp

theorem cost_mono (c : Fin n → ℕ) {Y Z : Multiset (Fin n)} (h : Y ≤ Z) :
    cost c Y ≤ cost c Z := by
  obtain ⟨W, rfl⟩ := Multiset.le_iff_exists_add.mp h
  simp

/-! ### Sub-multisets and families of objectives -/

theorem count_eq_cost (i : Fin n) (Y : Multiset (Fin n)) :
    Y.count i = cost (fun j => if j = i then 1 else 0) Y := by
  induction Y using Multiset.induction_on with
  | empty => simp
  | cons a Y ih =>
    rw [Multiset.count_cons, cost_cons, ih, add_comm]
    simp only [eq_comm]

theorem le_iff_forall_cost_le {Y Z : Multiset (Fin n)} :
    Y ≤ Z ↔ ∀ c : Fin n → ℕ, cost c Y ≤ cost c Z :=
  ⟨fun h c => cost_mono c h, fun h => Multiset.le_iff_count.mpr fun i => by
    rw [count_eq_cost, count_eq_cost]
    exact h _⟩

theorem eq_of_forall_cost_eq {Y Z : Multiset (Fin n)}
    (h : ∀ c : Fin n → ℕ, cost c Y = cost c Z) : Y = Z :=
  le_antisymm (le_iff_forall_cost_le.mpr fun c => (h c).le)
    (le_iff_forall_cost_le.mpr fun c => (h c).ge)

theorem sup_map_le_of_le {β : Type*} [SemilatticeSup β] [OrderBot β] (w : Fin n → β)
    {Y Z : Multiset (Fin n)} (h : Y ≤ Z) : (Y.map w).sup ≤ (Z.map w).sup :=
  Multiset.sup_mono (Multiset.map_subset_map (Multiset.subset_of_le h))

def landings (X : Groups n p) : Multiset (Fin n) := ∑ k, X k

def size (X : Groups n p) : ℕ := ∑ k, (X k).card

def totalCost (c : Fin n → ℕ) (X : Groups n p) : ℕ := ∑ k, cost c (X k)

/-- The largest load of a grouping, `max_k δ(X_k)`. -/
def maxLoad (d : Fin n → ℕ) (X : Groups n p) : ℕ := Finset.univ.sup fun k => load d (X k)

theorem size_eq_card_landings (X : Groups n p) : size X = (landings X).card := by
  simp [size, landings, Multiset.card_sum]

theorem totalCost_eq_cost_landings (c : Fin n → ℕ) (X : Groups n p) :
    totalCost c X = cost c (landings X) := by
  unfold totalCost landings
  induction (Finset.univ : Finset (Fin p)) using Finset.induction_on with
  | empty => simp
  | insert a s ha ih => simp [Finset.sum_insert ha, ih]

/-- A grouping's landings are a sub-multiset of another's iff it costs no more for every cost. -/
theorem landings_le_iff_forall_totalCost_le {q : ℕ} {X : Groups n p} {Y : Groups n q} :
    landings X ≤ landings Y ↔ ∀ c : Fin n → ℕ, totalCost c X ≤ totalCost c Y := by
  simp only [totalCost_eq_cost_landings]
  exact le_iff_forall_cost_le

theorem maxLoad_le_iff (d : Fin n → ℕ) (X : Groups n p) (T : ℕ) :
    maxLoad d X ≤ T ↔ ∀ k, load d (X k) ≤ T := by
  simp [maxLoad, Finset.sup_le_iff]

theorem load_le_maxLoad (d : Fin n → ℕ) (X : Groups n p) (k : Fin p) :
    load d (X k) ≤ maxLoad d X :=
  Finset.le_sup (f := fun k => load d (X k)) (Finset.mem_univ k)

end ZenoFront
