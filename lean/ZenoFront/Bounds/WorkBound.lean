/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Symmetric.Bridge
public import ZenoFront.Aligned.Aligned
public import ZenoFront.Scheduled.NSFront
public import ZenoFront.Bounds.RoleBound

/-!
# The work bound

A lower bound on the makespan of every feasible plan, for any central table, from a potential on
the locations.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n t p : ℕ}

/-! ### Potentials -/

/-- `φ` on the cities, `Φ` at `C_G`, `0` at `C_I`: no flight changes it by more than it lasts. -/
structure Network.IsPotential (N : Network n) (φ : Fin n → ℕ) (Φ : ℕ) : Prop where
  le_d : ∀ i, φ i ≤ N.d i
  goal_le : ∀ i, Φ ≤ φ i + N.dbar i
  le_goal : ∀ i, φ i ≤ Φ + N.dbar i
  central : ∀ i j, φ i ≤ φ j + N.dc i j ∧ φ j ≤ φ i + N.dc i j

/-- The potential of a location: `0` at `C_I`, `φ i` at city `i`, `Φ` at `C_G`. -/
def locPot (φ : Fin n → ℕ) (Φ : ℕ) : Loc n → ℕ
  | .ci => 0
  | .city i => φ i
  | .cg => Φ

@[simp] theorem locPot_ci (φ : Fin n → ℕ) (Φ : ℕ) : locPot φ Φ .ci = 0 := rfl
@[simp] theorem locPot_city (φ : Fin n → ℕ) (Φ : ℕ) (i : Fin n) : locPot φ Φ (.city i) = φ i := rfl
@[simp] theorem locPot_cg (φ : Fin n → ℕ) (Φ : ℕ) : locPot φ Φ .cg = Φ := rfl

/-- How much the potential rises along a leg (`0` if it falls). -/
def legRise (φ : Fin n → ℕ) (Φ : ℕ) (ℓ : Leg n t) : ℕ := locPot φ Φ ℓ.dst - locPot φ Φ ℓ.src

/-- How much the potential falls along a leg (`0` if it rises). -/
def legFall (φ : Fin n → ℕ) (Φ : ℕ) (ℓ : Leg n t) : ℕ := locPot φ Φ ℓ.src - locPot φ Φ ℓ.dst

/-- The total rise of the potential along a list of legs. -/
def riseSum (φ : Fin n → ℕ) (Φ : ℕ) (legs : List (Leg n t)) : ℕ := (legs.map (legRise φ Φ)).sum

/-- The total fall of the potential along a list of legs. -/
def fallSum (φ : Fin n → ℕ) (Φ : ℕ) (legs : List (Leg n t)) : ℕ := (legs.map (legFall φ Φ)).sum

/-- Along a route from `x`: `locPot x + rises = locPot (end) + falls`. -/
theorem locPot_add_riseSum (φ : Fin n → ℕ) (Φ : ℕ) : ∀ (legs : List (Leg n t)) (x : Loc n)
    (τ : ℕ), IsRoute x τ legs →
    locPot φ Φ x + riseSum φ Φ legs = locPot φ Φ (finalLoc x legs) + fallSum φ Φ legs
  | [], _, _, _ => by simp [riseSum, fallSum]
  | ℓ :: rest, x, τ, h => by
    obtain ⟨hsrc, -, hrest⟩ := h
    have ih := locPot_add_riseSum φ Φ rest ℓ.dst ℓ.arr hrest
    simp only [riseSum, fallSum, List.map_cons, List.sum_cons, finalLoc_cons, legRise,
      legFall] at ih ⊢
    subst hsrc
    omega

