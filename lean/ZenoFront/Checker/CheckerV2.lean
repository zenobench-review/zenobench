/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Checker.Checker
public import ZenoFront.Bounds.BalancedBound
public import ZenoFront.Scheduled.SearchGap
public import ZenoFront.Scheduled.SchedMap
public import ZenoFront.Scheduled.DominationAll
public import ZenoFront.Scheduled.NSFront
public import ZenoFront.Aligned.Aligned
public import ZenoFront.Bounds.WorkBound
public import ZenoFront.Checker.PriceCheck

/-!
# The checker for certificate format v2 (non-symmetric instances)

`Cert2.check` verifies the bound kinds of format v2; `Cert2.check_sound_of_schedDominated` proves
it sound for every central table satisfying the assumptions the certificate lists.
-/

@[expose] public section

namespace ZenoFront

open Finset

/-- A tree of case splits on the numbers of landings in the cities; leaves hold charged prices. -/
inductive SplitTree where
  | leaf (q : ℕ) (charges : List (ℕ × ℤ)) (prices : List (ℕ × ℕ × ℕ))
  | branch (city k : ℕ) (low high : SplitTree)
  deriving DecidableEq, Repr

/-- The bound kinds of format v2, for the fastest point and for the gaps. -/
inductive Kind2 where
  | closed
  | relaxed
  | forest
  | roles
  | lagrangian (mu : List ℤ)
  | balanced
  | search
  | work
  | price (level q : ℕ) (prices : List (ℕ × ℕ × ℕ))
  | odd
  | priceCentral (level q : ℕ) (prices : List (ℕ × ℕ × ℕ))
  | split (level : ℕ) (tree : SplitTree)
  deriving DecidableEq, Repr

/-- The name of a kind, as in the file. -/
def Kind2.name : Kind2 → String
  | .closed => "closed"
  | .relaxed => "relaxed"
  | .forest => "forest"
  | .roles => "roles"
  | .lagrangian _ => "lagrangian"
  | .balanced => "balanced"
  | .search => "search"
  | .work => "work"
  | .price .. => "price"
  | .odd => "odd"
  | .priceCentral .. => "price-central"
  | .split .. => "split"

/-- Whether a kind is `price`. -/
def Kind2.isPrice : Kind2 → Bool
  | .price .. => true
  | _ => false

/-- A parsed certificate of format v2. -/
structure Cert2 where
  n : ℕ
  t : ℕ
  p : ℕ
  d : Fin n → ℕ
  dbar : Fin n → ℕ
  c : Fin n → ℕ
  assumptions : List String
  front : List (ℕ × ℕ)
  fastest : Kind2
  plans : List (Plan n t p)
  gaps : List Kind2

namespace Cert2

variable (C : Cert2)

/-- The number of landings of a front plan, `s = 2t − p`. -/
def s : ℕ := 2 * C.t - C.p

/-- The instance's flight network, with central flight durations `dc`. -/
def network (dc : Fin C.n → Fin C.n → ℕ) : Network C.n := ⟨C.d, C.dbar, dc⟩

/-- The weight of a landing in the relaxation: `2 min(d_i, d̄_i)`. -/
def weight (i : Fin C.n) : ℕ := 2 * min (C.d i) (C.dbar i)

/-- Whether the durations are symmetric. -/
def symmetric : Bool := decide (∀ i, C.d i = C.dbar i)

/-- No pair of cities is crossed: `d̄ x ≤ d̄ y` or `d y ≤ d x` for all `x`, `y`. -/
def aligned : Bool := decide (∀ x y, C.dbar x ≤ C.dbar y ∨ C.d y ≤ C.d x)

/-- `aligned` decides `Network.Aligned`, which does not read the central table. -/
theorem aligned_iff (dc : Fin C.n → Fin C.n → ℕ) :
    C.aligned = true ↔ (C.network dc).Aligned := by
  simp only [aligned, decide_eq_true_eq]
  rfl

/-- Whether `A1-NS` or `T+AL` is listed, giving schedulable domination. -/
def schedAssumed : Bool := C.assumptions.contains "A1-NS" || C.assumptions.contains "T+AL"

/-- Whether `T` or `T+AL` is listed, stating the hub triangles (T). -/
def triAssumed : Bool := C.assumptions.contains "T" || C.assumptions.contains "T+AL"

/-- The header: `1 ≤ n`, `1 ≤ p ≤ t`, `S` only if symmetric, `T+AL` only if aligned. -/
def headerOK : Bool :=
  decide (1 ≤ C.n) && decide (1 ≤ C.p) && decide (C.p ≤ C.t) &&
    (!C.assumptions.contains "S" || C.symmetric) &&
    (!C.assumptions.contains "T+AL" || C.aligned)

/-- One plan per point, each feasible with the point's cost and makespan. -/
def plansOK : Bool :=
  decide (C.plans.length = C.front.length) &&
    (C.plans.zip C.front).all fun x => planOK C.d C.dbar x.1 &&
      decide (planCost C.c x.1 = x.2.1) && decide (planMakespan x.1 = x.2.2)

/-- The last cost is `s · c_min`. -/
def lastOK : Bool :=
  match C.front.getLast? with
  | some x => decide (x.1 = C.s * minOf C.c)
  | none => false

/-- The relaxed bound below a point of makespan `M`: level `⌊(M − 1)/g⌋`, read from `table`. -/
def relaxedWith (scale Tmax : ℕ) (table : Array (Array (WithTop ℕ))) (M : ℕ) : WithTop ℕ :=
  relaxedBoundAt C.p C.s Tmax table ((M - 1) / scale)

/-- The highest level of the certificate, for the scale `g`. -/
def maxLevel (scale : ℕ) : ℕ := (C.front.map fun x => (x.2 - 1) / scale).foldr max 0

/-- The representatives of the cities (`domRep3`). -/
def reps3 : List (Fin C.n) := repList3 C.d C.dbar C.c

/-- The gcd of the durations `d` and `d̄` of the representatives. -/
def rolesScale : ℕ :=
  durationScale fun i => if i ∈ C.reps3 then Nat.gcd (C.d i) (C.dbar i) else 0

