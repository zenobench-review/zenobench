/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Model.Model
public import Mathlib.Data.List.Perm.Basic
public import Mathlib.Order.Lattice

/-!
# Plans and their feasibility

Locations, legs, plans on a network with arbitrary central durations, feasibility, cost and
makespan.
-/

@[expose] public section

namespace ZenoFront

/-- Locations: the initial hub `C_I`, the central cities, and the goal hub `C_G`. -/
inductive Loc (n : ℕ) where
  | ci : Loc n
  | city (i : Fin n) : Loc n
  | cg : Loc n
  deriving DecidableEq, Repr

namespace Loc

variable {n : ℕ}

def isHub : Loc n → Bool
  | city _ => false
  | _ => true

def isCI : Loc n → Bool
  | ci => true
  | _ => false

def isCG : Loc n → Bool
  | cg => true
  | _ => false

@[simp] theorem isHub_ci : (ci : Loc n).isHub = true := rfl
@[simp] theorem isHub_cg : (cg : Loc n).isHub = true := rfl
@[simp] theorem isHub_city (i : Fin n) : (city i).isHub = false := rfl
@[simp] theorem isCI_ci : (ci : Loc n).isCI = true := rfl
@[simp] theorem isCI_cg : (cg : Loc n).isCI = false := rfl
@[simp] theorem isCI_city (i : Fin n) : (city i).isCI = false := rfl
@[simp] theorem isCG_ci : (ci : Loc n).isCG = false := rfl
@[simp] theorem isCG_cg : (cg : Loc n).isCG = true := rfl
@[simp] theorem isCG_city (i : Fin n) : (city i).isCG = false := rfl

end Loc

/-- A leg: a flight of one plane from `src` to `dst`, leaving at `dep` and arriving at `arr`,
carrying passenger `pax` (or none). -/
structure Leg (n t : ℕ) where
  src : Loc n
  dst : Loc n
  dep : ℕ
  arr : ℕ
  pax : Option (Fin t)
  deriving DecidableEq, Repr

/-- A plan: the legs of every plane, in flight order. -/
abbrev Plan (n t p : ℕ) := Fin p → List (Leg n t)

/-- Durations from `C_I` (`d`) and from `C_G` (`dbar`) to each city, and between cities (`dc`). -/
structure Network (n : ℕ) where
  d : Fin n → ℕ
  dbar : Fin n → ℕ
  dc : Fin n → Fin n → ℕ

variable {n t p : ℕ}

/-- The duration of the flight between two locations; there is none between two hubs. -/
def Network.duration (N : Network n) : Loc n → Loc n → Option ℕ
  | .ci, .city i => some (N.d i)
  | .city i, .ci => some (N.d i)
  | .cg, .city i => some (N.dbar i)
  | .city i, .cg => some (N.dbar i)
  | .city i, .city j => some (N.dc i j)
  | _, _ => none

def Flies (N : Network n) (ℓ : Leg n t) : Prop :=
  ∃ τ, N.duration ℓ.src ℓ.dst = some τ ∧ ℓ.arr = ℓ.dep + τ

/-- Each leg leaves where the previous one arrived (or `x`), no earlier (or `τ`). -/
def IsRoute : Loc n → ℕ → List (Leg n t) → Prop
  | _, _, [] => True
  | x, τ, ℓ :: rest => ℓ.src = x ∧ τ ≤ ℓ.dep ∧ IsRoute ℓ.dst ℓ.arr rest

/-- Where a route starting at `x` ends. -/
def finalLoc : Loc n → List (Leg n t) → Loc n
  | x, [] => x
  | _, ℓ :: rest => finalLoc ℓ.dst rest

/-- When a route starting at time `τ` ends: its last arrival, or `τ`. -/
def endTime : ℕ → List (Leg n t) → ℕ
  | τ, [] => τ
  | _, ℓ :: rest => endTime ℓ.arr rest

@[simp] theorem isRoute_nil (x : Loc n) (τ : ℕ) : IsRoute x τ ([] : List (Leg n t)) := trivial

@[simp] theorem isRoute_cons (x : Loc n) (τ : ℕ) (ℓ : Leg n t) (rest : List (Leg n t)) :
    IsRoute x τ (ℓ :: rest) ↔ ℓ.src = x ∧ τ ≤ ℓ.dep ∧ IsRoute ℓ.dst ℓ.arr rest := Iff.rfl

@[simp] theorem finalLoc_nil (x : Loc n) : finalLoc x ([] : List (Leg n t)) = x := rfl

@[simp] theorem finalLoc_cons (x : Loc n) (ℓ : Leg n t) (rest : List (Leg n t)) :
    finalLoc x (ℓ :: rest) = finalLoc ℓ.dst rest := rfl

@[simp] theorem endTime_nil (τ : ℕ) : endTime τ ([] : List (Leg n t)) = τ := rfl

@[simp] theorem endTime_cons (τ : ℕ) (ℓ : Leg n t) (rest : List (Leg n t)) :
    endTime τ (ℓ :: rest) = endTime ℓ.arr rest := rfl

/-- A plane flies a route of flights from `C_I` at time `0` and ends in `C_G`. -/
structure PlaneFeasible (N : Network n) (legs : List (Leg n t)) : Prop where
  flies : ∀ ℓ ∈ legs, Flies N ℓ
  route : IsRoute .ci 0 legs
  ends : finalLoc .ci legs = .cg

def allLegs (P : Plan n t p) : List (Leg n t) := (List.finRange p).flatMap P

/-- The legs carrying passenger `π`. -/
def paxLegs (P : Plan n t p) (π : Fin t) : List (Leg n t) :=
  (allLegs P).filter fun ℓ => decide (ℓ.pax = some π)

/-- Every plane is feasible, and the legs carrying each passenger, in some order, form a route
from `C_I` at time `0` to `C_G`. -/
structure Feasible (N : Network n) (P : Plan n t p) : Prop where
  planes : ∀ k, PlaneFeasible N (P k)
  pax : ∀ π, ∃ route : List (Leg n t), route.Perm (paxLegs P π) ∧ IsRoute .ci 0 route ∧
    finalLoc .ci route = .cg

/-- The landing cost of a leg: `c i` if it lands in central city `i`, `0` at a hub. -/
def landCost (c : Fin n → ℕ) (ℓ : Leg n t) : ℕ :=
  match ℓ.dst with
  | .city i => c i
  | _ => 0

def planCost (c : Fin n → ℕ) (P : Plan n t p) : ℕ := ∑ k, ((P k).map (landCost c)).sum

/-- The makespan of a plan: the latest time a plane ends its route. -/
def planMakespan (P : Plan n t p) : ℕ := Finset.univ.sup fun k => endTime 0 (P k)

theorem endTime_le_planMakespan (P : Plan n t p) (k : Fin p) :
    endTime 0 (P k) ≤ planMakespan P :=
  Finset.le_sup (f := fun k => endTime 0 (P k)) (Finset.mem_univ k)

end ZenoFront