/-- A flight lasts at least the change of the potential between its ends. -/
theorem Network.IsPotential.legRise_add_legFall_le {N : Network n} {φ : Fin n → ℕ} {Φ : ℕ}
    (hφ : N.IsPotential φ Φ) {ℓ : Leg n t} (h : Flies N ℓ) :
    legRise φ Φ ℓ + legFall φ Φ ℓ ≤ ℓ.arr - ℓ.dep := by
  obtain ⟨src, dst, dep, arr, pax⟩ := ℓ
  obtain ⟨τ, hdur, harr⟩ := h
  simp only at hdur harr
  simp only [legRise, legFall]
  cases src with
  | ci =>
    cases dst with
    | ci => simp [Network.duration] at hdur
    | cg => simp [Network.duration] at hdur
    | city i =>
      simp only [Network.duration, Option.some.injEq] at hdur
      have := hφ.le_d i
      simp only [locPot_ci, locPot_city]
      omega
  | cg =>
    cases dst with
    | ci => simp [Network.duration] at hdur
    | cg => simp [Network.duration] at hdur
    | city i =>
      simp only [Network.duration, Option.some.injEq] at hdur
      have := hφ.goal_le i
      have := hφ.le_goal i
      simp only [locPot_cg, locPot_city]
      omega
  | city i =>
    cases dst with
    | ci =>
      simp only [Network.duration, Option.some.injEq] at hdur
      have := hφ.le_d i
      simp only [locPot_ci, locPot_city]
      omega
    | cg =>
      simp only [Network.duration, Option.some.injEq] at hdur
      have := hφ.goal_le i
      have := hφ.le_goal i
      simp only [locPot_cg, locPot_city]
      omega
    | city j =>
      simp only [Network.duration, Option.some.injEq] at hdur
      have := hφ.central i j
      simp only [locPot_city]
      omega

/-- The legs of a list of flights last at least its rises plus its falls. -/
theorem Network.IsPotential.riseSum_add_fallSum_le {N : Network n} {φ : Fin n → ℕ} {Φ : ℕ}
    (hφ : N.IsPotential φ Φ) : ∀ legs : List (Leg n t), (∀ ℓ ∈ legs, Flies N ℓ) →
    riseSum φ Φ legs + fallSum φ Φ legs ≤ durSum legs
  | [], _ => by simp [riseSum, fallSum, durSum]
  | ℓ :: rest, h => by
    have ih := hφ.riseSum_add_fallSum_le rest fun m hm => h m (List.mem_cons_of_mem _ hm)
    have h₁ := hφ.legRise_add_legFall_le (h ℓ List.mem_cons_self)
    simp only [riseSum, fallSum, durSum, List.map_cons, List.sum_cons] at ih ⊢
    omega

/-- `Φ` is at most the duration of every route of flights from `C_I` to `C_G`. -/
theorem Network.IsPotential.le_durSum {N : Network n} {φ : Fin n → ℕ} {Φ : ℕ}
    (hφ : N.IsPotential φ Φ) {legs : List (Leg n t)} {τ : ℕ} (hfly : ∀ ℓ ∈ legs, Flies N ℓ)
    (hroute : IsRoute .ci τ legs) (hend : finalLoc .ci legs = .cg) : Φ ≤ durSum legs := by
  have h₀ := locPot_add_riseSum φ Φ legs .ci τ hroute
  have h₁ := hφ.riseSum_add_fallSum_le legs hfly
  rw [hend] at h₀
  simp only [locPot_ci, locPot_cg] at h₀
  omega

/-! ### Passengers and planes -/

/-- Summed over passengers, a quantity on each one's legs is at most its sum over all legs. -/
theorem sum_paxLegs_le (f : Leg n t → ℕ) : ∀ L : List (Leg n t),
    ∑ π : Fin t, ((L.filter fun ℓ => decide (ℓ.pax = some π)).map f).sum ≤ (L.map f).sum
  | [] => by simp
  | ℓ :: L => by
    have ih := sum_paxLegs_le f L
    have hsplit : ∀ π : Fin t, (((ℓ :: L).filter fun ℓ => decide (ℓ.pax = some π)).map f).sum =
        (if ℓ.pax = some π then f ℓ else 0) +
          ((L.filter fun ℓ => decide (ℓ.pax = some π)).map f).sum := by
      intro π
      by_cases hπ : ℓ.pax = some π <;> simp [hπ]
    have hone : ∑ π : Fin t, (if ℓ.pax = some π then f ℓ else 0) ≤ f ℓ := by
      cases hpax : ℓ.pax with
      | none => simp
      | some π₀ => simp [Finset.sum_ite_eq]
    simp only [hsplit, Finset.sum_add_distrib, List.map_cons, List.sum_cons]
    omega

