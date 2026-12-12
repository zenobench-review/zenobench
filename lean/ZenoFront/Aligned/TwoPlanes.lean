/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Aligned.AlignedDomination

/-!
# No harmful waiting with two planes

With at most two planes, some schedule of every role configuration reaches its largest role
load, so the front is read off the role configurations.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n t p : ℕ}

/-! ### One block -/

theorem sum_take_add_add_sum_drop (f : Fin n → ℕ) {L : List (Fin n)} {j : ℕ} {x : Fin n}
    (hx : L[j]? = some x) :
    ((L.take j).map f).sum + f x + ((L.drop (j + 1)).map f).sum = (L.map f).sum := by
  obtain ⟨hj, rfl⟩ := List.getElem?_eq_some_iff.mp hx
  conv_rhs => rw [← List.take_append_drop j L, List.drop_eq_getElem_cons hj]
  simp only [List.map_append, List.map_cons, List.sum_append, List.sum_cons]
  omega

/-- For `L` sorted by `ε`, its `j`-th link term is at most `max(2 δ(L), 2 δ̄(L))`. -/
theorem block_le {d db : Fin n → ℕ} {L : List (Fin n)}
    (hL : L.Pairwise fun x y => d x + db y ≤ d y + db x) {j : ℕ} {x : Fin n}
    (hx : L[j]? = some x) :
    2 * ((L.take j).map d).sum + d x + db x + 2 * ((L.drop (j + 1)).map db).sum ≤
      max (2 * (L.map d).sum) (2 * (L.map db).sum) := by
  obtain ⟨hj, hxj⟩ := List.getElem?_eq_some_iff.mp hx
  have hsplit : L = L.take j ++ x :: L.drop (j + 1) := by
    rw [← hxj, ← List.drop_eq_getElem_cons hj, List.take_append_drop]
  have hP := hL
  rw [hsplit, List.pairwise_append, List.pairwise_cons] at hP
  obtain ⟨-, ⟨hxC, -⟩, hAC⟩ := hP
  have hd := sum_take_add_add_sum_drop d hx
  have hdb := sum_take_add_add_sum_drop db hx
  have h₁ := le_max_left (2 * (L.map d).sum) (2 * (L.map db).sum)
  have h₂ := le_max_right (2 * (L.map d).sum) (2 * (L.map db).sum)
  rcases le_total (db x) (d x) with h | h
  · have : ((L.drop (j + 1)).map db).sum ≤ ((L.drop (j + 1)).map d).sum :=
      List.sum_le_sum fun c hc => by have := hxC c hc; omega
    omega
  · have : ((L.take j).map d).sum ≤ ((L.take j).map db).sum :=
      List.sum_le_sum fun a ha => by have := hAC a ha x List.mem_cons_self; omega
    omega

/-! ### Link terms against role loads -/

namespace Sched

variable (S : Sched n p)

/-- A link term is at most `2 δ` of the dropping plane's drop-offs plus `2 δ̄` of the picking
plane's pick-ups. -/
theorem Valid.term_le {S : Sched n p} (hv : S.Valid) (d db : Fin n → ℕ) (v : Fin p)
    (l : Fin (S.picks v).length) :
    S.term d db v l ≤
      2 * ((S.drops (S.mate v l).1).map d).sum + 2 * ((S.picks v).map db).sum := by
  have hl : (S.picks v)[(l : ℕ)]? = some (S.picks v)[l] := by
    rw [List.getElem?_eq_getElem l.isLt, Fin.getElem_fin]
  have hx : (S.drops (S.mate v l).1)[(S.mate v l).2]? = some (S.picks v)[l] := by
    rw [hv.city v l l.isLt, hl]
  have h₁ := sum_take_add_add_sum_drop d hx
  have h₂ := sum_take_add_add_sum_drop db hl
  simp only [term, pre, suf]
  omega

/-- A link within one plane has a term at most that plane's role load. -/
theorem Valid.term_le_load_of_self {S : Sched n p} (hv : S.Valid) (d db : Fin n → ℕ) (v : Fin p)
    (l : Fin (S.picks v).length) (h : (S.mate v l).1 = v) : S.term d db v l ≤ S.load d db v := by
  have := hv.term_le d db v l
  rw [h] at this
  simp only [load]
  omega

theorem tmpl_eq_of_term_le {d db : Fin n → ℕ}
    (h : ∀ v l, S.term d db v l ≤ univ.sup (S.load d db)) :
    S.tmpl d db = univ.sup (S.load d db) :=
  max_eq_left (Finset.sup_le fun v _ => Finset.sup_le fun l _ => h v l)

