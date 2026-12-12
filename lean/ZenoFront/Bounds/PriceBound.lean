/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Bounds.WorkBound
public import ZenoFront.Extensions.Graph

/-!
# The price bound

A lower bound on the cost of every feasible plan of makespan at most `M`, for any central table,
from walk and route bounds for prices on the flights.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n t p : ℕ}

/-! ### Weights and prices of legs -/

theorem landCost_eq_locCost (c : Fin n → ℕ) (ℓ : Leg n t) : landCost c ℓ = locCost c ℓ.dst := rfl

/-- The weight of a leg, for weights `w` on the pairs of locations. -/
def legWeight (w : Loc n → Loc n → ℤ) (ℓ : Leg n t) : ℤ := w ℓ.src ℓ.dst

/-- The price of a leg, for prices `μ` on the pairs of locations. -/
def legPrice (μ : Loc n → Loc n → ℕ) (ℓ : Leg n t) : ℕ := μ ℓ.src ℓ.dst

/-- The weight of the price bound: `q · c(b) − μ a b` for a flight `a → b`. -/
def priceWeight (c : Fin n → ℕ) (q : ℕ) (μ : Loc n → Loc n → ℕ) (a b : Loc n) : ℤ :=
  q * locCost c b - μ a b

/-- Price weights of legs sum to `q` times their landing costs minus their prices. -/
theorem sum_legWeight_priceWeight (c : Fin n → ℕ) (q : ℕ) (μ : Loc n → Loc n → ℕ) :
    ∀ legs : List (Leg n t), (legs.map (legWeight (priceWeight c q μ))).sum =
      q * ((legs.map (landCost c)).sum : ℤ) - ((legs.map (legPrice μ)).sum : ℤ)
  | [] => by simp
  | ℓ :: rest => by
    have ih := sum_legWeight_priceWeight c q μ rest
    simp only [List.map_cons, List.sum_cons, ih]
    push_cast
    simp only [legWeight, priceWeight, legPrice, landCost_eq_locCost]
    ring

/-! ### Walk bounds -/

/-- `V τ x` bounds the weight of every walk from `C_I` at time `0` to `x` at time `τ ≤ M`. -/
structure Network.IsWalkBound (N : Network n) (M : ℕ) (w : Loc n → Loc n → ℤ)
    (V : ℕ → Loc n → WithTop ℤ) : Prop where
  start : V 0 .ci ≤ 0
  wait : ∀ τ x, τ < M → V (τ + 1) x ≤ V τ x
  fly : ∀ a b δ τ, N.duration a b = some δ → τ + δ ≤ M → V (τ + δ) b ≤ V τ a + (w a b : WithTop ℤ)

theorem Network.IsWalkBound.wait_le {N : Network n} {M : ℕ} {w : Loc n → Loc n → ℤ}
    {V : ℕ → Loc n → WithTop ℤ} (hV : N.IsWalkBound M w V) {x : Loc n} {τ σ : ℕ} (hτσ : τ ≤ σ)
    (hσ : σ ≤ M) : V σ x ≤ V τ x := by
  induction σ, hτσ using Nat.le_induction with
  | base => exact le_rfl
  | succ σ hτσ ih => exact (hV.wait σ x (by omega)).trans (ih (by omega))