theorem sum_map_flatMap (P : Plan n t p) (f : Leg n t → ℕ) : ∀ l : List (Fin p),
    ((l.flatMap P).map f).sum = (l.map fun k => ((P k).map f).sum).sum
  | [] => rfl
  | k :: l => by simp [List.flatMap_cons, sum_map_flatMap P f l]

/-- A sum over all legs of a plan is the sum over its planes. -/
theorem sum_map_allLegs (P : Plan n t p) (f : Leg n t → ℕ) :
    ((allLegs P).map f).sum = ∑ k, ((P k).map f).sum := by
  rw [allLegs, sum_map_flatMap, Fin.sum_univ_def]

/-- `t · Φ ≤ p · ⌊(M + Φ) / 2⌋` when planes and passengers follow routes. -/
theorem work_bound_div_of_routes {N : Network n} {φ : Fin n → ℕ} {Φ : ℕ}
    (hφ : N.IsPotential φ Φ) {P : Plan n t p} (hfly : ∀ k, ∀ ℓ ∈ P k, Flies N ℓ)
    (hroute : ∀ k, IsRoute .ci 0 (P k)) (hend : ∀ k, locPot φ Φ (finalLoc .ci (P k)) ≤ Φ)
    (hpax : ∀ π : Fin t, ∃ route : List (Leg n t), route.Perm (paxLegs P π) ∧
      IsRoute .ci 0 route ∧ finalLoc .ci route = .cg) :
    t * Φ ≤ p * ((planMakespan P + Φ) / 2) := by
  -- Every passenger's legs rise by at least `Φ`.
  have hpaxΦ : ∀ π, Φ ≤ riseSum φ Φ (paxLegs P π) := by
    intro π
    obtain ⟨route, hperm, hr, hfin⟩ := hpax π
    have h := locPot_add_riseSum φ Φ route .ci 0 hr
    have e : riseSum φ Φ route = riseSum φ Φ (paxLegs P π) := (hperm.map _).sum_eq
    rw [hfin, e] at h
    simp only [locPot_ci, locPot_cg] at h
    omega
  have hF : t * Φ ≤ ∑ k, riseSum φ Φ (P k) :=
    calc t * Φ = ∑ _π : Fin t, Φ := by simp
      _ ≤ ∑ π, riseSum φ Φ (paxLegs P π) := Finset.sum_le_sum fun π _ => hpaxΦ π
      _ ≤ riseSum φ Φ (allLegs P) := sum_paxLegs_le _ _
      _ = ∑ k, riseSum φ Φ (P k) := sum_map_allLegs P _
  -- Every plane rises by at most `⌊(M + Φ) / 2⌋`.
  have hk : ∀ k, riseSum φ Φ (P k) ≤ (planMakespan P + Φ) / 2 := by
    intro k
    have h₀ := locPot_add_riseSum φ Φ (P k) .ci 0 (hroute k)
    have h₁ := hφ.riseSum_add_fallSum_le (P k) (hfly k)
    have h₂ := add_durSum_le_endTime (P k) .ci 0 (hroute k) fun ℓ hℓ => (hfly k ℓ hℓ).dep_le_arr
    have h₃ := endTime_le_planMakespan P k
    have h₄ := hend k
    simp only [locPot_ci] at h₀
    omega
  calc t * Φ ≤ ∑ k, riseSum φ Φ (P k) := hF
    _ ≤ ∑ _k : Fin p, (planMakespan P + Φ) / 2 := Finset.sum_le_sum fun k _ => hk k
    _ = p * ((planMakespan P + Φ) / 2) := by simp