end Sched

/-! ### The schedule of a role configuration on two planes -/

/-- The largest role load `max_k λ_k` (0 without planes). -/
def RoleConfig.maxRoleLoad (N : Network n) (R : RoleConfig n p) : ℕ := univ.sup (R.roleLoad N)

namespace TwoPlanes

/-- `x` before `y` in the order of `ε = d − d̄`. -/
def epsLe (d db : Fin n → ℕ) (x y : Fin n) : Bool := decide (d x + db y ≤ d y + db x)

theorem pairwise_mergeSort_epsLe (d db : Fin n → ℕ) (l : List (Fin n)) :
    (l.mergeSort (epsLe d db)).Pairwise fun x y => d x + db y ≤ d y + db x := by
  have := List.pairwise_mergeSort (le := epsLe d db)
    (fun a b c hab hbc => by simp only [epsLe, decide_eq_true_eq] at hab hbc ⊢; omega)
    (fun a b => by simp only [epsLe, Bool.or_eq_true, decide_eq_true_eq]; omega) l
  simpa only [epsLe, decide_eq_true_eq] using this

def other (k : Fin 2) : Fin 2 := k + 1

@[simp] theorem other_zero : other 0 = 1 := rfl

@[simp] theorem other_one : other 1 = 0 := rfl

@[simp] theorem other_other (k : Fin 2) : other (other k) = k := by fin_cases k <;> rfl

theorem other_injective : Function.Injective other := fun a b h => by
  rw [← other_other a, h, other_other]

variable (d db : Fin n → ℕ) (R : RoleConfig n 2)

/-- The cross drop-offs `D_k − P_k`, picked up by the other plane, sorted by `ε`. -/
noncomputable def crossList (k : Fin 2) : List (Fin n) := (R.drop k - R.pick k).toList.mergeSort (epsLe d db)

/-- The self drop-offs `D_k ∩ P_k`. -/
noncomputable def selfList (k : Fin 2) : List (Fin n) := (R.drop k ∩ R.pick k).toList

theorem pick_sub_drop (k : Fin 2) : R.pick k - R.drop k = R.drop (other k) - R.pick (other k) := by
  ext x
  have hb := congrArg (Multiset.count x) R.sum_drop_eq_sum_pick
  simp only [Fin.sum_univ_two, Multiset.count_add] at hb
  simp only [Multiset.count_sub]
  fin_cases k <;> simp only [Fin.zero_eta, Fin.mk_one, other_zero, other_one] <;> omega

/-- Cross drop-offs (sorted by `ε`) then self drop-offs; self pick-ups then the other plane's
cross drop-offs; links by position. -/
noncomputable def sched : Sched n 2 where
  drops k := crossList d db R k ++ selfList R k
  picks k := selfList R k ++ crossList d db R (other k)
  cross := R.cross
  mate v l := if l < (selfList R v).length then (v, (crossList d db R v).length + l)
    else (other v, l - (selfList R v).length)

theorem sched_schedules : (sched d db R).Schedules R := by
  intro k
  refine ⟨?_, ?_, rfl⟩
  · change ((crossList d db R k ++ selfList R k : List (Fin n)) : Multiset (Fin n)) = R.drop k
    rw [← Multiset.coe_add, crossList, selfList, Multiset.coe_eq_coe.mpr (List.mergeSort_perm _ _),
      Multiset.coe_toList, Multiset.coe_toList, Multiset.sub_add_inter]
  · change ((selfList R k ++ crossList d db R (other k) : List (Fin n)) : Multiset (Fin n)) =
      R.pick k
    rw [← Multiset.coe_add, crossList, selfList, Multiset.coe_eq_coe.mpr (List.mergeSort_perm _ _),
      Multiset.coe_toList, Multiset.coe_toList, ← pick_sub_drop, Multiset.inter_comm, add_comm,
      Multiset.sub_add_inter]

@[simp] theorem sched_drops (k : Fin 2) :
    (sched d db R).drops k = crossList d db R k ++ selfList R k := rfl

@[simp] theorem sched_picks (k : Fin 2) :
    (sched d db R).picks k = selfList R k ++ crossList d db R (other k) := rfl

theorem sched_mate_self {v : Fin 2} {l : ℕ} (h : l < (selfList R v).length) :
    (sched d db R).mate v l = (v, (crossList d db R v).length + l) := by
  simp [sched, h]

