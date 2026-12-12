/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Extensions.Graph
public import ZenoFront.Bounds.WorkBound
public import ZenoFront.Bounds.PriceBound
public import ZenoFront.Aligned.AlignedDomination

/-!
# The shuttle construction misses the front

On a two-city instance under (AΔ), the shuttle construction misses the front,
and schedulable domination fails. Every computation is done by `decide +kernel`.
-/

@[expose] public section

namespace ZenoFront

namespace Shuttle

open Finset

/-- A city with a duration and a landing cost per pattern, and whether it is virtual. -/
structure TCity where
  dA : ℕ
  dAb : ℕ
  dB : ℕ
  dBb : ℕ
  cA : ℕ
  cAb : ℕ
  cB : ℕ
  cBb : ℕ
  virtual : Bool
  deriving DecidableEq, Repr

variable {n : ℕ}

/-- A central city `i`: patterns of `d_i + d̄_i`, `d̄_i + d_i`, `2 d_i`, `2 d̄_i`, landing once. -/
def plainCity (d dbar c : Fin n → ℕ) (i : Fin n) : TCity :=
  ⟨d i + dbar i, dbar i + d i, 2 * d i, 2 * dbar i, c i, c i, c i, c i, false⟩

/-- The virtual city for a `B Ā B̄` situation through `i` and `j`, as printed. -/
def shuttleCity (d dbar c : Fin n → ℕ) (dc : Fin n → Fin n → ℕ) (i j : Fin n) : TCity :=
  ⟨min (d i + dbar i) (d j + dbar j), dbar i + dc i j + d j, 2 * d i, 2 * d j, c i + c j,
    c i + c j, c i, c j, true⟩

/-- The central cities, then one virtual city per ordered pair `i ≠ j`. -/
def augment (d dbar c : Fin n → ℕ) (dc : Fin n → Fin n → ℕ) : List TCity :=
  (List.finRange n).map (plainCity d dbar c) ++
    (List.finRange n).flatMap fun i =>
      ((List.finRange n).filter (· ≠ i)).map (shuttleCity d dbar c dc i)

/-- A role configuration by its counts of each pattern per plane and city. -/
structure TConfig (p m : ℕ) where
  a : Fin p → Fin m → ℕ
  ab : Fin p → Fin m → ℕ
  b : Fin p → Fin m → ℕ
  bb : Fin p → Fin m → ℕ

namespace TConfig

variable {p m : ℕ} (C : Fin m → TCity) (cfg : TConfig p m)

/-- The load of plane `k`: the durations of its patterns. -/
def load (k : Fin p) : ℕ :=
  ∑ x, (cfg.a k x * (C x).dA + cfg.ab k x * (C x).dAb + cfg.b k x * (C x).dB +
    cfg.bb k x * (C x).dBb)

/-- The cost: the landings of all patterns. -/
def cost : ℕ :=
  ∑ k, ∑ x, (cfg.a k x * (C x).cA + cfg.ab k x * (C x).cAb + cfg.b k x * (C x).cB +
    cfg.bb k x * (C x).cBb)

/-- The number of landings, one per pattern. -/
def size : ℕ := ∑ k, ∑ x, (cfg.a k x + cfg.ab k x + cfg.b k x + cfg.bb k x)

/-- A valid configuration for `t` passengers; with `shuttle`, each virtual pair needs an `Ā`. -/
structure Valid (shuttle : Bool) (t : ℕ) : Prop where
  alt : ∀ k, ∑ x, cfg.a k x = ∑ x, cfg.ab k x + 1
  bal : ∀ x, ∑ k, cfg.b k x = ∑ k, cfg.bb k x
  pax : ∑ k, ∑ x, (cfg.a k x + cfg.b k x) = t
  shut : shuttle = true → ∀ x, (C x).virtual = true → ∑ k, cfg.b k x ≤ ∑ k, cfg.ab k x

end TConfig

