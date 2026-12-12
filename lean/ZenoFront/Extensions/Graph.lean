/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Model.Front
public import ZenoFront.Checker.Simulate

/-!
# Flight graphs

Plans on an arbitrary table of flight durations, and a sound simulator for them.
-/

@[expose] public section

namespace ZenoFront

variable {n t p : ℕ}

structure FlightGraph (n : ℕ) where
  dur : Loc n → Loc n → Option ℕ

namespace FlightGraph

end FlightGraph

def Network.toGraph (N : Network n) : FlightGraph n := ⟨N.duration⟩

def GFlies (U : FlightGraph n) (ℓ : Leg n t) : Prop :=
  ∃ τ, U.dur ℓ.src ℓ.dst = some τ ∧ ℓ.arr = ℓ.dep + τ

structure GPlaneFeasible (U : FlightGraph n) (legs : List (Leg n t)) : Prop where
  flies : ∀ ℓ ∈ legs, GFlies U ℓ
  route : IsRoute .ci 0 legs
  ends : finalLoc .ci legs = .cg

structure GFeasible (U : FlightGraph n) (P : Plan n t p) : Prop where
  planes : ∀ k, GPlaneFeasible U (P k)
  pax : ∀ π, ∃ route : List (Leg n t), route.Perm (paxLegs P π) ∧ IsRoute .ci 0 route ∧
    finalLoc .ci route = .cg

theorem feasible_iff_gFeasible (N : Network n) (P : Plan n t p) :
    Feasible N P ↔ GFeasible N.toGraph P :=
  ⟨fun h => ⟨fun k => ⟨(h.planes k).flies, (h.planes k).route, (h.planes k).ends⟩, h.pax⟩,
    fun h => ⟨fun k => ⟨(h.planes k).flies, (h.planes k).route, (h.planes k).ends⟩, h.pax⟩⟩

theorem GFeasible.mono {U V : FlightGraph n}
    (hUV : ∀ a b τ, U.dur a b = some τ → V.dur a b = some τ) {P : Plan n t p}
    (h : GFeasible U P) : GFeasible V P :=
  ⟨fun k => ⟨fun ℓ hℓ => by
      obtain ⟨τ, hτ, harr⟩ := (h.planes k).flies ℓ hℓ
      exact ⟨τ, hUV _ _ _ hτ, harr⟩, (h.planes k).route, (h.planes k).ends⟩, h.pax⟩

/-! ### Simulation on a duration table -/

def legOKDur (U : FlightGraph n) (ℓ : Leg n t) : Bool :=
  match U.dur ℓ.src ℓ.dst with
  | some τ => ℓ.arr == ℓ.dep + τ
  | none => false

theorem gFlies_of_legOKDur {U : FlightGraph n} {ℓ : Leg n t} (h : legOKDur U ℓ = true) :
    GFlies U ℓ := by
  unfold legOKDur at h
  split at h
  · rename_i τ hτ
    exact ⟨τ, hτ, by simpa using h⟩
  · exact absurd h (by simp)

def planeOKDur (U : FlightGraph n) (legs : List (Leg n t)) : Bool :=
  legs.all (legOKDur U) && routeOK .ci 0 legs && decide (finalLoc .ci legs = .cg)

/-- Every plane, then every passenger (followed greedily), is feasible on the table. -/
def planOKDur (U : FlightGraph n) (P : Plan n t p) : Bool :=
  (List.finRange p).all (fun k => planeOKDur U (P k)) &&
    (let all := allLegs P
     (List.finRange t).all (paxOKIn all))

theorem gFeasible_of_planOKDur {U : FlightGraph n} {P : Plan n t p}
    (h : planOKDur U P = true) : GFeasible U P := by
  simp only [planOKDur, Bool.and_eq_true, List.all_eq_true, List.mem_finRange, true_implies] at h
  refine ⟨fun k => ?_, fun π => ?_⟩
  · have hk := h.1 k
    simp only [planeOKDur, Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq] at hk
    exact ⟨fun ℓ hℓ => gFlies_of_legOKDur (hk.1.1 ℓ hℓ), isRoute_of_routeOK hk.1.2, hk.2⟩
  · have := h.2 π
    simp only [paxOKIn, decide_eq_true_eq] at this
    exact follow_sound _ _ _ _ _ rfl this

/-! ### Locations and landing costs -/

/-- The locations, in order: `C_I`, the central vertices, `C_G`. -/
def allLocs (n : ℕ) : List (Loc n) := .ci :: (List.finRange n).map .city ++ [.cg]

theorem mem_allLocs : ∀ x : Loc n, x ∈ allLocs n
  | .ci => by simp [allLocs]
  | .city i => by simp [allLocs]
  | .cg => by simp [allLocs]

def locCost (c : Fin n → ℕ) : Loc n → ℕ
  | .city i => c i
  | _ => 0

end ZenoFront