theorem sched_mate_cross {v : Fin 2} {l : ℕ} (h : ¬ l < (selfList R v).length) :
    (sched d db R).mate v l = (other v, l - (selfList R v).length) := by
  simp [sched, h]

theorem sched_valid : (sched d db R).Valid where
  odd := R.odd_card_cross
  city v l hl := by
    simp only [sched_picks, List.length_append] at hl
    by_cases h : l < (selfList R v).length
    · rw [sched_mate_self d db R h]
      dsimp only
      rw [sched_drops, sched_picks, List.getElem?_append_right (by omega),
        List.getElem?_append_left h, Nat.add_sub_cancel_left]
    · rw [sched_mate_cross d db R h]
      dsimp only
      rw [sched_drops, sched_picks, List.getElem?_append_left (by omega),
        List.getElem?_append_right (by omega)]
  inj v l v' l' hl hl' h := by
    simp only [sched_picks, List.length_append] at hl hl'
    by_cases h₁ : l < (selfList R v).length <;> by_cases h₂ : l' < (selfList R v').length
    · rw [sched_mate_self d db R h₁, sched_mate_self d db R h₂, Prod.mk.injEq] at h
      obtain ⟨rfl, h⟩ := h
      exact ⟨rfl, by omega⟩
    · rw [sched_mate_self d db R h₁, sched_mate_cross d db R h₂, Prod.mk.injEq] at h
      obtain ⟨rfl, h⟩ := h
      omega
    · rw [sched_mate_cross d db R h₁, sched_mate_self d db R h₂, Prod.mk.injEq] at h
      obtain ⟨rfl, h⟩ := h
      omega
    · rw [sched_mate_cross d db R h₁, sched_mate_cross d db R h₂, Prod.mk.injEq] at h
      obtain ⟨h, h'⟩ := h
      obtain rfl := other_injective h
      exact ⟨rfl, by omega⟩
  count := by
    simp only [sched_drops, sched_picks, List.length_append, Fin.sum_univ_two, other_zero, other_one]
    omega

theorem sched_term_le (v : Fin 2) (l : Fin ((sched d db R).picks v).length) :
    (sched d db R).term d db v l ≤
      max ((sched d db R).load d db v) ((sched d db R).load d db (other v)) := by
  by_cases h : (l : ℕ) < (selfList R v).length
  · exact ((sched_valid d db R).term_le_load_of_self d db v l
      (by rw [sched_mate_self d db R h])).trans (le_max_left _ _)
  · obtain ⟨j, hj⟩ : ∃ j, (l : ℕ) = (selfList R v).length + j := ⟨l - (selfList R v).length, by omega⟩
    have hlt := l.isLt
    simp only [sched_picks, List.length_append] at hlt
    have hjl : j < (crossList d db R (other v)).length := by omega
    have hmate : (sched d db R).mate v l = (other v, j) := by
      rw [sched_mate_cross d db R h, hj, Nat.add_sub_cancel_left]
    have hx : (crossList d db R (other v))[j]? = some (crossList d db R (other v))[j] :=
      List.getElem?_eq_getElem hjl
    have hpx : ((sched d db R).picks v)[l] = (crossList d db R (other v))[j] := by
      have e : ((sched d db R).picks v)[(l : ℕ)]? = some (crossList d db R (other v))[j] := by
        change (selfList R v ++ crossList d db R (other v))[(l : ℕ)]? = _
        rw [List.getElem?_append_right (by omega), hj, Nat.add_sub_cancel_left]
        exact hx
      rw [List.getElem?_eq_getElem l.isLt] at e
      rw [Fin.getElem_fin]
      exact Option.some.inj e
    have hpre : (sched d db R).pre d (other v) j =
        2 * (((crossList d db R (other v)).take j).map d).sum := by
      simp only [Sched.pre, sched_drops, List.take_append_of_le_length hjl.le]
    have hsuf : (sched d db R).suf db v l =
        2 * (((crossList d db R (other v)).drop (j + 1)).map db).sum := by
      simp only [Sched.suf, sched_picks]
      rw [hj, Nat.add_assoc, List.drop_length_add_append]
    have hterm : (sched d db R).term d db v l = (sched d db R).pre d (other v) j +
        d (crossList d db R (other v))[j] + db (crossList d db R (other v))[j] +
          (sched d db R).suf db v l := by
      simp only [Sched.term, hmate, hpx]
    have hb := block_le (pairwise_mergeSort_epsLe d db _) hx
    have hlu : 2 * ((crossList d db R (other v)).map d).sum ≤
        (sched d db R).load d db (other v) := by
      simp only [Sched.load, sched_drops, List.map_append, List.sum_append]
      omega
    have hlv : 2 * ((crossList d db R (other v)).map db).sum ≤ (sched d db R).load d db v := by
      simp only [Sched.load, sched_picks, List.map_append, List.sum_append]
      omega
    rw [hterm, hpre, hsuf]
    exact hb.trans (max_le (hlu.trans (le_max_right _ _)) (hlv.trans (le_max_left _ _)))