/-- Along a route from `x` at `τ`, the end's walk bound is at most `V τ x` plus its weights. -/
theorem Network.IsWalkBound.route_le {N : Network n} {M : ℕ} {w : Loc n → Loc n → ℤ}
    {V : ℕ → Loc n → WithTop ℤ} (hV : N.IsWalkBound M w V) :
    ∀ (legs : List (Leg n t)) (x : Loc n) (τ : ℕ), IsRoute x τ legs → (∀ ℓ ∈ legs, Flies N ℓ) →
      endTime τ legs ≤ M →
      V (endTime τ legs) (finalLoc x legs) ≤
        V τ x + (((legs.map (legWeight w)).sum : ℤ) : WithTop ℤ)
  | [], x, τ, _, _, _ => by simp
  | ℓ :: rest, x, τ, hr, hf, hM => by
    obtain ⟨hsrc, hdep, hrest⟩ := hr
    have hfr : ∀ m ∈ rest, Flies N m := fun m hm => hf m (List.mem_cons_of_mem _ hm)
    rw [endTime_cons] at hM
    have ih := hV.route_le rest ℓ.dst ℓ.arr hrest hfr hM
    have harrM : ℓ.arr ≤ M :=
      (le_endTime rest ℓ.dst ℓ.arr hrest fun m hm => (hfr m hm).dep_le_arr).trans hM
    obtain ⟨δ, hδ, harr⟩ := hf ℓ List.mem_cons_self
    have h₁ : V ℓ.arr ℓ.dst ≤ V ℓ.dep ℓ.src + (w ℓ.src ℓ.dst : WithTop ℤ) := by
      rw [harr]
      exact hV.fly _ _ δ ℓ.dep hδ (harr ▸ harrM)
    have h₂ : V ℓ.dep ℓ.src ≤ V τ x := by
      rw [hsrc]
      exact hV.wait_le hdep (by have := (hf ℓ List.mem_cons_self).dep_le_arr; omega)
    calc V (endTime τ (ℓ :: rest)) (finalLoc x (ℓ :: rest))
        = V (endTime ℓ.arr rest) (finalLoc ℓ.dst rest) := rfl
      _ ≤ V ℓ.arr ℓ.dst + (((rest.map (legWeight w)).sum : ℤ) : WithTop ℤ) := ih
      _ ≤ (V τ x + (w ℓ.src ℓ.dst : WithTop ℤ)) +
          (((rest.map (legWeight w)).sum : ℤ) : WithTop ℤ) := by
        gcongr
        exact h₁.trans (by gcongr)
      _ = V τ x + ((((ℓ :: rest).map (legWeight w)).sum : ℤ) : WithTop ℤ) := by
        simp only [List.map_cons, List.sum_cons, legWeight, WithTop.coe_add, add_assoc]

/-- The legs of a feasible plane that ends by `M` weigh at least `V M C_G`. -/
theorem Network.IsWalkBound.le_planeSum {N : Network n} {M : ℕ} {w : Loc n → Loc n → ℤ}
    {V : ℕ → Loc n → WithTop ℤ} (hV : N.IsWalkBound M w V) {legs : List (Leg n t)}
    (hP : PlaneFeasible N legs) (hM : endTime 0 legs ≤ M) :
    V M .cg ≤ (((legs.map (legWeight w)).sum : ℤ) : WithTop ℤ) := by
  have h := hV.route_le legs .ci 0 hP.route hP.flies hM
  rw [hP.ends] at h
  calc V M .cg ≤ V (endTime 0 legs) .cg := hV.wait_le hM le_rfl
    _ ≤ V 0 .ci + (((legs.map (legWeight w)).sum : ℤ) : WithTop ℤ) := h
    _ ≤ 0 + (((legs.map (legWeight w)).sum : ℤ) : WithTop ℤ) := by gcongr; exact hV.start
    _ = (((legs.map (legWeight w)).sum : ℤ) : WithTop ℤ) := zero_add _

/-! ### Route bounds -/

/-- `ρ C_I ≤ 0` and `ρ b ≤ ρ a + μ a b` along every flight `a → b`. -/
structure Network.IsRouteBound (N : Network n) (μ : Loc n → Loc n → ℕ) (ρ : Loc n → ℤ) :
    Prop where
  start : ρ .ci ≤ 0
  fly : ∀ a b δ, N.duration a b = some δ → ρ b ≤ ρ a + μ a b

/-- `ρ` at the end of a route from `x` is at most `ρ x` plus its prices. -/
theorem Network.IsRouteBound.route_le {N : Network n} {μ : Loc n → Loc n → ℕ} {ρ : Loc n → ℤ}
    (hρ : N.IsRouteBound μ ρ) :
    ∀ (legs : List (Leg n t)) (x : Loc n) (τ : ℕ), IsRoute x τ legs → (∀ ℓ ∈ legs, Flies N ℓ) →
      ρ (finalLoc x legs) ≤ ρ x + ((legs.map (legPrice μ)).sum : ℤ)
  | [], x, τ, _, _ => by simp
  | ℓ :: rest, x, τ, hr, hf => by
    obtain ⟨hsrc, -, hrest⟩ := hr
    have ih := hρ.route_le rest ℓ.dst ℓ.arr hrest fun m hm => hf m (List.mem_cons_of_mem _ hm)
    obtain ⟨δ, hδ, -⟩ := hf ℓ List.mem_cons_self
    have h₁ := hρ.fly _ _ δ hδ
    subst hsrc
    simp only [finalLoc_cons, List.map_cons, List.sum_cons, legPrice, Nat.cast_add] at ih ⊢
    linarith