/-- `2 t Φ ≤ p (M + Φ)`, from routes. -/
theorem work_bound_of_routes {N : Network n} {φ : Fin n → ℕ} {Φ : ℕ}
    (hφ : N.IsPotential φ Φ) {P : Plan n t p} (hfly : ∀ k, ∀ ℓ ∈ P k, Flies N ℓ)
    (hroute : ∀ k, IsRoute .ci 0 (P k)) (hend : ∀ k, locPot φ Φ (finalLoc .ci (P k)) ≤ Φ)
    (hpax : ∀ π : Fin t, ∃ route : List (Leg n t), route.Perm (paxLegs P π) ∧
      IsRoute .ci 0 route ∧ finalLoc .ci route = .cg) :
    2 * t * Φ ≤ p * (planMakespan P + Φ) := by
  have h := work_bound_div_of_routes hφ hfly hroute hend hpax
  calc 2 * t * Φ = 2 * (t * Φ) := by ring
    _ ≤ 2 * (p * ((planMakespan P + Φ) / 2)) := Nat.mul_le_mul_left 2 h
    _ = p * (2 * ((planMakespan P + Φ) / 2)) := by ring
    _ ≤ p * (planMakespan P + Φ) := Nat.mul_le_mul_left p (Nat.mul_div_le _ 2)

/-- `⌈a / p⌉ ≤ M` as soon as `a ≤ M · p`, with `⌈a / p⌉` written `(a + p − 1) / p` in `ℕ`. -/
theorem ceil_div_le_of_le_mul {a M : ℕ} (h : a ≤ M * p) : (a + p - 1) / p ≤ M := by
  rcases Nat.eq_zero_or_pos p with rfl | hp
  · simp
  have hlt : a + p - 1 < (M + 1) * p := by
    rw [Nat.add_mul, Nat.one_mul]
    omega
  exact Nat.le_of_lt_succ ((Nat.div_lt_iff_lt_mul hp).mpr hlt)

/-- The `⌈·⌉` form of an additive work bound: `⌈(2t − p) Φ / p⌉ ≤ M`. -/
theorem ceil_work_le_of_le {Φ M : ℕ} (h : 2 * t * Φ ≤ p * (M + Φ)) :
    ((2 * t - p) * Φ + p - 1) / p ≤ M := by
  refine ceil_div_le_of_le_mul ?_
  rcases Nat.le_total p (2 * t) with hle | hle
  · have e : (2 * t - p) * Φ + p * Φ = 2 * t * Φ := by
      rw [← Nat.add_mul, Nat.sub_add_cancel hle]
    have h' : 2 * t * Φ ≤ M * p + p * Φ := by
      rw [Nat.mul_comm M p, ← Nat.mul_add]
      exact h
    omega
  · simp [Nat.sub_eq_zero_of_le hle]

/-! ### The bound -/

/-- `t · Φ ≤ p · ⌊(M + Φ) / 2⌋`. -/
theorem Feasible.work_bound_div {N : Network n} {φ : Fin n → ℕ} {Φ : ℕ}
    (hφ : N.IsPotential φ Φ) {P : Plan n t p} (hP : Feasible N P) :
    t * Φ ≤ p * ((planMakespan P + Φ) / 2) :=
  work_bound_div_of_routes hφ (fun k => (hP.planes k).flies) (fun k => (hP.planes k).route)
    (fun k => by rw [(hP.planes k).ends]; exact le_rfl) hP.pax