theorem sched_tmpl : (sched d db R).tmpl d db = univ.sup ((sched d db R).load d db) :=
  Sched.tmpl_eq_of_term_le _ fun v l => (sched_term_le d db R v l).trans
    (max_le (le_sup (f := (sched d db R).load d db) (mem_univ _))
      (le_sup (f := (sched d db R).load d db) (mem_univ _)))

end TwoPlanes

/-- With at most two planes, some valid schedule of a role configuration has closed form
`max_k λ_k`. -/
theorem RoleConfig.exists_sched_tmpl_eq_maxRoleLoad (N : Network n) (R : RoleConfig n p)
    (hp : p ≤ 2) :
    ∃ S : Sched n p, S.Valid ∧ S.Schedules R ∧ S.tmpl N.d N.dbar = R.maxRoleLoad N := by
  have hsup : ∀ S : Sched n p, S.Schedules R → univ.sup (S.load N.d N.dbar) = R.maxRoleLoad N :=
    fun S hS => by
      simp only [RoleConfig.maxRoleLoad]
      congr 1
      funext k
      exact hS.load_eq N k
  rcases Nat.lt_or_ge p 2 with hp1 | hp2
  · have : Subsingleton (Fin p) := Fin.subsingleton_iff_le_one.mpr (by omega)
    obtain ⟨S, hv, hS⟩ := R.exists_sched
    refine ⟨S, hv, hS, ?_⟩
    rw [S.tmpl_eq_of_term_le fun v l => (hv.term_le_load_of_self _ _ v l
      (Subsingleton.elim _ _)).trans (le_sup (f := S.load N.d N.dbar) (mem_univ v)), hsup S hS]
  · obtain rfl : p = 2 := by omega
    exact ⟨_, TwoPlanes.sched_valid N.d N.dbar R, TwoPlanes.sched_schedules N.d N.dbar R,
      (TwoPlanes.sched_tmpl _ _ R).trans (hsup _ (TwoPlanes.sched_schedules _ _ R))⟩

theorem RoleConfig.maxRoleLoad_le_tmpl (N : Network n) {R : RoleConfig n p} {S : Sched n p}
    (hS : S.Schedules R) : R.maxRoleLoad N ≤ S.tmpl N.d N.dbar :=
  Finset.sup_le fun k _ => (hS.load_eq N k) ▸ S.load_le_tmpl N.d N.dbar k

/-- For `p ≤ 2`, the least closed form `m(cfg)` is the largest role load. -/
theorem RoleConfig.leastTmpl_eq_maxRoleLoad (N : Network n) (R : RoleConfig n p) (hp : p ≤ 2) :
    R.leastTmpl N = R.maxRoleLoad N := by
  obtain ⟨S, hv, hS, htm⟩ := R.exists_sched_tmpl_eq_maxRoleLoad N hp
  obtain ⟨S', -, hS', htm'⟩ := R.exists_leastTmpl N
  exact le_antisymm (htm ▸ RoleConfig.leastTmpl_le N hv hS)
    (htm' ▸ RoleConfig.maxRoleLoad_le_tmpl N hS')

/-- The points `(c(cfg), max_k λ_k(cfg))` of the role configurations with `2t − p` landings. -/
def loadPoints (N : Network n) (c : Fin n → ℕ) (t p : ℕ) : Set (ℕ × ℕ) :=
  {x | ∃ R : RoleConfig n p, size R.groups = 2 * t - p ∧ (totalCost c R.groups, R.maxRoleLoad N) = x}

theorem configPoints_eq_loadPoints (N : Network n) (c : Fin n → ℕ) (hp : p ≤ 2) :
    configPoints N c t p = loadPoints N c t p := by
  unfold configPoints loadPoints
  simp_rw [RoleConfig.leastTmpl_eq_maxRoleLoad N _ hp]