/-- An over-approximation of the points of the construction. -/
def points {m : ℕ} (C : Fin m → TCity) (shuttle : Bool) (t p : ℕ) : Set (ℕ × ℕ) :=
  {x | ∃ cfg : TConfig p m, cfg.Valid C shuttle t ∧ cfg.size = 2 * t - p ∧
    cfg.cost C = x.1 ∧ ∀ k, cfg.load C k ≤ x.2}

/-! #### The instance -/

/-- The durations to `C_I`, `d = (1, 3)`. -/
def d : Fin 2 → ℕ := ![1, 3]

/-- The durations to `C_G`, `d̄ = (3, 1)`. -/
def db : Fin 2 → ℕ := ![3, 1]

/-- The landing costs, `c = (6, 1)`. -/
def c : Fin 2 → ℕ := ![6, 1]

/-- The central flight between cities 1 and 2 lasts 2 (the diagonal is never flown). -/
def dc : Fin 2 → Fin 2 → ℕ := ![![0, 2], ![2, 0]]

/-- The instance, with its central flight. -/
def net : Network 2 := ⟨d, db, dc⟩

theorem net_ATri : net.ATri := by
  intro a x b hab τab τax τxb h₁ h₂ h₃
  have key : ∀ a ∈ allLocs 2, ∀ x ∈ allLocs 2, ∀ b ∈ allLocs 2, a ≠ b →
      ∀ u ∈ (net.duration a b).toList, ∀ v ∈ (net.duration a x).toList,
        ∀ w ∈ (net.duration x b).toList, u ≤ v + w := by
    decide +kernel
  exact key a (mem_allLocs a) x (mem_allLocs x) b (mem_allLocs b) hab τab (by simp [h₁]) τax
    (by simp [h₂]) τxb (by simp [h₃])

/-- (A1-NS) fails: `d_12 = 2 < 4 = min(d_1 + d_2, d̄_1 + d̄_2)`. -/
theorem not_net_A1NS : ¬ net.A1NS := fun h => absurd (h 0 1) (by decide)

/-- A plan of cost 15 and makespan 8 that flies the central flight from city 2 to city 1. -/
def plan : Plan 2 3 2 :=
  ![[⟨.ci, .city 0, 0, 1, some 0⟩, ⟨.city 0, .ci, 1, 2, none⟩, ⟨.ci, .city 1, 2, 5, some 1⟩,
      ⟨.city 1, .cg, 5, 6, some 1⟩, ⟨.cg, .city 1, 6, 7, none⟩, ⟨.city 1, .cg, 7, 8, some 2⟩],
    [⟨.ci, .city 1, 0, 3, some 2⟩, ⟨.city 1, .city 0, 3, 5, none⟩, ⟨.city 0, .cg, 5, 8, some 0⟩]]

/-- The flights the plan uses: the hub flights and the central flight from city 2 to city 1. -/
def usedGraph : FlightGraph 2 :=
  ⟨fun a b => match a, b with
    | .city i, .city j => if i = 1 ∧ j = 0 then some 2 else none
    | a, b => Network.duration ⟨d, db, fun _ _ => 0⟩ a b⟩

/-- The plan is feasible whenever the flight from city 2 to city 1 lasts 2. -/
theorem plan_feasible (dc' : Fin 2 → Fin 2 → ℕ) (h : dc' 1 0 = 2) : Feasible ⟨d, db, dc'⟩ plan := by
  refine (feasible_iff_gFeasible _ _).mpr
    ((gFeasible_of_planOKDur (U := usedGraph) (by decide +kernel)).mono fun a b τ hab => ?_)
  cases a <;> cases b <;> simp only [usedGraph, Network.toGraph, Network.duration] at hab ⊢ <;>
    try exact hab
  rename_i i j
  split_ifs at hab with hij
  · obtain ⟨rfl, rfl⟩ := hij
    rw [h]
    exact hab

/-- It costs 15. -/
theorem plan_cost : planCost c plan = 15 := by decide +kernel

/-- Its makespan is 8. -/
theorem plan_makespan : planMakespan plan = 8 := by decide +kernel