/-- `2 t Φ ≤ p (M + Φ)`, that is `p M ≥ (2t − p) Φ`. -/
theorem Feasible.work_bound {N : Network n} {φ : Fin n → ℕ} {Φ : ℕ}
    (hφ : N.IsPotential φ Φ) {P : Plan n t p} (hP : Feasible N P) :
    2 * t * Φ ≤ p * (planMakespan P + Φ) :=
  work_bound_of_routes hφ (fun k => (hP.planes k).flies) (fun k => (hP.planes k).route)
    (fun k => by rw [(hP.planes k).ends]; exact le_rfl) hP.pax

/-- `⌈(2t − p) Φ / p⌉ ≤ M`. -/
theorem Feasible.work_bound_ceil {N : Network n} {φ : Fin n → ℕ} {Φ : ℕ}
    (hφ : N.IsPotential φ Φ) {P : Plan n t p} (hP : Feasible N P) :
    ((2 * t - p) * Φ + p - 1) / p ≤ planMakespan P :=
  ceil_work_le_of_le (hP.work_bound hφ)

/-- The work bound for planes that may end anywhere, when `φ i ≤ Φ` for every city. -/
theorem FeasibleAnywhere.work_bound {N : Network n} {φ : Fin n → ℕ} {Φ : ℕ}
    (hφ : N.IsPotential φ Φ) (hcap : ∀ i, φ i ≤ Φ) {P : Plan n t p}
    (hP : FeasibleAnywhere N P) : 2 * t * Φ ≤ p * (planMakespan P + Φ) :=
  work_bound_of_routes hφ (fun k => (hP.planes k).flies) (fun k => (hP.planes k).route)
    (fun k => by
      cases finalLoc .ci (P k) with
      | ci => simp
      | cg => simp
      | city i => simpa using hcap i) hP.pax

/-- The sharper form for planes that may end anywhere. -/
theorem FeasibleAnywhere.work_bound_div {N : Network n} {φ : Fin n → ℕ} {Φ : ℕ}
    (hφ : N.IsPotential φ Φ) (hcap : ∀ i, φ i ≤ Φ) {P : Plan n t p}
    (hP : FeasibleAnywhere N P) : t * Φ ≤ p * ((planMakespan P + Φ) / 2) :=
  work_bound_div_of_routes hφ (fun k => (hP.planes k).flies) (fun k => (hP.planes k).route)
    (fun k => by
      cases finalLoc .ci (P k) with
      | ci => simp
      | cg => simp
      | city i => simpa using hcap i) hP.pax

/-- The `⌈·⌉` form for planes that may end anywhere. -/
theorem FeasibleAnywhere.work_bound_ceil {N : Network n} {φ : Fin n → ℕ} {Φ : ℕ}
    (hφ : N.IsPotential φ Φ) (hcap : ∀ i, φ i ≤ Φ) {P : Plan n t p}
    (hP : FeasibleAnywhere N P) : ((2 * t - p) * Φ + p - 1) / p ≤ planMakespan P :=
  ceil_work_le_of_le (hP.work_bound hφ hcap)

/-! ### Under the hub triangles -/

/-- The hub triangles through `C_G`: `d̄_j ≤ d̄_i + dc i j` and `d̄_i ≤ dc i j + d̄_j`. -/
def Network.ATriHubGoal (N : Network n) : Prop :=
  ∀ i j : Fin n, N.dbar j ≤ N.dbar i + N.dc i j ∧ N.dbar i ≤ N.dc i j + N.dbar j

theorem Network.ATriHub2.hub {N : Network n} (h : N.ATriHub2) : N.ATriHub := h.1

/-- Under the triangles through `C_I`, `min(d i, Φ)` is a potential if `Φ ≤ min_i (d i + d̄ i)`. -/
theorem Network.ATriHub.isPotential {N : Network n} (h : N.ATriHub) {Φ : ℕ}
    (hΦ : ∀ i, Φ ≤ N.d i + N.dbar i) : N.IsPotential (fun i => min (N.d i) Φ) Φ where
  le_d i := min_le_left _ _
  goal_le i := by have := hΦ i; omega
  le_goal i := by omega
  central i j := by have := h i j; omega