theorem loadPoints_subset_schedPoints (N : Network n) (c : Fin n → ℕ) (hp : p ≤ 2) :
    loadPoints N c t p ⊆ schedPoints N c t p := by
  rintro x ⟨R, hsize, rfl⟩
  obtain ⟨S, hv, hS, htm⟩ := R.exists_sched_tmpl_eq_maxRoleLoad N hp
  exact ⟨S, hv, by rw [hS.size_eq, hsize], by rw [hS.cost_eq c, htm]⟩

theorem schedPoints_dominated_loadPoints (N : Network n) (c : Fin n → ℕ) :
    ∀ y ∈ schedPoints N c t p, ∃ x ∈ loadPoints N c t p, x ≤ y := by
  rintro y ⟨S, hv, hsize, rfl⟩
  have hS := Sched.schedules_toRoleConfig hv
  exact ⟨_, ⟨S.toRoleConfig hv, by rw [← hS.size_eq, hsize], rfl⟩,
    Prod.le_def.mpr ⟨(hS.cost_eq c).ge, RoleConfig.maxRoleLoad_le_tmpl N hS⟩⟩

theorem SchedDominated.loadPoints_subset_dominated {N : Network n} (hD : SchedDominated N t p)
    (hp : p ≤ 2) (c : Fin n → ℕ) :
    loadPoints N c t p ⊆ achievable N c t p ∧
      ∀ y ∈ achievable N c t p, ∃ x ∈ loadPoints N c t p, x ≤ y :=
  ⟨(loadPoints_subset_schedPoints N c hp).trans (schedPoints_subset_achievable N c),
    fun y hy => by
      obtain ⟨z, hz, hzy⟩ := hD.achievable_dominated c y hy
      obtain ⟨x, hx, hxz⟩ := schedPoints_dominated_loadPoints N c z hz
      exact ⟨x, hx, hxz.trans hzy⟩⟩

theorem SchedDominated.minimal_achievable_iff_loadPoints {N : Network n}
    (hD : SchedDominated N t p) (hp : p ≤ 2) (c : Fin n → ℕ) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable N c t p) x ↔ Minimal (· ∈ loadPoints N c t p) x :=
  (minimal_iff_of_subset_of_dominated (hD.loadPoints_subset_dominated hp c).1
    (hD.loadPoints_subset_dominated hp c).2 x).symm

theorem SchedDominated.isParetoFront_achievable_iff_loadPoints {N : Network n}
    (hD : SchedDominated N t p) (hp : p ≤ 2) (c : Fin n → ℕ) (F : List (ℕ × ℕ)) :
    IsParetoFront (achievable N c t p) F ↔ IsParetoFront (loadPoints N c t p) F :=
  (isParetoFront_iff_of_subset_of_dominated (hD.loadPoints_subset_dominated hp c).1
    (hD.loadPoints_subset_dominated hp c).2 F).symm

theorem minimal_achievable_iff_loadPoints {N : Network n} (hA : N.A1NS) (hp : p ≤ 2)
    (hpt : p ≤ t) (c : Fin n → ℕ) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable N c t p) x ↔ Minimal (· ∈ loadPoints N c t p) x :=
  (schedDominated_of_A1NS hA hpt).minimal_achievable_iff_loadPoints hp c x

theorem isParetoFront_achievable_iff_loadPoints {N : Network n} (hA : N.A1NS) (hp : p ≤ 2)
    (hpt : p ≤ t) (c : Fin n → ℕ) (F : List (ℕ × ℕ)) :
    IsParetoFront (achievable N c t p) F ↔ IsParetoFront (loadPoints N c t p) F :=
  (schedDominated_of_A1NS hA hpt).isParetoFront_achievable_iff_loadPoints hp c F

theorem minimal_achievable_iff_loadPoints_aligned {N : Network n} (hT : N.ATriHub2)
    (hAl : N.Aligned) (hp : p ≤ 2) (hpt : p ≤ t) (c : Fin n → ℕ) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable N c t p) x ↔ Minimal (· ∈ loadPoints N c t p) x :=
  (schedDominated_of_aligned hT hAl hpt).minimal_achievable_iff_loadPoints hp c x

theorem isParetoFront_achievable_iff_loadPoints_aligned {N : Network n} (hT : N.ATriHub2)
    (hAl : N.Aligned) (hp : p ≤ 2) (hpt : p ≤ t) (c : Fin n → ℕ) (F : List (ℕ × ℕ)) :
    IsParetoFront (achievable N c t p) F ↔ IsParetoFront (loadPoints N c t p) F :=
  (schedDominated_of_aligned hT hAl hpt).isParetoFront_achievable_iff_loadPoints hp c F

end ZenoFront