/-- The front has a point weakly dominating `(15, 8)`. -/
theorem front_le (dc' : Fin 2 → Fin 2 → ℕ) (h : dc' 1 0 = 2) :
    ∃ y ≤ ((15, 8) : ℕ × ℕ), Minimal (· ∈ achievable ⟨d, db, dc'⟩ c 3 2) y :=
  (Set.isPWO_of_wellQuasiOrderedLE _).exists_le_minimal
    ⟨plan, plan_feasible dc' h, by rw [plan_cost, plan_makespan]⟩

/-! #### The augmented instance -/

/-- Cities 1 and 2, then the virtual cities through `(1, 2)` and `(2, 1)`. -/
def cities : Fin 4 → TCity := fun x =>
  (augment d db c dc).getD x ⟨0, 0, 0, 0, 0, 0, 0, 0, false⟩

theorem cities_0 : cities 0 = ⟨4, 4, 2, 6, 6, 6, 6, 6, false⟩ := by decide +kernel

theorem cities_1 : cities 1 = ⟨4, 4, 6, 2, 1, 1, 1, 1, false⟩ := by decide +kernel

theorem cities_2 : cities 2 = ⟨4, 8, 2, 6, 7, 7, 6, 1, true⟩ := by decide +kernel

theorem cities_3 : cities 3 = ⟨4, 4, 6, 2, 7, 7, 1, 6, true⟩ := by decide +kernel

/-- Every configuration of the augmented instance has a plane that flies at least 10. -/
theorem load_ge (shuttle : Bool) (cfg : TConfig 2 4) (h : cfg.Valid cities shuttle 3) :
    10 ≤ cfg.load cities 0 ∨ 10 ≤ cfg.load cities 1 := by
  obtain ⟨halt, hbal, hpax, -⟩ := h
  have h₀ := halt 0
  have h₁ := halt 1
  have hb₀ := hbal 0
  have hb₁ := hbal 1
  have hb₂ := hbal 2
  have hb₃ := hbal 3
  simp only [TConfig.load, Fin.sum_univ_two, Fin.sum_univ_four, cities_0, cities_1, cities_2,
    cities_3] at *
  omega

/-- Every point of the construction has makespan at least 10. -/
theorem points_ge (shuttle : Bool) : ∀ x ∈ points cities shuttle 3 2, 10 ≤ x.2 := by
  rintro x ⟨cfg, hv, -, -, hload⟩
  rcases load_ge shuttle cfg hv with h | h
  · exact h.trans (hload 0)
  · exact h.trans (hload 1)

/-- A valid configuration of cost 4 with loads 10 and 6. -/
def cfg4 : TConfig 2 4 where
  a := fun _ x => if x = 1 then 1 else 0
  ab := fun _ _ => 0
  b := fun k x => if k = 0 ∧ x = 1 then 1 else 0
  bb := fun k x => if k = 1 ∧ x = 1 then 1 else 0

/-- `(4, 10)` is a point of the construction, in both readings. -/
theorem mem_points (shuttle : Bool) : ((4, 10) : ℕ × ℕ) ∈ points cities shuttle 3 2 :=
  ⟨cfg4, ⟨by decide +kernel, by decide +kernel, by decide +kernel, fun _ => by decide +kernel⟩,
    by decide +kernel, by decide +kernel, by decide +kernel⟩

/-- The construction's front is not the instance's front, with or without the shuttle. -/
theorem shuttle_misses (shuttle : Bool) :
    net.ATri ∧ (∃ y ≤ ((15, 8) : ℕ × ℕ), Minimal (· ∈ achievable net c 3 2) y) ∧
      (∀ x ∈ points cities shuttle 3 2, 10 ≤ x.2) ∧
      ¬ ∀ x, Minimal (· ∈ achievable net c 3 2) x ↔ Minimal (· ∈ points cities shuttle 3 2) x := by
  obtain ⟨y, hy, hmin⟩ := front_le dc rfl
  refine ⟨net_ATri, ⟨y, hy, hmin⟩, points_ge shuttle, fun h => ?_⟩
  have h₁ := points_ge shuttle y ((h y).mp hmin).prop
  have h₂ := (Prod.le_def.mp hy).2
  omega

/-! #### The work bound on the instance -/

/-- Under the hub triangles through `C_I` or `C_G`, every plan has makespan at least 8. -/
theorem makespan_ge {dc' : Fin 2 → Fin 2 → ℕ}
    (h : (⟨d, db, dc'⟩ : Network 2).ATriHub ∨ (⟨d, db, dc'⟩ : Network 2).ATriHubGoal)
    {P : Plan 2 3 2} (hP : Feasible ⟨d, db, dc'⟩ P) : 8 ≤ planMakespan P := by
  have h₁ := hP.workBound_le_makespan h
  have e : workBound d db 3 2 = 8 := by decide +kernel
  rwa [e] at h₁

theorem fastest_makespan : (∃ P : Plan 2 3 2, Feasible net P ∧ planMakespan P = 8) ∧
    ∀ P : Plan 2 3 2, Feasible net P → 8 ≤ planMakespan P :=
  ⟨⟨plan, plan_feasible dc rfl, plan_makespan⟩, fun _ hP => makespan_ge (.inl net_ATri.hub) hP⟩

/-! #### The price bound on the instance

The prices are the LP duals at level 9; the kernel checks every inequality. -/

/-- The index of a location of the instance: `C_I`, city 1, city 2, `C_G`. -/
def locIx : Loc 2 → Fin 4
  | .ci => 0
  | .city i => ⟨i.val + 1, by omega⟩
  | .cg => 3

/-- Prices on the flights: `C_I → 1` 6, `C_I → 2` 12, `1 → 2` 7, `1 → C_G` 7, `2 → C_G` 1. -/
def prices9 : Loc 2 → Loc 2 → ℕ := fun a b =>
  (![![0, 6, 12, 0], ![0, 0, 7, 7], ![0, 0, 0, 1], ![0, 0, 0, 0]] : Fin 4 → Fin 4 → ℕ)
    (locIx a) (locIx b)

/-- A walk bound up to `9` for the weights `c(b) − μ a b`, one row per time (`⊤`: not reached). -/
def walkBound9 : ℕ → Loc 2 → WithTop ℤ := fun τ x =>
  (![![0, ⊤, ⊤, ⊤], ![0, 0, ⊤, ⊤], ![0, 0, ⊤, ⊤], ![0, 0, -11, ⊤], ![0, 0, -11, -12],
      ![0, -5, -11, -12], ![-11, -5, -11, -12], ![-11, -11, -11, -12], ![-11, -11, -11, -12],
      ![-11, -11, -22, -12]] : Fin 10 → Fin 4 → WithTop ℤ) ⟨min τ 9, by omega⟩ (locIx x)

/-- A route bound for the prices: `0`, `6`, `12`, `13`. -/
def routeBound9 : Loc 2 → ℤ := fun x => (![0, 6, 12, 13] : Fin 4 → ℤ) (locIx x)

/-- `walkBound9` is a walk bound up to `9` on `Network.triLower`, whatever the central table. -/
theorem walkBound9_isWalkBound (dc' : Fin 2 → Fin 2 → ℕ) :
    (⟨d, db, dc'⟩ : Network 2).triLower.IsWalkBound 9 (priceWeight c 1 prices9) walkBound9 where
  start := by decide +kernel
  wait := by
    have key : ∀ τ ∈ List.range 9, ∀ x ∈ allLocs 2, walkBound9 (τ + 1) x ≤ walkBound9 τ x := by
      decide +kernel
    intro τ x hτ
    exact key τ (List.mem_range.mpr hτ) x (mem_allLocs x)
  fly := by
    have key : ∀ a ∈ allLocs 2, ∀ b ∈ allLocs 2,
        ∀ δ ∈ ((⟨d, db, dc⟩ : Network 2).triLower.duration a b).toList, ∀ τ ∈ List.range 10,
          τ + δ ≤ 9 →
            walkBound9 (τ + δ) b ≤ walkBound9 τ a + (priceWeight c 1 prices9 a b : WithTop ℤ) := by
      decide +kernel
    intro a b δ τ hd hτ
    have hd' : (⟨d, db, dc⟩ : Network 2).triLower.duration a b = some δ := hd
    exact key a (mem_allLocs a) b (mem_allLocs b) δ (by simp [hd']) τ
      (List.mem_range.mpr (by omega)) hτ

/-- `routeBound9` is a route bound for the prices, in every network on two cities. -/
theorem routeBound9_isRouteBound (N : Network 2) : N.IsRouteBound prices9 routeBound9 where
  start := by decide +kernel
  fly := by
    have key : ∀ a ∈ allLocs 2, ∀ b ∈ allLocs 2, (Network.duration ⟨d, db, dc⟩ a b).isSome →
        routeBound9 b ≤ routeBound9 a + prices9 a b := by
      decide +kernel
    intro a b δ hd
    refine key a (mem_allLocs a) b (mem_allLocs b) ?_
    rw [Network.duration_isSome _ N, hd]
    rfl

/-- Under (T), every plan of makespan at most 9 costs at least `15 = 2 · (−12) + 3 · 13`. -/
theorem cost_ge_of_makespan_le {dc' : Fin 2 → Fin 2 → ℕ}
    (hT : (⟨d, db, dc'⟩ : Network 2).ATriHub2) {P : Plan 2 3 2} (hP : Feasible ⟨d, db, dc'⟩ P)
    (hM : planMakespan P ≤ 9) :
    15 ≤ planCost c P := by
  have h := hP.price_bound_hub2 hT (walkBound9_isWalkBound dc') (routeBound9_isRouteBound _)
    (v := -12) (by decide +kernel) hM
  have e : routeBound9 .cg = 13 := by decide +kernel
  rw [e] at h
  push_cast at h
  omega

/-- Under (T), with the flight from city 2 to city 1 lasting 2, `(15, 8)` is on the front. -/
theorem front_point {dc' : Fin 2 → Fin 2 → ℕ} (hT : (⟨d, db, dc'⟩ : Network 2).ATriHub2)
    (h : dc' 1 0 = 2) : Minimal (· ∈ achievable ⟨d, db, dc'⟩ c 3 2) ((15, 8) : ℕ × ℕ) := by
  refine ⟨⟨plan, plan_feasible dc' h, by rw [plan_cost, plan_makespan]⟩, ?_⟩
  rintro ⟨C, M'⟩ ⟨P, hP, hPx⟩ hle
  simp only [Prod.mk.injEq] at hPx
  obtain ⟨rfl, rfl⟩ := hPx
  have h₁ := makespan_ge (.inl hT.hub) hP
  have h₂ := cost_ge_of_makespan_le hT hP (by simp only [Prod.mk_le_mk] at hle; omega)
  simp only [Prod.mk_le_mk] at hle ⊢
  omega

end Shuttle

/-! ### A control: the instance is not aligned -/

theorem Shuttle.net_not_aligned : ¬ Shuttle.net.Aligned := by
  intro h
  have := h 0 1
  simp [Shuttle.net, Shuttle.d, Shuttle.db] at this

/-- With 2 planes and 4 landings, every valid scheduled configuration has closed form above 8. -/
theorem Shuttle.lt_tmpl (S : Sched 2 2) (hv : S.Valid) (hsize : S.size = 4) :
    8 < S.tmpl Shuttle.d Shuttle.db := by
  by_contra hle
  have htmpl : S.tmpl Shuttle.d Shuttle.db ≤ 8 := not_lt.mp hle
  have hload : ∀ k, S.load Shuttle.d Shuttle.db k ≤ 8 :=
    fun k => (S.load_le_tmpl _ _ k).trans htmpl
  have hd : ∀ i : Fin 2, 1 ≤ Shuttle.d i ∧ 1 ≤ Shuttle.db i ∧
      Shuttle.d i + Shuttle.db i = 4 := by decide
  have hlen : ∀ f : Fin 2 → ℕ, (∀ i, 1 ≤ f i) → ∀ l : List (Fin 2),
      l.length ≤ (l.map f).sum := by
    intro f hf l
    induction l with
    | nil => simp
    | cons a l ih =>
      simp only [List.length_cons, List.map_cons, List.sum_cons]
      have := hf a
      omega
  have hmem : ∀ (f : Fin 2 → ℕ) (l : List (Fin 2)) (a : Fin 2), a ∈ l → f a ≤ (l.map f).sum :=
    fun f l a ha => List.single_le_sum (fun _ _ => Nat.zero_le _) _ (List.mem_map_of_mem ha)
  have hcross : ∀ k, load Shuttle.d (S.cross k) + load Shuttle.db (S.cross k) =
      4 * (S.cross k).card := fun k => by
    rw [← load_add_fun]
    have : (fun i => Shuttle.d i + Shuttle.db i) = fun _ => 4 := funext fun i => (hd i).2.2
    rw [this]
    simp [load, Multiset.map_const', Multiset.sum_replicate, mul_comm]
  -- Every plane has exactly one crossing.
  have hC : ∀ k, (S.cross k).card = 1 := fun k => by
    have h₁ := hlen Shuttle.d (fun i => (hd i).1) (S.drops k)
    have h₂ := hlen Shuttle.db (fun i => (hd i).2.1) (S.picks k)
    have h₃ := hload k
    have h₄ := hcross k
    obtain ⟨m, hm⟩ := hv.odd k
    unfold Sched.load at h₃
    omega
  -- So there is one drop-off and one pick-up.
  have hcnt : (S.drops 0).length + (S.drops 1).length =
      (S.picks 0).length + (S.picks 1).length := by
    simpa [Fin.sum_univ_two] using hv.count
  have hsz : (S.drops 0).length + (S.picks 0).length + (S.drops 1).length +
      (S.picks 1).length = 2 := by
    have := hsize
    simp only [Sched.size, Fin.sum_univ_two, hC] at this
    omega
  obtain ⟨v, hv1⟩ : ∃ v, 0 < (S.picks v).length := by
    by_contra hne
    push Not at hne
    have h0 := hne 0
    have h1 := hne 1
    omega
  have hcity := hv.city v 0 hv1
  rw [List.getElem?_eq_getElem hv1] at hcity
  obtain ⟨y, hy⟩ : ∃ y, (S.picks v)[0] = y := ⟨_, rfl⟩
  rw [hy] at hcity
  have hymem : y ∈ S.picks v := hy ▸ List.getElem_mem hv1
  have hdmem : y ∈ S.drops (S.mate v 0).1 := List.mem_of_getElem? hcity
  rcases (by omega : y.val = 0 ∨ y.val = 1) with h0 | h1
  · -- At city 1 the pick-up weighs 6.
    obtain rfl : y = 0 := Fin.ext h0
    have h₁ := hmem Shuttle.db _ _ hymem
    have h₃ := hload v
    have h₄ := hcross v
    have h₅ := hC v
    have e : Shuttle.db 0 = 3 := rfl
    unfold Sched.load at h₃
    omega
  · -- At city 2 the drop-off weighs 6.
    obtain rfl : y = 1 := Fin.ext h1
    have h₁ := hmem Shuttle.d _ _ hdmem
    have h₃ := hload (S.mate v 0).1
    have h₄ := hcross (S.mate v 0).1
    have h₅ := hC (S.mate v 0).1
    have e : Shuttle.d 1 = 3 := rfl
    unfold Sched.load at h₃
    omega

/-- Schedulable domination fails on this crossed instance under (AΔ). -/
theorem Shuttle.not_schedDominated : ¬ SchedDominated Shuttle.net 3 2 := by
  intro h
  obtain ⟨S, hv, hsize, -, -, htmpl⟩ := h (Shuttle.plan_feasible Shuttle.dc rfl)
  rw [Shuttle.plan_makespan] at htmpl
  exact absurd htmpl (not_le.mpr (Shuttle.lt_tmpl S hv hsize))

end ZenoFront