/-- Under the triangles through `C_G`, `Φ − min(d̄ i, Φ)` is a potential for such `Φ`. -/
theorem Network.ATriHubGoal.isPotential {N : Network n} (h : N.ATriHubGoal) {Φ : ℕ}
    (hΦ : ∀ i, Φ ≤ N.d i + N.dbar i) : N.IsPotential (fun i => Φ - min (N.dbar i) Φ) Φ where
  le_d i := by have := hΦ i; omega
  goal_le i := by omega
  le_goal i := by omega
  central i j := by have := h i j; omega

/-- On a symmetric table, shortest-route inequalities for `δ` make `min(δ i, Φ)` a potential. -/
theorem Network.isPotential_of_symm {N : Network n} (hsym : ∀ i j, N.dc i j = N.dc j i)
    {δ : Fin n → ℕ} (hd : ∀ i, δ i ≤ N.d i) (hstep : ∀ i j, δ j ≤ δ i + N.dc i j) {Φ : ℕ}
    (hΦ : ∀ i, Φ ≤ δ i + N.dbar i) : N.IsPotential (fun i => min (δ i) Φ) Φ where
  le_d i := (min_le_left _ _).trans (hd i)
  goal_le i := by have := hΦ i; omega
  le_goal i := by omega
  central i j := by have := hstep i j; have := hstep j i; have := hsym i j; omega

/-- The work bound under the hub triangles through `C_I`. -/
theorem Feasible.work_bound_hub {N : Network n} (h : N.ATriHub) {Φ : ℕ}
    (hΦ : ∀ i, Φ ≤ N.d i + N.dbar i) {P : Plan n t p} (hP : Feasible N P) :
    2 * t * Φ ≤ p * (planMakespan P + Φ) :=
  hP.work_bound (h.isPotential hΦ)

/-- The work bound under the hub triangles through `C_G`. -/
theorem Feasible.work_bound_goal {N : Network n} (h : N.ATriHubGoal) {Φ : ℕ}
    (hΦ : ∀ i, Φ ≤ N.d i + N.dbar i) {P : Plan n t p} (hP : Feasible N P) :
    2 * t * Φ ≤ p * (planMakespan P + Φ) :=
  hP.work_bound (h.isPotential hΦ)

/-- The work bound under (T). -/
theorem Feasible.work_bound_hub2 {N : Network n} (h : N.ATriHub2) {Φ : ℕ}
    (hΦ : ∀ i, Φ ≤ N.d i + N.dbar i) {P : Plan n t p} (hP : Feasible N P) :
    2 * t * Φ ≤ p * (planMakespan P + Φ) :=
  hP.work_bound_hub h.hub hΦ

/-- The same for planes that may end anywhere, under the hub triangles through `C_I`. -/
theorem FeasibleAnywhere.work_bound_hub {N : Network n} (h : N.ATriHub) {Φ : ℕ}
    (hΦ : ∀ i, Φ ≤ N.d i + N.dbar i) {P : Plan n t p} (hP : FeasibleAnywhere N P) :
    2 * t * Φ ≤ p * (planMakespan P + Φ) :=
  hP.work_bound (h.isPotential hΦ) fun _ => min_le_right _ _

/-- The same for planes that may end anywhere, under the hub triangles through `C_G`. -/
theorem FeasibleAnywhere.work_bound_goal {N : Network n} (h : N.ATriHubGoal) {Φ : ℕ}
    (hΦ : ∀ i, Φ ≤ N.d i + N.dbar i) {P : Plan n t p} (hP : FeasibleAnywhere N P) :
    2 * t * Φ ≤ p * (planMakespan P + Φ) :=
  hP.work_bound (h.isPotential hΦ) fun _ => Nat.sub_le _ _

/-! ### The bound computed from the hub durations -/