/-- A weight above every budget of the role tables, for the non-representatives. -/
def bigW : ℕ := C.p * C.maxLevel C.rolesScale + 1

/-- The scaled `d` of a representative, `bigW` for the other cities. -/
def dR (i : Fin C.n) : ℕ := if i ∈ C.reps3 then C.d i / C.rolesScale else C.bigW

/-- The scaled `d̄` of a representative, `bigW` for the other cities. -/
def dbR (i : Fin C.n) : ℕ := if i ∈ C.reps3 then C.dbar i / C.rolesScale else C.bigW

/-- The `roles` bound below makespan `M`; `0` unless `A1-NS` or `T+AL` is listed. -/
def rolesWith (dR dbR : Fin C.n → ℕ) : ℕ → WithTop ℕ :=
  if C.schedAssumed then
    let TmaxR := C.maxLevel C.rolesScale
    let L := roleLayers dR dbR C.c TmaxR C.s
    let F := oneplaneTable (fillW dR dbR) C.c (C.p * TmaxR) C.s
    fun M => rolesBoundAt C.p C.s TmaxR L F ((M - 1) / C.rolesScale)
  else fun _ => 0

/-- The Lagrangian data at the level of `M`, for multipliers `mu` (one per city). -/
def lagData (dR dbR : Fin C.n → ℕ) (mu : List ℤ) (M : ℕ) : LagData C.n :=
  ⟨fillW dR dbR, fun i => 2 * dR i, fun i => 2 * dbR i, C.c, fun i => mu.getD i 0,
    repList3 C.d C.dbar C.c, (M - 1) / C.rolesScale⟩

/-- The `lagrangian` bound below makespan `M`; `0` unless `A1-NS` or `T+AL` is listed. -/
def lagWith (dR dbR : Fin C.n → ℕ) (mu : List ℤ) (M : ℕ) : WithTop ℕ :=
  if C.schedAssumed then toNatTop ((C.lagData dR dbR mu M).value C.p C.s)
  else 0

/-- The cost of the last point faster than `M` (`⊤` if there is none). -/
def prevCost (M : ℕ) : WithTop ℕ :=
  ((C.front.filter fun x => x.2 < M).getLast?.map fun x => (x.1 : WithTop ℕ)).getD ⊤

