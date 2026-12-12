/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Bounds.PriceBound

/-!
# The price bound with charges on the landings

The price bound with an integer charge on every landing in a city, and its use on the plans whose
landings per city lie in a box.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n t p : ℕ}

/-- `1` if the leg lands in the city `x`, `0` otherwise. -/
def legLands (x : Fin n) (ℓ : Leg n t) : ℕ := if ℓ.dst = .city x then 1 else 0

/-- The number of landings of a plan in the city `x`, over all its planes. -/
def landCount (x : Fin n) (P : Plan n t p) : ℕ := ∑ k, ((P k).map (legLands x)).sum

/-- The landings of a list of legs in `x` are the multiplicity of `x` in `routeLandings`. -/
theorem sum_legLands_eq_count (x : Fin n) : ∀ legs : List (Leg n t),
    (legs.map (legLands x)).sum = (routeLandings legs).count x
  | [] => by simp [routeLandings]
  | ⟨src, dst, dep, arr, pax⟩ :: rest => by
    have ih := sum_legLands_eq_count x rest
    simp only [List.map_cons, List.sum_cons, ih, legLands]
    cases dst with
    | ci => simp [routeLandings]
    | cg => simp [routeLandings]
    | city i =>
      by_cases h : i = x
      · subst h
        simp [routeLandings, add_comm]
      · have h' : x ≠ i := fun e => h e.symm
        simp [routeLandings, h, Multiset.count_cons_of_ne h']

theorem landCount_eq_count (x : Fin n) (P : Plan n t p) :
    landCount x P = (planLandings P).count x := by
  simp only [landCount, planLandings, sum_legLands_eq_count, Multiset.count_sum']

/-- The charge of a location: `ch x` at the city `x`, `0` at a hub. -/
def locCharge (ch : Fin n → ℤ) : Loc n → ℤ
  | .city i => ch i
  | _ => 0

/-- The weight `q · c(b) − μ a b`, plus `ch b` when `b` is a city. -/
def landWeight (c : Fin n → ℕ) (q : ℕ) (μ : Loc n → Loc n → ℕ) (ch : Fin n → ℤ) (a b : Loc n) :
    ℤ :=
  priceWeight c q μ a b + locCharge ch b

/-- The charge of the destination of a leg, as a sum over the cities. -/
theorem locCharge_dst (ch : Fin n → ℤ) (ℓ : Leg n t) :
    locCharge ch ℓ.dst = ∑ x, ch x * (legLands x ℓ : ℤ) := by
  unfold legLands
  cases h : ℓ.dst with
  | ci => simp [locCharge]
  | cg => simp [locCharge]
  | city i => simp [locCharge, Loc.city.injEq, Finset.sum_ite_eq]

/-- Charged weights sum to `q · cost − prices + ∑ x, ch x · (landings in x)`. -/
theorem sum_legWeight_landWeight (c : Fin n → ℕ) (q : ℕ) (μ : Loc n → Loc n → ℕ)
    (ch : Fin n → ℤ) :
    ∀ legs : List (Leg n t), (legs.map (legWeight (landWeight c q μ ch))).sum =
      q * ((legs.map (landCost c)).sum : ℤ) - ((legs.map (legPrice μ)).sum : ℤ) +
        ∑ x, ch x * ((legs.map (legLands x)).sum : ℤ)
  | [] => by simp
  | ℓ :: rest => by
    have ih := sum_legWeight_landWeight c q μ ch rest
    simp only [List.map_cons, List.sum_cons, ih]
    push_cast
    simp only [legWeight, landWeight, priceWeight, legPrice, landCost_eq_locCost, locCharge_dst,
      mul_add, Finset.sum_add_distrib]
    ring

/-- `p · v + t · ρ C_G ≤ q · cost + ∑ x, ch x · (landings in x)` for every `v ≤ V M C_G`. -/
theorem Feasible.price_bound_landings {N : Network n} {c : Fin n → ℕ} {q M : ℕ}
    {μ : Loc n → Loc n → ℕ} {ch : Fin n → ℤ} {V : ℕ → Loc n → WithTop ℤ} {ρ : Loc n → ℤ}
    (hV : N.IsWalkBound M (landWeight c q μ ch) V) (hρ : N.IsRouteBound μ ρ) {v : ℤ}
    (hv : (v : WithTop ℤ) ≤ V M .cg) {P : Plan n t p} (hP : Feasible N P)
    (hM : planMakespan P ≤ M) :
    p * v + t * ρ .cg ≤ q * planCost c P + ∑ x, ch x * (landCount x P : ℤ) := by
  have hk : ∀ k, v ≤ ((P k).map (legWeight (landWeight c q μ ch))).sum := fun k =>
    WithTop.coe_le_coe.mp
      (hv.trans (hV.le_planeSum (hP.planes k) ((endTime_le_planMakespan P k).trans hM)))
  have hplanes : (p : ℤ) * v ≤ ∑ k, ((P k).map (legWeight (landWeight c q μ ch))).sum :=
    calc (p : ℤ) * v = ∑ _k : Fin p, v := by simp
      _ ≤ _ := Finset.sum_le_sum fun k _ => hk k
  have hw : ∑ k, ((P k).map (legWeight (landWeight c q μ ch))).sum =
      q * (planCost c P : ℤ) - ((∑ k, ((P k).map (legPrice μ)).sum : ℕ) : ℤ) +
        ∑ x, ch x * (landCount x P : ℤ) := by
    simp only [sum_legWeight_landWeight, planCost, landCount, Finset.sum_add_distrib,
      Finset.sum_sub_distrib]
    push_cast
    rw [Finset.mul_sum, Finset.sum_comm (γ := Fin p)]
    simp only [Finset.mul_sum]
  have hpax := hP.route_bound_le hρ
  rw [hw] at hplanes
  linarith

/-! ### Boxes -/

/-- A box: per city, the least number of landings and, if any, the largest. -/
abbrev LandBox (n : ℕ) := Fin n → ℕ × Option ℕ

/-- The box of all plans. -/
def LandBox.all (n : ℕ) : LandBox n := fun _ => (0, none)

/-- The landings of the plan are in the box. -/
def InBox (B : LandBox n) (P : Plan n t p) : Prop :=
  ∀ x, (B x).1 ≤ landCount x P ∧ ∀ h ∈ (B x).2, landCount x P ≤ h

theorem inBox_all (P : Plan n t p) : InBox (LandBox.all n) P := fun _ => ⟨Nat.zero_le _, by
  simp [LandBox.all]⟩

/-- The end of a city's range that its charge reads: upper for `ch ≥ 0`, lower otherwise. -/
def boxEnd (B : LandBox n) (ch : Fin n → ℤ) (x : Fin n) : ℕ :=
  if 0 ≤ ch x then (B x).2.getD 0 else (B x).1

/-- Every city with a charge `> 0` has an upper end. -/
def chargeSideOK (B : LandBox n) (ch : Fin n → ℤ) : Bool :=
  decide (∀ x, ch x ≤ 0 ∨ (B x).2.isSome = true)

/-- The charge times the landings is at most the charge times the end of the range. -/
theorem charge_mul_le {ch : ℤ} {L lo : ℕ} {hi : Option ℕ} (hlo : lo ≤ L)
    (hhi : ∀ h ∈ hi, L ≤ h) (hside : ch ≤ 0 ∨ hi.isSome = true) :
    ch * (L : ℤ) ≤ ch * ((if 0 ≤ ch then hi.getD 0 else lo : ℕ) : ℤ) := by
  split_ifs with h0
  · rcases hside with hneg | hsome
    · have : ch = 0 := le_antisymm hneg h0
      simp [this]
    · obtain ⟨h, rfl⟩ := Option.isSome_iff_exists.mp hsome
      have hL : (L : ℤ) ≤ h := by exact_mod_cast hhi h rfl
      simpa using mul_le_mul_of_nonneg_left hL h0
  · have hneg : ch ≤ 0 := (not_le.mp h0).le
    have hL : (lo : ℤ) ≤ L := by exact_mod_cast hlo
    exact mul_le_mul_of_nonpos_left hL hneg

/-- `p · v + t · ρ C_G − ∑ x, ch x · k x ≤ q · cost` for a plan in the box. -/
theorem Feasible.price_bound_landings_of_mem {N : Network n} {c : Fin n → ℕ} {q M : ℕ}
    {μ : Loc n → Loc n → ℕ} {ch : Fin n → ℤ} {V : ℕ → Loc n → WithTop ℤ} {ρ : Loc n → ℤ}
    (hV : N.IsWalkBound M (landWeight c q μ ch) V) (hρ : N.IsRouteBound μ ρ) {v : ℤ}
    (hv : (v : WithTop ℤ) ≤ V M .cg) {P : Plan n t p} (hP : Feasible N P)
    (hM : planMakespan P ≤ M) {B : LandBox n} (hB : InBox B P)
    (hside : chargeSideOK B ch = true) :
    p * v + t * ρ .cg - ∑ x, ch x * (boxEnd B ch x : ℤ) ≤ q * planCost c P := by
  have h := hP.price_bound_landings hV hρ hv hM
  have hside' : ∀ x, ch x ≤ 0 ∨ (B x).2.isSome = true := by simpa [chargeSideOK] using hside
  have h' : ∑ x, ch x * (landCount x P : ℤ) ≤ ∑ x, ch x * (boxEnd B ch x : ℤ) :=
    Finset.sum_le_sum fun x _ => charge_mul_le (hB x).1 (hB x).2 (hside' x)
  linarith

/-- The box bound from a network with the same hubs and a nowhere longer central table. -/
theorem Feasible.price_bound_landings_tri {N N' : Network n} (hd : N'.d = N.d)
    (hdb : N'.dbar = N.dbar) (hdc : ∀ i j, N'.dc i j ≤ N.dc i j) {c : Fin n → ℕ} {q M : ℕ}
    {μ : Loc n → Loc n → ℕ} {ch : Fin n → ℤ} {V : ℕ → Loc n → WithTop ℤ} {ρ : Loc n → ℤ}
    (hV : N'.IsWalkBound M (landWeight c q μ ch) V) (hρ : N'.IsRouteBound μ ρ) {v : ℤ}
    (hv : (v : WithTop ℤ) ≤ V M .cg) {P : Plan n t p} (hP : Feasible N P)
    (hM : planMakespan P ≤ M) {B : LandBox n} (hB : InBox B P)
    (hside : chargeSideOK B ch = true) :
    p * v + t * ρ .cg - ∑ x, ch x * (boxEnd B ch x : ℤ) ≤ q * planCost c P :=
  hP.price_bound_landings_of_mem (Network.IsWalkBound.of_dc_le hd hdb hdc hV)
    (Network.IsRouteBound.of_network (N := N) hρ) hv hM hB hside

end ZenoFront