/-- `W = ⌈(2t − p) · Φ / p⌉` with `Φ = min_i (d i + d̄ i)`. -/
def workBound (d dbar : Fin n → ℕ) (t p : ℕ) : ℕ :=
  ((2 * t - p) * minOf (fun i => d i + dbar i) + p - 1) / p

/-- Under either family of hub triangles, every feasible plan has makespan at least `W`. -/
theorem Feasible.workBound_le_makespan {N : Network n} (h : N.ATriHub ∨ N.ATriHubGoal)
    {P : Plan n t p} (hP : Feasible N P) : workBound N.d N.dbar t p ≤ planMakespan P := by
  have hΦ : ∀ i, minOf (fun i => N.d i + N.dbar i) ≤ N.d i + N.dbar i := minOf_le _
  rcases h with h | h
  · exact ceil_work_le_of_le (hP.work_bound_hub h hΦ)
  · exact ceil_work_le_of_le (hP.work_bound_goal h hΦ)

/-- The same for planes that may end anywhere. -/
theorem FeasibleAnywhere.workBound_le_makespan {N : Network n} (h : N.ATriHub ∨ N.ATriHubGoal)
    {P : Plan n t p} (hP : FeasibleAnywhere N P) : workBound N.d N.dbar t p ≤ planMakespan P := by
  have hΦ : ∀ i, minOf (fun i => N.d i + N.dbar i) ≤ N.d i + N.dbar i := minOf_le _
  rcases h with h | h
  · exact ceil_work_le_of_le (hP.work_bound_hub h hΦ)
  · exact ceil_work_le_of_le (hP.work_bound_goal h hΦ)

/-! ### Networks on which the bound `W` holds -/

/-- Every feasible plan has makespan at least `W = ⌈(2t − p) · min_i (d i + d̄ i) / p⌉`. -/
def WorkBounded (N : Network n) (t p : ℕ) : Prop :=
  ∀ ⦃P : Plan n t p⦄, Feasible N P → workBound N.d N.dbar t p ≤ planMakespan P

/-- The work bound holds under the hub triangles through `C_I` or through `C_G`. -/
theorem workBounded_of_hub {N : Network n} (h : N.ATriHub ∨ N.ATriHubGoal) :
    WorkBounded N t p :=
  fun _ hP => hP.workBound_le_makespan h

/-- The work bound holds under (T). -/
theorem Network.ATriHub2.workBounded {N : Network n} (h : N.ATriHub2) : WorkBounded N t p :=
  workBounded_of_hub (.inl h.hub)

/-- The work bound holds under schedulable domination, whatever the central table. -/
theorem SchedDominated.workBounded {N : Network n} (hD : SchedDominated N t p) :
    WorkBounded N t p := by
  intro P hP
  obtain ⟨cfg, hsize, -, -, hload⟩ := hD.exists_roleConfig hP
  refine ceil_div_le_of_le_mul ?_
  have hsum := sum_roleLoad_eq_load_fill N.d N.dbar N.dc cfg
  have hfill := card_mul_minOf_le_sum (fillW N.d N.dbar) (∑ k, cfg.groups k)
  have hcard : (∑ k, cfg.groups k).card = 2 * t - p := by
    rw [← hsize, size_eq_card_landings]
    rfl
  have hle : ∑ k, cfg.roleLoad N k ≤ ∑ _k : Fin p, planMakespan P :=
    Finset.sum_le_sum fun k _ => hload k
  simp only [Finset.sum_const, Finset.card_univ, Fintype.card_fin, smul_eq_mul] at hle
  rw [hcard] at hfill
  calc (2 * t - p) * minOf (fun i => N.d i + N.dbar i)
      ≤ ((∑ k, cfg.groups k).map (fillW N.d N.dbar)).sum := hfill
    _ = ∑ k, cfg.roleLoad N k := hsum.symm
    _ ≤ p * planMakespan P := hle
    _ = planMakespan P * p := Nat.mul_comm _ _

end ZenoFront