/-- The `balanced` program at the level of `M`, with the crossing table `F`. -/
def balData (dR dbR : Fin C.n → ℕ) (F : Array (Array (WithTop ℕ))) (M : ℕ) : BalData C.n :=
  ⟨fun i => 2 * dR i, fun i => 2 * dbR i, C.c, fun r τ => (F.getD r #[]).getD τ ⊤,
    (M - 1) / C.rolesScale, C.t - C.p, C.s⟩

/-- The `balanced` bound below makespan `M`, pruned and capped at `prevCost M`. -/
def balWith (dR dbR : Fin C.n → ℕ) : ℕ → WithTop ℕ :=
  if C.schedAssumed then
    let TmaxR := C.maxLevel C.rolesScale
    let F := oneplaneTable (fillW dR dbR) C.c (C.p * TmaxR) C.s
    fun M => if (M - 1) / C.rolesScale ≤ TmaxR then
      min ((C.balData dR dbR F M).valueBelow (C.prevCost M) C.p) (C.prevCost M) else 0
  else fun _ => 0

/-- The exhaustive search below makespan `M` for plans of cost below `cost`. -/
def searchDataWith (dR dbR : Fin C.n → ℕ) (cost : WithTop ℕ) (M : ℕ) : SearchData C.n :=
  ⟨dR, dbR, C.c, C.p, C.s, (M - 1) / C.rolesScale, cost⟩

/-- `prevCost M` if the search finds nothing cheaper faster than `M`; `0` unless `schedAssumed`. -/
def searchWith (dR dbR : Fin C.n → ℕ) (M : ℕ) : WithTop ℕ :=
  if C.schedAssumed then
    if (C.searchDataWith dR dbR (C.prevCost M) M).closed then C.prevCost M else 0
  else 0

/-- The hub durations with the least central table that (T) allows. -/
def priceNet : Network C.n := (C.network fun _ _ => 0).triLower

theorem priceNet_eq (dc : Fin C.n → Fin C.n → ℕ) : C.priceNet = (C.network dc).triLower := rfl

/-- The prices of a `price` kind, as a function of the flights. -/
def priceMu (prices : List (ℕ × ℕ × ℕ)) : Loc C.n → Loc C.n → ℕ :=
  priceOf (priceArray C.n prices)

/-- The `price` bound below makespan `M`; `0` unless `T` or `T+AL` is listed. -/
def priceWith (level q : ℕ) (prices : List (ℕ × ℕ × ℕ)) (M : ℕ) : WithTop ℕ :=
  if C.triAssumed && level + 1 == M then
    priceCostBound C.priceNet C.c C.t C.p q level (C.priceMu prices)
  else 0

/-- Whether the certificate uses the kind `price`, for its fastest point or for a gap. -/
def usesPrice : Bool := C.fastest.isPrice || C.gaps.any Kind2.isPrice

/-- The bound named by a kind; `0` for the kinds this checker does not verify. -/
def boundWith (scale Tmax : ℕ) (table : Array (Array (WithTop ℕ))) (rolesB : ℕ → WithTop ℕ)
    (lagB : List ℤ → ℕ → WithTop ℕ) (balB : ℕ → WithTop ℕ) (searchB : ℕ → WithTop ℕ) :
    Kind2 → ℕ → WithTop ℕ
  | .relaxed => C.relaxedWith scale Tmax table
  | .roles => rolesB
  | .lagrangian mu => lagB mu
  | .balanced => balB
  | .search => searchB
  | .price level q prices => C.priceWith level q prices
  | _ => fun _ => 0

/-- Nothing is faster than the first point, by the bound its `fastest` kind names. -/
def fastestOK (bound : Kind2 → ℕ → WithTop ℕ) : Bool :=
  match C.front.head? with
  | none => false
  | some x =>
    -- No plan is faster than makespan `0`.
    decide (x.2 = 0) || match C.fastest with
    | .closed => C.symmetric && decide (x.2 = 2 * minOf C.d * ((C.s + C.p - 1) / C.p))
    | .relaxed => decide (bound .relaxed x.2 = ⊤)
    | .roles => decide (bound .roles x.2 = ⊤)
    | .balanced => decide (bound .balanced x.2 = ⊤)
    | .search => decide (bound .search x.2 = ⊤)
    | .work => C.triAssumed && decide (x.2 = workBound C.d C.dbar C.t C.p)
    | .price level q prices => C.triAssumed && decide (level + 1 = x.2) &&
        priceFastOK C.priceNet C.t C.p q level (C.priceMu prices)
    | _ => false

/-- The bound obligations, with the scale, top level and one-plane table computed once. -/
def boundsCheck : Bool :=
  let scale := durationScale C.weight
  let Tmax := C.maxLevel scale
  let wArr := Array.ofFn (n := C.n) fun i => C.weight i / scale
  let wS : Fin C.n → ℕ := fun i => wArr.getD i 0
  let dArr := Array.ofFn (n := C.n) C.dR
  let dbArr := Array.ofFn (n := C.n) C.dbR
  let bound := C.boundWith scale Tmax (oneplaneTable wS C.c Tmax C.s)
    (C.rolesWith (fun i => dArr.getD i 0) (fun i => dbArr.getD i 0))
    (C.lagWith (fun i => dArr.getD i 0) (fun i => dbArr.getD i 0))
    (C.balWith (fun i => dArr.getD i 0) (fun i => dbArr.getD i 0))
    (C.searchWith (fun i => dArr.getD i 0) (fun i => dbArr.getD i 0))
  C.fastestOK bound && gapsOK bound C.front C.gaps

/-- The bounds of the checker, as specified. -/
def bound : Kind2 → ℕ → WithTop ℕ :=
  C.boundWith (durationScale C.weight) (C.maxLevel (durationScale C.weight))
    (oneplaneTable (scaledDurations C.weight) C.c (C.maxLevel (durationScale C.weight)) C.s)
    (C.rolesWith C.dR C.dbR) (C.lagWith C.dR C.dbR) (C.balWith C.dR C.dbR)
    (C.searchWith C.dR C.dbR)

theorem boundsCheck_eq : C.boundsCheck = (C.fastestOK C.bound && gapsOK C.bound C.front C.gaps) := by
  have hwS : (fun i : Fin C.n => (Array.ofFn (n := C.n) fun i =>
      C.weight i / durationScale C.weight).getD i 0) = scaledDurations C.weight := by
    funext i
    simp [Array.getD_eq_getD_getElem?, scaledDurations]
  have hd : (fun i : Fin C.n => (Array.ofFn (n := C.n) C.dR).getD i 0) = C.dR := by
    funext i
    simp [Array.getD_eq_getD_getElem?]
  have hdb : (fun i : Fin C.n => (Array.ofFn (n := C.n) C.dbR).getD i 0) = C.dbR := by
    funext i
    simp [Array.getD_eq_getD_getElem?]
  simp only [boundsCheck]
  rw [hwS, hd, hdb]
  rfl

def check : Bool :=
  C.headerOK && strictlyMonotone C.front && C.plansOK && C.lastOK && C.boundsCheck

theorem load_weight (dc : Fin C.n → Fin C.n → ℕ) (Y : Multiset (Fin C.n)) :
    load C.weight Y = 2 * load (C.network dc).emin Y := by
  simp only [load]
  rw [← Multiset.sum_map_mul_left]
  rfl

/-- A feasible plan with makespan below `M` costs at least the relaxed bound. -/
theorem relaxedWith_le {dc : Fin C.n → Fin C.n → ℕ} (hpt : C.p ≤ C.t) (Tmax : ℕ)
    {P : Plan C.n C.t C.p} (hP : Feasible (C.network dc) P) {M : ℕ} (hM : planMakespan P < M) :
    C.relaxedWith (durationScale C.weight) Tmax
      (oneplaneTable (scaledDurations C.weight) C.c Tmax C.s) M ≤ (planCost C.c P : WithTop ℕ) := by
  obtain ⟨Y, hpos, hsize, hload, hcost⟩ := hP.exists_relaxation_emin C.c hpt
  refine (relaxedBoundAt_le_totalCost (scaledDurations C.weight) C.c Y hpos hsize
    fun k => ?_).trans (WithTop.coe_le_coe.mpr hcost)
  apply load_scaled_le_of_load_le
  rw [C.load_weight dc]
  have := hload k
  omega

theorem load_eq_mul_of_mem {f f' : Fin C.n → ℕ} {g : ℕ} {Y : Multiset (Fin C.n)}
    (h : ∀ i ∈ Y, f i = g * f' i) : load f Y = g * load f' Y := by
  simp only [load]
  rw [← Multiset.sum_map_mul_left]
  congr 1
  exact Multiset.map_congr rfl h

theorem rolesScale_pos : 0 < C.rolesScale := durationScale_pos _

theorem rolesScale_dvd_gcd {i : Fin C.n} (hi : i ∈ C.reps3) :
    C.rolesScale ∣ Nat.gcd (C.d i) (C.dbar i) := by
  have := durationScale_dvd (fun i => if i ∈ C.reps3 then Nat.gcd (C.d i) (C.dbar i) else 0) i
  simp only [hi, ite_true] at this
  exact this

theorem d_eq_mul {i : Fin C.n} (hi : i ∈ C.reps3) : C.d i = C.rolesScale * C.dR i := by
  rw [dR, ite_eq_left hi, Nat.mul_div_cancel' ((C.rolesScale_dvd_gcd hi).trans (Nat.gcd_dvd_left _ _))]

theorem dbar_eq_mul {i : Fin C.n} (hi : i ∈ C.reps3) : C.dbar i = C.rolesScale * C.dbR i := by
  rw [dbR, ite_eq_left hi,
    Nat.mul_div_cancel' ((C.rolesScale_dvd_gcd hi).trans (Nat.gcd_dvd_right _ _))]

/-- The role load in units of `rolesScale`, for a configuration on representatives. -/
theorem roleLoad_scaled {dc : Fin C.n → Fin C.n → ℕ} (cfg : RoleConfig C.n C.p)
    (hcfg : ∀ k, ∀ i ∈ cfg.groups k, i ∈ C.reps3) (k : Fin C.p) :
    cfg.roleLoad (C.network dc) k = C.rolesScale * cfg.roleLoad ⟨C.dR, C.dbR, dc⟩ k := by
  have hmem : ∀ i ∈ cfg.drop k + cfg.pick k + cfg.cross k, i ∈ C.reps3 := hcfg k
  unfold RoleConfig.roleLoad
  simp only [network]
  rw [C.load_eq_mul_of_mem (f' := C.dR) (g := C.rolesScale) (Y := cfg.drop k)
      fun i hi => C.d_eq_mul (hmem i (by simp [hi])),
    C.load_eq_mul_of_mem (f' := C.dbR) (g := C.rolesScale) (Y := cfg.pick k)
      fun i hi => C.dbar_eq_mul (hmem i (by simp [hi])),
    C.load_eq_mul_of_mem (f' := C.dR) (g := C.rolesScale) (Y := cfg.cross k)
      fun i hi => C.d_eq_mul (hmem i (by simp [hi])),
    C.load_eq_mul_of_mem (f' := C.dbR) (g := C.rolesScale) (Y := cfg.cross k)
      fun i hi => C.dbar_eq_mul (hmem i (by simp [hi]))]
  ring

/-- Under schedulable domination, a role configuration on representatives within level `M`. -/
theorem exists_repConfig {dc : Fin C.n → Fin C.n → ℕ}
    (hD : SchedDominated (C.network dc) C.t C.p) {P : Plan C.n C.t C.p}
    (hP : Feasible (C.network dc) P) {M : ℕ} (hM : planMakespan P < M) :
    ∃ cfg : RoleConfig C.n C.p, size cfg.groups = C.s ∧
      totalCost C.c cfg.groups ≤ planCost C.c P ∧
      (∀ k, ∀ i ∈ cfg.groups k, i ∈ C.reps3) ∧
      ∀ k, cfg.roleLoad ⟨C.dR, C.dbR, dc⟩ k ≤ (M - 1) / C.rolesScale := by
  obtain ⟨cfg, hsize, -, hcost', hload⟩ := hD.exists_roleConfig hP
  have hcost := hcost' C.c
  have hrep := domRep3_le C.d C.dbar C.c
  have hcfg : ∀ k, ∀ i ∈ (cfg.map (domRep3 C.d C.dbar C.c)).groups k, i ∈ C.reps3 :=
    fun k i hi => by
      obtain ⟨j, rfl⟩ := cfg.mem_map_groups _ hi
      exact domRep3_mem C.d C.dbar C.c j
  refine ⟨cfg.map (domRep3 C.d C.dbar C.c), by rw [RoleConfig.size_map, hsize]; rfl,
    (cfg.totalCost_map_le C.c fun i => (hrep i).2.2).trans hcost, hcfg, fun k => ?_⟩
  have h₁ := cfg.roleLoad_map_le (C.network dc) (rep := domRep3 C.d C.dbar C.c)
    (fun i => (hrep i).1) (fun i => (hrep i).2.1) k
  have e := C.roleLoad_scaled (dc := dc) _ hcfg k
  rw [Nat.le_div_iff_mul_le C.rolesScale_pos, mul_comm]
  have := hload k
  omega

/-- Under schedulable domination, the `roles` bound is a lower bound. -/
theorem rolesWith_le {dc : Fin C.n → Fin C.n → ℕ}
    (hD : C.schedAssumed = true → SchedDominated (C.network dc) C.t C.p) {P : Plan C.n C.t C.p}
    (hP : Feasible (C.network dc) P) {M : ℕ} (hM : planMakespan P < M) :
    C.rolesWith C.dR C.dbR M ≤ (planCost C.c P : WithTop ℕ) := by
  unfold rolesWith
  split_ifs with hlist
  · obtain ⟨cfg, hsize, hcost, -, hload⟩ := C.exists_repConfig (hD hlist) hP hM
    exact (rolesBoundAt_le_totalCost _ _ C.c dc cfg hsize hload).trans
      (WithTop.coe_le_coe.mpr hcost)
  · exact zero_le

/-- Under schedulable domination, the `lagrangian` bound is a lower bound. -/
theorem lagWith_le {dc : Fin C.n → Fin C.n → ℕ}
    (hD : C.schedAssumed = true → SchedDominated (C.network dc) C.t C.p) (mu : List ℤ)
    {P : Plan C.n C.t C.p} (hP : Feasible (C.network dc) P) {M : ℕ} (hM : planMakespan P < M) :
    C.lagWith C.dR C.dbR mu M ≤ (planCost C.c P : WithTop ℕ) := by
  unfold lagWith
  split_ifs with hlist
  · obtain ⟨cfg, hsize, hcost, hcfg, hload⟩ := C.exists_repConfig (hD hlist) hP hM
    have hv := (C.lagData C.dR C.dbR mu M).value_le_totalCost cfg (fun k i hi => hcfg k i hi)
      (fun k => by
        have := hload k
        simp only [lagData, RoleConfig.roleLoad] at this ⊢
        have e₀ : load (fillW C.dR C.dbR) (cfg.cross k) =
            load C.dR (cfg.cross k) + load C.dbR (cfg.cross k) := load_add_fun _ _ _
        have e₁ : load (fun i => 2 * C.dR i) (cfg.drop k) = 2 * load C.dR (cfg.drop k) := by
          simp only [load]; rw [Multiset.sum_map_mul_left]
        have e₂ : load (fun i => 2 * C.dbR i) (cfg.pick k) = 2 * load C.dbR (cfg.pick k) := by
          simp only [load]; rw [Multiset.sum_map_mul_left]
        omega)
    rw [hsize] at hv
    exact (toNatTop_le hv).trans (WithTop.coe_le_coe.mpr hcost)
  · exact zero_le

/-- Under schedulable domination, the `balanced` bound is a lower bound. -/
theorem balWith_le {dc : Fin C.n → Fin C.n → ℕ}
    (hD : C.schedAssumed = true → SchedDominated (C.network dc) C.t C.p) (hp : 1 ≤ C.p)
    (hpt : C.p ≤ C.t) {P : Plan C.n C.t C.p}
    (hP : Feasible (C.network dc) P) {M : ℕ} (hM : planMakespan P < M) :
    C.balWith C.dR C.dbR M ≤ (planCost C.c P : WithTop ℕ) := by
  unfold balWith
  split_ifs with hlist
  · dsimp only
    split_ifs with hT
    · obtain ⟨cfg, hsize, hcost, -, hload⟩ := C.exists_repConfig (hD hlist) hP hM
      have hTmax : C.maxLevel C.rolesScale ≤ C.p * C.maxLevel C.rolesScale :=
        Nat.le_mul_of_pos_left _ hp
      refine le_trans ?_ (WithTop.coe_le_coe.mpr hcost)
      -- A configuration cheaper than the target survives the pruning; otherwise the cap suffices.
      by_cases hlt : (totalCost C.c cfg.groups : WithTop ℕ) < C.prevCost M
      · refine (min_le_left _ _).trans ((C.balData C.dR C.dbR _ M).valueBelow_le_totalCost C.dR C.dbR
          dc rfl rfl (by simp only [balData, s]; omega) (fun r τ Y hY hr hτ hYl => ?_) cfg hsize hload
          _ hlt)
        simp only [balData] at hr hτ ⊢
        rw [oneplaneTable_getD (fillW C.dR C.dbR) C.c hr (by omega)]
        exact oneplane_le_cost hY hYl
      · exact (min_le_right _ _).trans (not_lt.mp hlt)
    · exact zero_le
  · exact zero_le

/-- Under schedulable domination, the `search` bound is a lower bound. -/
theorem searchWith_le {dc : Fin C.n → Fin C.n → ℕ}
    (hD : C.schedAssumed = true → SchedDominated (C.network dc) C.t C.p) {P : Plan C.n C.t C.p}
    (hP : Feasible (C.network dc) P) {M : ℕ} (hM : planMakespan P < M) :
    C.searchWith C.dR C.dbR M ≤ (planCost C.c P : WithTop ℕ) := by
  unfold searchWith
  split_ifs with hlist hclosed
  · by_contra hlt
    push Not at hlt
    obtain ⟨S, hS, hsize, -, hcost', htmpl⟩ := hD hlist hP
    have hcost := hcost' C.c
    set rep := domRep3 C.d C.dbar C.c with hrep
    have hreple := domRep3_le C.d C.dbar C.c
    have hS' := hS.map rep
    have hcost' : ((S.map rep).cost C.c : WithTop ℕ) < (C.searchDataWith C.dR C.dbR
        (C.prevCost M) M).C :=
      lt_of_le_of_lt (WithTop.coe_le_coe.mpr ((S.cost_map_le C.c fun i => (hreple i).2.2).trans
        hcost)) hlt
    have hlo := SearchData.closed_sound _ hclosed (S.map rep) hS' (Sched.size_map.trans hsize)
      hcost'
    have hscale : C.rolesScale * (S.map rep).tmpl C.dR C.dbR ≤ (S.map rep).tmpl C.d C.dbar :=
      Sched.mul_tmpl_map_le C.rolesScale_pos (fun i => C.d_eq_mul (domRep3_mem _ _ _ i))
        (fun i => C.dbar_eq_mul (domRep3_mem _ _ _ i))
    have hmap := S.tmpl_map_le (rep := rep) C.d C.dbar (fun i => (hreple i).1)
      (fun i => (hreple i).2.1)
    have htmpl' : S.tmpl C.d C.dbar < M := lt_of_le_of_lt htmpl hM
    simp only [searchDataWith] at hlo
    have h₁ : C.rolesScale * (S.map rep).tmpl C.dR C.dbR ≤ M - 1 := by
      change S.tmpl (C.network dc).d (C.network dc).dbar < M at htmpl'
      simp only [network] at htmpl'
      omega
    have h₂ : (S.map rep).tmpl C.dR C.dbR ≤ (M - 1) / C.rolesScale :=
      (Nat.le_div_iff_mul_le C.rolesScale_pos).mpr (by rw [mul_comm]; exact h₁)
    omega
  · exact zero_le
  · exact zero_le

/-- An accepted certificate has `p ≤ t`. -/
theorem le_of_check (h : C.check = true) : C.p ≤ C.t := by
  simp only [check, headerOK, Bool.and_eq_true, decide_eq_true_eq] at h
  exact h.1.1.1.1.1.1.2

/-- An accepted certificate that lists `T+AL` has aligned durations. -/
theorem aligned_of_check (h : C.check = true) (hAL : C.assumptions.contains "T+AL" = true) :
    C.aligned = true := by
  simp only [check, headerOK, Bool.and_eq_true, Bool.or_eq_true, Bool.not_eq_true'] at h
  rcases h.1.1.1.1.2 with hno | hal
  · rw [hAL] at hno
    exact absurd hno (by decide)
  · exact hal

/-- A certificate that lists `T+AL` with a crossed pair of cities is rejected. -/
theorem check_eq_false_of_crossed (hAL : C.assumptions.contains "T+AL" = true) {x y : Fin C.n}
    (hd : C.d x < C.d y) (hdb : C.dbar y < C.dbar x) : C.check = false := by
  by_contra h
  have hal := C.aligned_of_check (Bool.not_eq_false _ ▸ h) hAL
  simp only [aligned, decide_eq_true_eq] at hal
  rcases hal x y with h' | h' <;> omega

/-- With `fastest work` and `M_1 ≠ 0`, `T` or `T+AL` is listed and `M_1` is the work bound. -/
theorem work_of_check (h : C.check = true) (hw : C.fastest = .work) :
    ∀ x ∈ C.front.head?, x.2 = 0 ∨
      (C.triAssumed = true ∧ x.2 = workBound C.d C.dbar C.t C.p) := by
  intro x hx
  simp only [check, Bool.and_eq_true] at h
  obtain ⟨-, hbounds⟩ := h
  rw [boundsCheck_eq, Bool.and_eq_true] at hbounds
  obtain ⟨hfast, -⟩ := hbounds
  rw [Option.mem_def] at hx
  simp only [fastestOK, hx, hw, Bool.or_eq_true, Bool.and_eq_true, decide_eq_true_eq] at hfast
  exact hfast

/-- Where the price bound of the least table holds, the `price` bound is a lower bound. -/
theorem priceWith_le {dc : Fin C.n → Fin C.n → ℕ}
    (hPr : C.triAssumed = true → (C.network dc).PriceBounded C.t C.p) (hp : 0 < C.p)
    (level q : ℕ) (prices : List (ℕ × ℕ × ℕ)) {P : Plan C.n C.t C.p}
    (hP : Feasible (C.network dc) P) {M : ℕ} (hM : planMakespan P < M) :
    C.priceWith level q prices M ≤ (planCost C.c P : WithTop ℕ) := by
  unfold priceWith
  split_ifs with hif
  · simp only [Bool.and_eq_true, beq_iff_eq] at hif
    rw [C.priceNet_eq dc]
    exact priceCostBound_le (hPr hif.1) hp hP (by omega)
  · exact zero_le

/-- Along an accepted strictly monotone list, every gap bound is positive. -/
theorem pos_of_gapsOK {κ : Type} (bound : κ → ℕ → WithTop ℕ) :
    ∀ (F : List (ℕ × ℕ)) (gs : List κ), gapsOK bound F gs = true → strictlyMonotone F = true →
      ∀ g ∈ gs, ∃ M, 0 < bound g M
  | [], _, h, _ => by simp [gapsOK] at h
  | [_], [], _, _ => by simp
  | [_], _ :: _, h, _ => by simp [gapsOK] at h
  | _ :: _ :: _, [], h, _ => by simp [gapsOK] at h
  | x :: z :: rest, g :: gs, h, hm => by
    simp only [gapsOK, Bool.and_eq_true, decide_eq_true_eq] at h
    simp only [strictlyMonotone, Bool.and_eq_true, decide_eq_true_eq] at hm
    intro g' hg'
    rcases List.mem_cons.mp hg' with rfl | hg'
    · refine ⟨z.2, lt_of_lt_of_le ?_ h.1⟩
      have : 0 < x.1 := by omega
      exact_mod_cast this
    · exact pos_of_gapsOK bound (z :: rest) gs h.2 hm.2 g' hg'

/-- An accepted certificate with a `price` gap lists `T` or `T+AL`. -/
theorem price_of_check (h : C.check = true) {level q : ℕ} {prices : List (ℕ × ℕ × ℕ)}
    (hg : Kind2.price level q prices ∈ C.gaps) : C.triAssumed = true := by
  simp only [check, Bool.and_eq_true] at h
  obtain ⟨⟨⟨⟨-, hmono⟩, -⟩, -⟩, hbounds⟩ := h
  rw [boundsCheck_eq, Bool.and_eq_true] at hbounds
  obtain ⟨M, hM⟩ := pos_of_gapsOK C.bound C.front C.gaps hbounds.2 hmono _ hg
  by_contra hno
  rw [Bool.not_eq_true] at hno
  simp [bound, boundWith, priceWith, hno] at hM

/-- If the fastest kind is `price` and `M_1 ≠ 0`, `T` or `T+AL` is listed, at level `M_1 − 1`. -/
theorem fastest_price_of_check (h : C.check = true) {level q : ℕ}
    {prices : List (ℕ × ℕ × ℕ)} (hk : C.fastest = .price level q prices) :
    ∀ x ∈ C.front.head?, x.2 = 0 ∨ (C.triAssumed = true ∧ level + 1 = x.2) := by
  intro x hx
  simp only [check, Bool.and_eq_true] at h
  obtain ⟨-, hbounds⟩ := h
  rw [boundsCheck_eq, Bool.and_eq_true] at hbounds
  obtain ⟨hfast, -⟩ := hbounds
  rw [Option.mem_def] at hx
  simp only [fastestOK, hx, hk, Bool.or_eq_true, Bool.and_eq_true, decide_eq_true_eq] at hfast
  rcases hfast with h0 | ⟨⟨ht, hl⟩, -⟩
  · exact .inl h0
  · exact .inr ⟨ht, hl⟩

/-- Every bound of the checker is a lower bound where its assumption holds. -/
theorem bound_le (hp : 1 ≤ C.p) (hpt : C.p ≤ C.t) {dc : Fin C.n → Fin C.n → ℕ}
    (hD : C.schedAssumed = true → SchedDominated (C.network dc) C.t C.p) (g : Kind2)
    (hPr : g.isPrice = true → C.triAssumed = true → (C.network dc).PriceBounded C.t C.p)
    {P : Plan C.n C.t C.p} (hP : Feasible (C.network dc) P) {M : ℕ} (hM : planMakespan P < M) :
    C.bound g M ≤ (planCost C.c P : WithTop ℕ) := by
  cases g with
  | relaxed => exact C.relaxedWith_le hpt _ hP hM
  | roles => exact C.rolesWith_le hD hP hM
  | lagrangian mu => exact C.lagWith_le hD mu hP hM
  | balanced => exact C.balWith_le hD hp hpt hP hM
  | search => exact C.searchWith_le hD hP hM
  | price level q prices =>
    exact C.priceWith_le (hPr rfl) hp level q prices hP hM
  | _ => exact bot_le

/-- If `fastestOK` passes, no feasible plan is faster than the first point. -/
theorem le_makespan_of_fastestOK (hp : 1 ≤ C.p) (hpt : C.p ≤ C.t)
    {dc : Fin C.n → Fin C.n → ℕ}
    (hD : C.schedAssumed = true → SchedDominated (C.network dc) C.t C.p)
    (hW : C.fastest = .work → C.triAssumed = true → WorkBounded (C.network dc) C.t C.p)
    (hPr : C.fastest.isPrice = true → C.triAssumed = true →
      (C.network dc).PriceBounded C.t C.p)
    (hfast : C.fastestOK C.bound = true) {P : Plan C.n C.t C.p}
    (hP : Feasible (C.network dc) P) : ∀ x ∈ C.front.head?, x.2 ≤ planMakespan P := by
  intro x hx
  have hno : ∀ g : Kind2, g.isPrice = false → g.isPrice = true → C.triAssumed = true →
      (C.network dc).PriceBounded C.t C.p :=
    fun g hf ht => absurd (hf ▸ ht) (by decide)
  rw [Option.mem_def] at hx
  simp only [fastestOK, hx] at hfast
  by_cases h0 : x.2 = 0
  · rw [h0]
    exact Nat.zero_le _
  simp only [h0, decide_false, Bool.false_or] at hfast
  cases hk : C.fastest with
  | closed =>
    rw [hk] at hfast
    simp only [Bool.and_eq_true, decide_eq_true_eq, symmetric] at hfast
    have hS : (C.network dc).dbar = (C.network dc).d := funext fun i => (hfast.1 i).symm
    rw [hfast.2]
    exact hP.minOf_le_makespan hS C.c hp hpt
  | relaxed =>
    rw [hk] at hfast
    simp only [decide_eq_true_eq] at hfast
    by_contra hlt
    push Not at hlt
    have := C.bound_le hp hpt hD .relaxed (hno _ rfl) hP hlt
    rw [hfast] at this
    exact absurd this (by simp)
  | roles =>
    rw [hk] at hfast
    simp only [decide_eq_true_eq] at hfast
    by_contra hlt
    push Not at hlt
    have := C.bound_le hp hpt hD .roles (hno _ rfl) hP hlt
    rw [hfast] at this
    exact absurd this (by simp)
  | balanced =>
    rw [hk] at hfast
    simp only [decide_eq_true_eq] at hfast
    by_contra hlt
    push Not at hlt
    have := C.bound_le hp hpt hD .balanced (hno _ rfl) hP hlt
    rw [hfast] at this
    exact absurd this (by simp)
  | search =>
    rw [hk] at hfast
    simp only [decide_eq_true_eq] at hfast
    by_contra hlt
    push Not at hlt
    have := C.bound_le hp hpt hD .search (hno _ rfl) hP hlt
    rw [hfast] at this
    exact absurd this (by simp)
  | work =>
    rw [hk] at hfast
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hfast
    rw [hfast.2]
    exact hW hk hfast.1 hP
  | price level q prices =>
    rw [hk] at hfast
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hfast
    obtain ⟨⟨htri, hlev⟩, hok⟩ := hfast
    have := lt_makespan_of_priceFastOK (N := C.network dc) (hPr (by simp [hk, Kind2.isPrice]) htri)
      hp hok hP
    omega
  | _ => rw [hk] at hfast; simp at hfast

/-- The obligations imply the front, for any family of sound gap bounds. -/
theorem front_of_bounds (hhead : C.headerOK = true)
    (hmono : strictlyMonotone C.front = true) (hlast : C.lastOK = true)
    (dc : Fin C.n → Fin C.n → ℕ)
    (hplans : C.plans.length = C.front.length ∧ ∀ x ∈ C.plans.zip C.front,
      Feasible (C.network dc) x.1 ∧ planCost C.c x.1 = x.2.1 ∧ planMakespan x.1 = x.2.2)
    (bound : Kind2 → ℕ → WithTop ℕ) (hgaps : gapsOK bound C.front C.gaps = true)
    (hbound : ∀ g ∈ C.gaps, ∀ {P : Plan C.n C.t C.p}, Feasible (C.network dc) P →
      ∀ M, planMakespan P < M → bound g M ≤ (planCost C.c P : WithTop ℕ))
    (hfast : ∀ {P : Plan C.n C.t C.p}, Feasible (C.network dc) P →
      ∀ x ∈ C.front.head?, x.2 ≤ planMakespan P) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front := by
  simp only [headerOK, Bool.and_eq_true, decide_eq_true_eq] at hhead
  obtain ⟨⟨⟨⟨-, -⟩, hpt⟩, -⟩, -⟩ := hhead
  refine ⟨fun x hx => ?_, fun y hy => ?_, ?_⟩
  · -- Every point is achieved by its plan.
    obtain ⟨P, hPx⟩ := exists_mem_zip_of_mem hplans.1 hx
    obtain ⟨hok, hcost, hmk⟩ := hplans.2 _ hPx
    exact ⟨P, hok, Prod.ext hcost hmk⟩
  · -- Every feasible plan is weakly dominated.
    obtain ⟨P, hP, rfl⟩ := hy
    refine exists_le_of_gapsOK bound _ C.front C.gaps
      (fun g hg M hM => hbound g hg hP M hM) hgaps (hfast hP) (fun x hx => ?_)
    simp only [lastOK] at hlast
    rw [Option.mem_def] at hx
    rw [hx] at hlast
    simp only [decide_eq_true_eq] at hlast
    rw [hlast]
    exact hP.minOf_le_cost_emin C.c hpt
  · -- The points are pairwise incomparable.
    refine (pairwise_of_strictlyMonotone hmono).imp fun {a b} hab => ⟨fun hle => ?_, fun hle => ?_⟩
    · exact absurd (Prod.le_def.mp hle).1 (not_le.mpr hab.2)
    · exact absurd (Prod.le_def.mp hle).2 (not_le.mpr hab.1)

/-- The obligations imply the front, with the plans' feasibility on `dc` as a hypothesis. -/
theorem sound_of_obligations (hhead : C.headerOK = true)
    (hmono : strictlyMonotone C.front = true) (hlast : C.lastOK = true)
    (hbounds : C.boundsCheck = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hplans : C.plans.length = C.front.length ∧ ∀ x ∈ C.plans.zip C.front,
      Feasible (C.network dc) x.1 ∧ planCost C.c x.1 = x.2.1 ∧ planMakespan x.1 = x.2.2)
    (hD : C.schedAssumed = true → SchedDominated (C.network dc) C.t C.p)
    (hW : C.fastest = .work → C.triAssumed = true → WorkBounded (C.network dc) C.t C.p)
    (hPr : C.usesPrice = true → C.triAssumed = true → (C.network dc).PriceBounded C.t C.p) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front := by
  rw [boundsCheck_eq, Bool.and_eq_true] at hbounds
  obtain ⟨hfast, hgaps⟩ := hbounds
  have hhead' := hhead
  simp only [headerOK, Bool.and_eq_true, decide_eq_true_eq] at hhead'
  obtain ⟨⟨⟨⟨-, hp⟩, hpt⟩, -⟩, -⟩ := hhead'
  refine C.front_of_bounds hhead hmono hlast dc hplans C.bound hgaps
    (fun g hg P hP M hM => C.bound_le hp hpt hD g (fun hpr => hPr (by
      simp only [usesPrice, Bool.or_eq_true, List.any_eq_true]
      exact .inr ⟨g, hg, hpr⟩)) hP hM)
    fun hP => C.le_makespan_of_fastestOK hp hpt hD hW
      (fun hf => hPr (by simp [usesPrice, hf])) hfast hP

/-- Accepted certificates list the front for every table under which their bounds hold. -/
theorem check_sound_of_workBounded (h : C.check = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hD : C.schedAssumed = true → SchedDominated (C.network dc) C.t C.p)
    (hW : C.fastest = .work → C.triAssumed = true → WorkBounded (C.network dc) C.t C.p)
    (hPr : C.usesPrice = true → C.triAssumed = true → (C.network dc).PriceBounded C.t C.p) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front := by
  simp only [check, Bool.and_eq_true] at h
  obtain ⟨⟨⟨⟨hhead, hmono⟩, hplans⟩, hlast⟩, hbounds⟩ := h
  simp only [plansOK, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at hplans
  exact C.sound_of_obligations hhead hmono hlast hbounds dc
    ⟨hplans.1, fun x hx => ⟨planOK_feasible dc (hplans.2 x hx).1.1, (hplans.2 x hx).1.2,
      (hplans.2 x hx).2⟩⟩ hD hW hPr

/-- Accepted certificates list the front under schedulable domination, and (T) if `T` is listed. -/
theorem check_sound_of_schedDominated (h : C.check = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hD : C.schedAssumed = true → SchedDominated (C.network dc) C.t C.p)
    (hT : C.assumptions.contains "T" = true → (C.network dc).ATriHub2) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front := by
  -- `T` or `T+AL` is listed: (T) holds, or schedulable domination.
  have hroute : C.triAssumed = true →
      (C.network dc).ATriHub2 ∨ SchedDominated (C.network dc) C.t C.p := fun htri => by
    by_cases hlist : C.assumptions.contains "T" = true
    · exact .inl (hT hlist)
    · have hAL : C.assumptions.contains "T+AL" = true := by
        rw [triAssumed, Bool.or_eq_true] at htri
        exact htri.resolve_left hlist
      exact .inr (hD (by rw [schedAssumed, hAL, Bool.or_true]))
  refine C.check_sound_of_workBounded h dc hD (fun _ htri => ?_) fun _ htri => ?_
  · rcases hroute htri with h' | h'
    · exact h'.workBounded
    · exact h'.workBounded
  · rcases hroute htri with h' | h'
    · exact h'.priceBounded
    · exact h'.priceBounded

/-- Soundness under (A1-NS), whatever the certificate lists. -/
theorem check_sound_A1NS (h : C.check = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hA : (C.network dc).A1NS) : IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front :=
  C.check_sound_of_workBounded h dc (fun _ => schedDominated_of_A1NS hA (C.le_of_check h))
    (fun _ _ => (schedDominated_of_A1NS hA (C.le_of_check h)).workBounded)
    fun _ _ => (schedDominated_of_A1NS hA (C.le_of_check h)).priceBounded

/-- Without `T+AL`, `schedAssumed` means `A1-NS` is listed. -/
theorem contains_of_schedAssumed (hno : C.assumptions.contains "T+AL" = false)
    (hs : C.schedAssumed = true) : C.assumptions.contains "A1-NS" = true := by
  rw [schedAssumed, hno, Bool.or_false] at hs
  exact hs

/-- Without `T+AL`: soundness under (A1-NS) if listed and (T) if `T` is listed. -/
theorem check_sound (h : C.check = true) (hno : C.assumptions.contains "T+AL" = false)
    (dc : Fin C.n → Fin C.n → ℕ)
    (hA : C.assumptions.contains "A1-NS" = true → (C.network dc).A1NS)
    (hT : C.assumptions.contains "T" = true → (C.network dc).ATriHub2) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front :=
  C.check_sound_of_schedDominated h dc (fun hs =>
    schedDominated_of_A1NS (hA (C.contains_of_schedAssumed hno hs)) (C.le_of_check h)) hT

/-- Without `A1-NS` or `T+AL`: soundness under the triangles through a hub, (T) for `price`. -/
theorem check_sound_work (h : C.check = true) (hA : C.assumptions.contains "A1-NS" = false)
    (hAL : C.assumptions.contains "T+AL" = false) (dc : Fin C.n → Fin C.n → ℕ)
    (hT : (C.network dc).ATriHub ∨ (C.network dc).ATriHubGoal)
    (hPr : C.usesPrice = true → (C.network dc).ATriHub2) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front :=
  C.check_sound_of_workBounded h dc
    (fun hs => absurd hs (by rw [schedAssumed, hA, hAL]; decide))
    (fun _ _ => workBounded_of_hub hT) fun hu _ => (hPr hu).priceBounded

theorem check_sound_work_hub2 (h : C.check = true) (hA : C.assumptions.contains "A1-NS" = false)
    (hAL : C.assumptions.contains "T+AL" = false) (dc : Fin C.n → Fin C.n → ℕ)
    (hT : (C.network dc).ATriHub2) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front :=
  C.check_sound_work h hA hAL dc (.inl hT.1) fun _ => hT

end Cert2

end ZenoFront