/-- Every two networks on `n` cities have the same flights. -/
theorem Network.duration_isSome (N N' : Network n) (a b : Loc n) :
    (N.duration a b).isSome = (N'.duration a b).isSome := by
  cases a <;> cases b <;> rfl

/-- A route bound depends only on the flights, shared by every network on `n` cities. -/
theorem Network.IsRouteBound.of_network {N N' : Network n} {μ : Loc n → Loc n → ℕ}
    {ρ : Loc n → ℤ} (h : N'.IsRouteBound μ ρ) : N.IsRouteBound μ ρ where
  start := h.start
  fly a b δ hd := by
    have hs := N.duration_isSome N' a b
    rw [hd] at hs
    obtain ⟨δ', hδ'⟩ := Option.isSome_iff_exists.mp hs.symm
    exact h.fly a b δ' hδ'

/-! ### The bound -/

/-- The prices of all the legs of a feasible plan are at least `t · ρ C_G`. -/
theorem Feasible.route_bound_le {N : Network n} {μ : Loc n → Loc n → ℕ} {ρ : Loc n → ℤ}
    (hρ : N.IsRouteBound μ ρ) {P : Plan n t p} (hP : Feasible N P) :
    t * ρ .cg ≤ ((∑ k, ((P k).map (legPrice μ)).sum : ℕ) : ℤ) := by
  have hpax : ∀ π : Fin t, ρ .cg ≤ (((paxLegs P π).map (legPrice μ)).sum : ℤ) := by
    intro π
    obtain ⟨route, hperm, hr, hfin⟩ := hP.pax π
    have hfly : ∀ ℓ ∈ route, Flies N ℓ := by
      intro ℓ hℓ
      have hmem : ℓ ∈ allLegs P := (List.mem_filter.mp (hperm.subset hℓ)).1
      obtain ⟨k, -, hk⟩ := List.mem_flatMap.mp hmem
      exact (hP.planes k).flies ℓ hk
    have h := hρ.route_le route .ci 0 hr hfly
    rw [hfin, (hperm.map (legPrice μ)).sum_eq] at h
    have := hρ.start
    linarith
  have hsum : ∑ π : Fin t, ((paxLegs P π).map (legPrice μ)).sum ≤
      ∑ k, ((P k).map (legPrice μ)).sum :=
    (sum_paxLegs_le (legPrice μ) (allLegs P)).trans (sum_map_allLegs P _).le
  calc (t : ℤ) * ρ .cg = ∑ _π : Fin t, ρ .cg := by simp
    _ ≤ ∑ π : Fin t, ((((paxLegs P π).map (legPrice μ)).sum : ℕ) : ℤ) :=
      Finset.sum_le_sum fun π _ => hpax π
    _ = ((∑ π : Fin t, ((paxLegs P π).map (legPrice μ)).sum : ℕ) : ℤ) := by push_cast; rfl
    _ ≤ ((∑ k, ((P k).map (legPrice μ)).sum : ℕ) : ℤ) := by exact_mod_cast hsum

/-- `p · v + t · ρ C_G ≤ q · cost` for every `v ≤ V M C_G`. -/
theorem Feasible.price_bound {N : Network n} {c : Fin n → ℕ} {q M : ℕ} {μ : Loc n → Loc n → ℕ}
    {V : ℕ → Loc n → WithTop ℤ} {ρ : Loc n → ℤ} (hV : N.IsWalkBound M (priceWeight c q μ) V)
    (hρ : N.IsRouteBound μ ρ) {v : ℤ} (hv : (v : WithTop ℤ) ≤ V M .cg) {P : Plan n t p}
    (hP : Feasible N P) (hM : planMakespan P ≤ M) :
    p * v + t * ρ .cg ≤ q * planCost c P := by
  -- Every plane's legs weigh at least `v`.
  have hk : ∀ k, v ≤ ((P k).map (legWeight (priceWeight c q μ))).sum := fun k =>
    WithTop.coe_le_coe.mp
      (hv.trans (hV.le_planeSum (hP.planes k) ((endTime_le_planMakespan P k).trans hM)))
  have hplanes : (p : ℤ) * v ≤ ∑ k, ((P k).map (legWeight (priceWeight c q μ))).sum :=
    calc (p : ℤ) * v = ∑ _k : Fin p, v := by simp
      _ ≤ _ := Finset.sum_le_sum fun k _ => hk k
  have hw : ∑ k, ((P k).map (legWeight (priceWeight c q μ))).sum =
      q * (planCost c P : ℤ) - ((∑ k, ((P k).map (legPrice μ)).sum : ℕ) : ℤ) := by
    simp only [sum_legWeight_priceWeight, planCost, Finset.sum_sub_distrib]
    push_cast
    rw [Finset.mul_sum]
  have hpax := hP.route_bound_le hρ
  rw [hw] at hplanes
  linarith

/-- `⌈B / q⌉ ≤ C` when `B ≤ q · C` and `q ≥ 1`, with `⌈B / q⌉ = (B + q − 1) / q` in `ℤ`. -/
theorem int_ceil_div_le_of_le_mul {B C : ℤ} {q : ℕ} (hq : 0 < q) (h : B ≤ q * C) :
    (B + q - 1) / q ≤ C := by
  have hq' : (0 : ℤ) < q := by exact_mod_cast hq
  rw [Int.ediv_le_iff_le_mul hq']
  linarith

/-- For `q ≥ 1`, the cost is at least `⌈(p · v + t · ρ C_G) / q⌉`. -/
theorem Feasible.price_bound_ceil {N : Network n} {c : Fin n → ℕ} {q M : ℕ}
    {μ : Loc n → Loc n → ℕ} {V : ℕ → Loc n → WithTop ℤ} {ρ : Loc n → ℤ} (hq : 0 < q)
    (hV : N.IsWalkBound M (priceWeight c q μ) V) (hρ : N.IsRouteBound μ ρ) {v : ℤ}
    (hv : (v : WithTop ℤ) ≤ V M .cg) {P : Plan n t p} (hP : Feasible N P)
    (hM : planMakespan P ≤ M) :
    (p * v + t * ρ .cg + q - 1) / q ≤ planCost c P :=
  int_ceil_div_le_of_le_mul hq (hP.price_bound hV hρ hv hM)

/-! ### Infeasibility -/

theorem Feasible.walkBound_ne_top {N : Network n} {M : ℕ} {w : Loc n → Loc n → ℤ}
    {V : ℕ → Loc n → WithTop ℤ} (hV : N.IsWalkBound M w V) (hp : 0 < p) {P : Plan n t p}
    (hP : Feasible N P) (hM : planMakespan P ≤ M) : V M .cg ≠ ⊤ := by
  have h := hV.le_planeSum (hP.planes ⟨0, hp⟩) ((endTime_le_planMakespan P _).trans hM)
  exact ne_top_of_le_ne_top WithTop.coe_ne_top h

theorem Feasible.lt_makespan_of_top {N : Network n} {M : ℕ} {w : Loc n → Loc n → ℤ}
    {V : ℕ → Loc n → WithTop ℤ} (hV : N.IsWalkBound M w V) (htop : V M .cg = ⊤) (hp : 0 < p)
    {P : Plan n t p} (hP : Feasible N P) : M < planMakespan P := by
  by_contra h
  exact hP.walkBound_ne_top hV hp (not_lt.mp h) htop

/-- With weights `−μ`, `p · v + t · ρ C_G > 0` rules out a makespan at most `M`. -/
theorem Feasible.lt_makespan_of_price {N : Network n} {M : ℕ} {μ : Loc n → Loc n → ℕ}
    {V : ℕ → Loc n → WithTop ℤ} {ρ : Loc n → ℤ} (hV : N.IsWalkBound M (fun a b => -(μ a b : ℤ)) V)
    (hρ : N.IsRouteBound μ ρ) {v : ℤ} (hv : (v : WithTop ℤ) ≤ V M .cg)
    (hpos : 0 < p * v + t * ρ .cg) {P : Plan n t p} (hP : Feasible N P) :
    M < planMakespan P := by
  by_contra h
  have hw : priceWeight (fun _ => 0) 0 μ = fun a b => -(μ a b : ℤ) := by
    funext a b
    simp [priceWeight]
  rw [← hw] at hV
  have := hP.price_bound hV hρ hv (not_lt.mp h)
  simp at this
  omega

/-! ### Shorter flights, and the least table that (T) allows -/

/-- A walk bound of a network with no longer flights is a walk bound. -/
theorem Network.IsWalkBound.mono {N N' : Network n} {M : ℕ} {w : Loc n → Loc n → ℤ}
    {V : ℕ → Loc n → WithTop ℤ}
    (hN : ∀ a b δ, N.duration a b = some δ → ∃ δ', δ' ≤ δ ∧ N'.duration a b = some δ')
    (h : N'.IsWalkBound M w V) : N.IsWalkBound M w V where
  start := h.start
  wait := h.wait
  fly a b δ τ hd hτ := by
    obtain ⟨δ', hle, hd'⟩ := hN a b δ hd
    calc V (τ + δ) b ≤ V (τ + δ') b := h.wait_le (by omega) hτ
      _ ≤ V τ a + (w a b : WithTop ℤ) := h.fly a b δ' τ hd' (by omega)

/-- A walk bound for a shorter central table and the same hub durations is a walk bound. -/
theorem Network.IsWalkBound.of_dc_le {N N' : Network n} {M : ℕ} {w : Loc n → Loc n → ℤ}
    {V : ℕ → Loc n → WithTop ℤ} (hd : N'.d = N.d) (hdb : N'.dbar = N.dbar)
    (hdc : ∀ i j, N'.dc i j ≤ N.dc i j) (h : N'.IsWalkBound M w V) : N.IsWalkBound M w V := by
  refine h.mono fun a b δ hδ => ?_
  cases a <;> cases b <;> simp only [Network.duration, Option.some.injEq, reduceCtorEq] at hδ ⊢
  all_goals first
    | exact ⟨_, by rw [← hδ, hd], rfl⟩
    | exact ⟨_, by rw [← hδ, hdb], rfl⟩
    | exact ⟨_, hδ ▸ hdc _ _, rfl⟩

/-- The least central table that (T) allows: `max(|d i − d j|, |d̄ i − d̄ j|)`. -/
def Network.triLower (N : Network n) : Network n where
  d := N.d
  dbar := N.dbar
  dc i j :=
    max (max (N.d i - N.d j) (N.d j - N.d i)) (max (N.dbar i - N.dbar j) (N.dbar j - N.dbar i))

/-- (T) holds exactly when the central table is at least `Network.triLower`. -/
theorem Network.aTriHub2_iff_triLower_le (N : Network n) :
    N.ATriHub2 ↔ ∀ i j, N.triLower.dc i j ≤ N.dc i j := by
  simp only [Network.ATriHub2, Network.ATriHub, Network.triLower, max_le_iff]
  constructor
  · rintro ⟨h₁, h₂⟩ i j
    have := h₁ i j
    have := h₂ i j
    omega
  · intro h
    refine ⟨fun i j => ?_, fun i j => ?_⟩ <;> have := h i j <;> omega

theorem Network.triLower_aTriHub2 (N : Network n) : N.triLower.ATriHub2 :=
  (N.triLower.aTriHub2_iff_triLower_le).mpr fun _ _ => le_rfl

/-- Walk and route bounds on `Network.triLower` bound the cost under (T). -/
theorem Feasible.price_bound_hub2 {N : Network n} (hT : N.ATriHub2) {c : Fin n → ℕ} {q M : ℕ}
    {μ : Loc n → Loc n → ℕ} {V : ℕ → Loc n → WithTop ℤ} {ρ : Loc n → ℤ}
    (hV : N.triLower.IsWalkBound M (priceWeight c q μ) V) (hρ : N.triLower.IsRouteBound μ ρ)
    {v : ℤ} (hv : (v : WithTop ℤ) ≤ V M .cg) {P : Plan n t p} (hP : Feasible N P)
    (hM : planMakespan P ≤ M) :
    p * v + t * ρ .cg ≤ q * planCost c P :=
  hP.price_bound (Network.IsWalkBound.of_dc_le (N := N) (N' := N.triLower) rfl rfl
    ((N.aTriHub2_iff_triLower_le).mp hT) hV) (Network.IsRouteBound.of_network (N := N) hρ) hv hM

end ZenoFront
