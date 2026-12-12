/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Threads.Front
public import ZenoFront.Threads.Shortest
public import ZenoFront.Extensions.Graph

/-!
# Two thread configurations checked by the kernel

A shuttle instance with one route, and an instance with two routes sharing a city and a flight.
-/

@[expose] public section

namespace ZenoFront.ThreadExamples

/-- A function on the flights from the table of its values, route by route. -/
def ofTable {r : ℕ} (T : List (List ℕ)) (f : Fin r × ℕ) : ℕ := (T.getD f.1.val []).getD f.2 0

/-- A function on `Fin n` from the list of its values. -/
def ofList {n : ℕ} (l : List ℕ) (i : Fin n) : ℕ := l.getD i.val 0

/-- (AΔ) from the finitely many triangles of a network. -/
theorem aTri_of_forall_mem {n : ℕ} {N : Network n}
    (h : ∀ a ∈ allLocs n, ∀ x ∈ allLocs n, ∀ b ∈ allLocs n, a ≠ b →
      ∀ u ∈ (N.duration a b).toList, ∀ v ∈ (N.duration a x).toList,
        ∀ w ∈ (N.duration x b).toList, u ≤ v + w) : N.ATri :=
  fun a x b hab τab τax τxb h₁ h₂ h₃ =>
    h a (mem_allLocs a) x (mem_allLocs x) b (mem_allLocs b) hab τab (by simp [h₁]) τax
      (by simp [h₂]) τxb (by simp [h₃])

/-- Positive durations from the finitely many flights of a network. -/
theorem positive_of_forall_mem {n : ℕ} {N : Network n}
    (h : ∀ a ∈ allLocs n, ∀ b ∈ allLocs n, a ≠ b → ∀ u ∈ (N.duration a b).toList, 0 < u) :
    N.Positive :=
  fun a b hab τ hτ => h a (mem_allLocs a) b (mem_allLocs b) hab τ (by simp [hτ])

namespace Shuttle

/-- `d = (1, 3)`, `d̄ = (3, 1)`, central flights of duration `2`. -/
def net : Network 2 := ⟨ofList [1, 3], ofList [3, 1], fun i j => if i = j then 0 else 2⟩

def c : Fin 2 → ℕ := ofList [6, 1]

/-- The route `C_G → 2 → 1 → C_I`, blocks `(e₃, e₁)` and `(e₂)`, a connection through city 2. -/
def config : ThreadConfig 2 2 1 where
  route := fun _ => [1, 0]
  block := ![[(0, 2), (0, 0)], [(0, 1)]]
  via := fun _ _ => 1

def dep : Fin 1 × ℕ → ℕ := ofTable [[6, 3, 1]]

theorem net_aTri : net.ATri := aTri_of_forall_mem (by decide +kernel)

theorem net_positive : net.Positive := positive_of_forall_mem (by decide +kernel)

theorem config_valid : config.Valid := by decide

theorem dep_isTimetable : config.IsTimetable net dep := by decide

theorem arrival_eq : config.arrival net dep = 8 := by decide

theorem cost_eq : config.cost c = 15 := by decide

theorem mem_achievable : (15, 8) ∈ achievable net c (2 + 1) 2 :=
  threadPoints_subset_achievable net c
    ⟨config, config_valid, dep, dep_isTimetable, by rw [cost_eq, arrival_eq]⟩

/-- The front for two planes and three passengers is that of the configurations with one route. -/
theorem minimal_achievable_iff (x : ℕ × ℕ) :
    Minimal (· ∈ achievable net c (2 + 1) 2) x ↔ Minimal (· ∈ threadPoints net c 2 1) x :=
  minimal_achievable_iff_threadPoints net_aTri net_positive c x

end Shuttle

namespace TwoThreads

def net : Network 5 :=
  ⟨ofList [5, 3, 4, 1, 5], ofList [1, 5, 2, 3, 3], fun i j =>
    ([[0, 4, 1, 4, 2], [4, 0, 3, 2, 2], [1, 3, 0, 3, 1], [4, 2, 3, 0, 4],
      [2, 2, 1, 4, 0]].getD i.val []).getD j.val 0⟩

def c : Fin 5 → ℕ := ofList [9, 0, 9, 9, 3]

/-- The routes `C_G → 5 → 2 → C_I` and `C_G → 2 → C_I`, each plane flying flights of both. -/
def config : ThreadConfig 5 2 2 where
  route := ![[4, 1], [1]]
  block := ![[(0, 2), (1, 1), (0, 0)], [(0, 1), (1, 0)]]
  via := fun _ _ => 3

def dep : Fin 2 × ℕ → ℕ := ofTable [[16, 5, 3], [12, 9]]

theorem net_aTri : net.ATri := aTri_of_forall_mem (by decide +kernel)

theorem net_positive : net.Positive := positive_of_forall_mem (by decide +kernel)

theorem config_valid : config.Valid := by decide

theorem dep_isTimetable : config.IsTimetable net dep := by decide

theorem arrival_eq : config.arrival net dep = 22 := by decide

theorem cost_eq : config.cost c = 15 := by decide

theorem mem_achievable : (15, 22) ∈ achievable net c (2 + 2) 2 :=
  threadPoints_subset_achievable net c
    ⟨config, config_valid, dep, dep_isTimetable, by rw [cost_eq, arrival_eq]⟩

/-- The front for two planes and four passengers is that of the configurations with two routes. -/
theorem minimal_achievable_iff (x : ℕ × ℕ) :
    Minimal (· ∈ achievable net c (2 + 2) 2) x ↔ Minimal (· ∈ threadPoints net c 2 2) x :=
  minimal_achievable_iff_threadPoints net_aTri net_positive c x

end TwoThreads

end ZenoFront.ThreadExamples
