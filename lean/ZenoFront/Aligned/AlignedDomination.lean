/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Aligned.Payment
public import ZenoFront.Aligned.PairSched
public import ZenoFront.Scheduled.NSFront

/-!
# Schedulable domination for aligned instances

Under the hub triangles on an aligned instance, every feasible plan is dominated by a valid
scheduled configuration, so the front does not depend on the central table.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n t p : ℕ}

/-- A sum over the values of a partial map, each taken at most once, is at most the full sum. -/
theorem sum_elim_le_sum {κ ι : Type*} [Fintype κ] [Fintype ι] [DecidableEq ι]
    (f : κ → Option ι) (hf : ∀ a b i, f a = some i → f b = some i → a = b) (g : ι → ℕ) :
    ∑ a, (f a).elim 0 g ≤ ∑ i, g i := by
  calc ∑ a, (f a).elim 0 g = ∑ a, ∑ i, (if f a = some i then g i else 0) := by
        refine Finset.sum_congr rfl fun a _ => ?_
        cases hfa : f a with
        | none => simp
        | some j => simp [Finset.sum_ite_eq]
    _ = ∑ i, ∑ a, (if f a = some i then g i else 0) := Finset.sum_comm
    _ ≤ ∑ i, g i := by
        refine Finset.sum_le_sum fun i _ => ?_
        by_cases hex : ∃ a, f a = some i
        · obtain ⟨a₀, ha₀⟩ := hex
          rw [Finset.sum_eq_single a₀ (fun b _ hb => by
            rw [ite_eq_right fun hfb => hb (hf b a₀ i hfb ha₀)]) (fun hn =>
              absurd (Finset.mem_univ a₀) hn), ite_eq_left ha₀]
        · rw [Finset.sum_eq_zero fun a _ => ite_eq_right fun hfa => hex ⟨a, hfa⟩]
          exact Nat.zero_le _

theorem landCost_eq_landCity (c : Fin n → ℕ) (ℓ : Leg n t) :
    landCost c ℓ = ℓ.landCity.elim 0 c := by
  unfold landCost Leg.landCity
  rcases ℓ.dst with _ | x | _ <;> rfl

namespace LegSys

variable {ι : Type} [Fintype ι] [DecidableEq ι] {L : LegSys n t p ι} {N : Network n}

/-- A normal leg system gives a valid scheduled configuration with `2t − p` landings, closed form
at most `M`, paid by distinct legs. -/
theorem OK.exists_sched (h : L.OK N) (hN : L.Normal) (hT : N.ATriHub2) (hAl : N.Aligned) {M : ℕ}
    (hM : ∀ i, (L.leg i).arr ≤ M) (hp : 0 < p) (hpt : p ≤ t) :
    ∃ S : Sched n p, S.Valid ∧ S.size = 2 * t - p ∧
      (∀ c : Fin n → ℕ, S.cost c ≤ ∑ i, landCost c (L.leg i)) ∧ S.tmpl N.d N.dbar ≤ M := by
  classical
  have hme : ∀ a : {s // L.IsStart s}, ∃ e, h.mate a.1 = some e := fun a => h.exists_mate a.2
  choose me hme using hme
  have hme_end : ∀ a, L.IsEnd (me a) := fun a => (h.mate_isStart (hme a)).2
  have hme_inj : Function.Injective me := fun a b hab =>
    Subtype.ext (h.mate.inj (hme a) (hab ▸ hme b))
  let nx : {s // L.IsStart s} ≃. {s // L.IsStart s} :=
    pequivOfRel (fun a b => L.succ (me a) = some b.1)
      (fun _ _ _ h₁ h₂ => Subtype.ext (Option.some.inj (h₁.symm.trans h₂)))
      (fun _ _ _ h₁ h₂ => hme_inj (L.succ.inj h₁ h₂))
  have hnx : ∀ a b, nx a = some b ↔ L.succ (me a) = some b.1 := fun a b =>
    pequivOfRel_eq_some
  let Q : PairSys n t p {s // L.IsStart s} :=
    { sI := fun a => (L.leg a.1).src.isCI
      eI := fun a => (L.leg (me a)).dst.isCI
      dep := fun a => (L.leg a.1).dep
      arr := fun a => (L.leg (me a)).arr
      city := fun a => (h.role a.1).pay.bind fun ℓ => (L.leg ℓ).landCity
      nxt := nx
      start := fun k => ⟨L.start k, by simp [IsStart, h.start_ci k]⟩
      ea := fun a => (h.role a.1).ea
      xb := fun a => (h.role a.1).xb }
  have hnxt : ∀ a b, Q.nxt a = some b ↔ L.succ (me a) = some b.1 := hnx
  have hcity : ∀ a x, Q.city a = some x → ∃ ℓ, (h.role a.1).pay = some ℓ ∧
      (L.leg ℓ).dst = .city x := fun a x hx => by
    obtain ⟨ℓ, hℓ, hx'⟩ := Option.bind_eq_some_iff.mp hx
    exact ⟨ℓ, hℓ, Leg.landCity_eq_some.mp hx'⟩
  have hOK : Q.OK N M := by
    refine ⟨fun a b hab => ?_, fun a b hab => ?_, fun a ha => ?_, fun b => ?_, fun k k' hk => ?_,
      fun k => ?_, fun a x hx => ?_, fun a ha => ?_, fun a => hM _, fun π => ?_⟩
    · exact congrArg Loc.isCI (h.succ_ok _ _ ((hnxt a b).mp hab)).1.symm
    · exact (h.succ_ok _ _ ((hnxt a b).mp hab)).2
    ·
      have hnone : L.succ (me a) = none := by
        cases hs : L.succ (me a) with
        | none => rfl
        | some j =>
          have hj : L.IsStart j := by
            unfold IsStart
            rw [← (h.succ_ok _ _ hs).1]
            exact hme_end a
          have : Q.nxt a = some ⟨j, hj⟩ := (hnxt a ⟨j, hj⟩).mpr hs
          rw [ha] at this
          cases this
      show (L.leg (me a)).dst.isCI = false
      rw [h.sink _ hnone]
      rfl
    ·
      constructor
      · intro hb
        have hnone : L.succ.symm b.1 = none := by
          cases hs : L.succ.symm b.1 with
          | none => rfl
          | some i =>
            have hi := L.succ.eq_some_iff.mp hs
            have hiend : L.IsEnd i := by
              unfold IsEnd
              rw [(h.succ_ok _ _ hi).1]
              exact b.2
            obtain ⟨s, hs'⟩ := h.exists_mate_symm hiend
            have hsI := (h.mate_isStart hs').1
            have hmes : me ⟨s, hsI⟩ = i := Option.some.inj ((hme ⟨s, hsI⟩).symm.trans hs')
            have : Q.nxt ⟨s, hsI⟩ = some b := (hnxt _ b).mpr (by rw [hmes]; exact hi)
            rw [← Q.nxt.eq_some_iff, hb] at this
            cases this
        obtain ⟨k, hk⟩ := (h.source b.1).mp hnone
        exact ⟨k, Subtype.ext hk⟩
      · rintro ⟨k, rfl⟩
        rw [Option.eq_none_iff_forall_ne_some]
        intro a ha
        have := (hnxt a _).mp (Q.nxt.eq_some_iff.mp ha)
        have hsrc := (h.source (L.start k)).mpr ⟨k, rfl⟩
        rw [← L.succ.eq_some_iff, hsrc] at this
        cases this
    · exact h.start_inj (congrArg Subtype.val hk)
    · show (L.leg (L.start k)).src.isCI = true
      rw [h.start_ci k]
      rfl
    · -- A pair with a city can be flown through it.
      obtain ⟨ℓ, hℓ, hx'⟩ := hcity a x hx
      obtain ⟨y, hy, hb⟩ := h.pair_flown hT hAl hN a.2 (hme a) hℓ
      obtain rfl : y = x := Loc.city.inj (hy.symm.trans hx')
      exact hb
    ·
      have hpay : (h.role a.1).pay = none := by
        cases hpa : (h.role a.1).pay with
        | none => rfl
        | some ℓ =>
          obtain ⟨y, hy, -⟩ := h.pair_flown hT hAl hN a.2 (hme a) hpa
          have hc : Q.city a = some y := by
            show (h.role a.1).pay.bind _ = some y
            rw [hpa]
            exact Leg.landCity_eq_some.mpr hy
          rw [ha] at hc
          cases hc
      obtain ⟨h₁, h₂⟩ := h.pair_idle hT (hme a) hpay
      exact ⟨congrArg Loc.isCI h₁, h₂⟩
    ·
      obtain ⟨a, b, ea, eb, ℓa, ℓb, x, hsa, hsb, hma, hmb, hea, hxb, hpa, hpb, hxa, hxb', hci,
        hcg, hlink⟩ := h.exists_pax_pair hT hAl hN π
      have hmea : me ⟨a, hsa⟩ = ea := Option.some.inj ((hme ⟨a, hsa⟩).symm.trans hma)
      have hmeb : me ⟨b, hsb⟩ = eb := Option.some.inj ((hme ⟨b, hsb⟩).symm.trans hmb)
      refine ⟨⟨a, hsa⟩, ⟨b, hsb⟩, x, hea, hxb, ?_, ?_, ?_, ?_, fun hne => ?_⟩
      · show (h.role a).pay.bind _ = some x
        rw [hpa]
        exact Leg.landCity_eq_some.mpr hxa
      · show (h.role b).pay.bind _ = some x
        rw [hpb]
        exact Leg.landCity_eq_some.mpr hxb'
      · show (L.leg a).src.isCI = true
        rw [hci]
        rfl
      · show (L.leg (me ⟨b, hsb⟩)).dst.isCI = false
        rw [hmeb, hcg]
        rfl
      · obtain ⟨h₁, h₂, h₃⟩ := hlink fun hab => hne (Subtype.ext hab)
        refine ⟨?_, ?_, ?_⟩
        · show (L.leg (me ⟨a, hsa⟩)).dst.isCI = true
          rw [hmea, h₁]
          rfl
        · show (L.leg b).src.isCI = false
          rw [h₂]
          rfl
        · show (L.leg a).dep + N.d x + N.dbar x ≤ (L.leg (me ⟨b, hsb⟩)).arr
          rw [hmeb]
          exact h₃
  obtain ⟨S, hS, hsize, hcost, htmpl⟩ := hOK.exists_sched hp hpt
  refine ⟨S, hS, hsize, fun c => (hcost c).trans ?_, htmpl⟩
  -- The cities of the pairs are paid by distinct legs.
  have hterm : ∀ a : {s // L.IsStart s}, (Q.city a).elim 0 c =
      ((h.role a.1).pay).elim 0 fun ℓ => landCost c (L.leg ℓ) := fun a => by
    show ((h.role a.1).pay.bind fun ℓ => (L.leg ℓ).landCity).elim 0 c = _
    cases (h.role a.1).pay with
    | none => rfl
    | some ℓ => exact (landCost_eq_landCity c (L.leg ℓ)).symm
  rw [Finset.sum_congr rfl fun a _ => hterm a]
  exact sum_elim_le_sum (fun a : {s // L.IsStart s} => (h.role a.1).pay)
    (fun a b ℓ ha hb => Subtype.ext (h.pay_inj hT hN a.2 b.2 ha hb)) _

end LegSys

theorem Feasible.pos_of_pos {N : Network n} {P : Plan n t p} (hP : Feasible N P) (ht : 0 < t) :
    0 < p := by
  by_contra hp0
  obtain rfl : p = 0 := by omega
  obtain ⟨route, hperm, -, hfin⟩ := hP.pax ⟨0, ht⟩
  have hnil : paxLegs P ⟨0, ht⟩ = [] := by simp [paxLegs, allLegs]
  rw [hnil] at hperm
  rw [hperm.eq_nil] at hfin
  cases hfin

/-- Every feasible plan gives a valid scheduled configuration with `2t − p` landings, closed
form at most its makespan, and landings among its central landings. -/
theorem schedulableDomination_aligned {N : Network n} (hpt : p ≤ t) (hT : N.ATriHub2)
    (hAl : N.Aligned) {P : Plan n t p} (hP : Feasible N P) :
    ∃ S : Sched n p, S.Valid ∧ S.size = 2 * t - p ∧ S.landings ≤ planLandings P ∧
      (∀ c : Fin n → ℕ, S.cost c ≤ planCost c P) ∧ S.tmpl N.d N.dbar ≤ planMakespan P := by
  rcases Nat.eq_zero_or_pos t with ht | ht
  · subst ht
    obtain rfl : p = 0 := by omega
    obtain ⟨h₁, h₂, -, h₄⟩ := Sched.empty_spec (n := n) (fun _ => 0) N.d N.dbar
    exact ⟨Sched.empty, h₁, h₂, by simp [Sched.landings],
      fun c => by rw [(Sched.empty_spec c N.d N.dbar).2.2.1]; exact Nat.zero_le _, by omega⟩
  have hp : 0 < p := hP.pos_of_pos ht
  -- A normal leg system on the legs of the plan.
  obtain ⟨L, hOK, hleg⟩ := hP.exists_legSys
  obtain ⟨L', hOK', hNorm, hleg', -, -⟩ := hOK.exists_normal
  have hL : L'.leg = planLeg P := hleg'.trans hleg
  have hM : ∀ a, (L'.leg a).arr ≤ planMakespan P := fun a => by
    rw [hL]
    exact (arr_le_endTime (P a.1) .ci 0 (hP.planes a.1).route
      (fun m hm => ((hP.planes a.1).flies m hm).dep_le_arr) _ (planLeg_mem a)).trans
      (endTime_le_planMakespan P a.1)
  obtain ⟨S, hS, hsize, hcost, htmpl⟩ := hOK'.exists_sched hNorm hT hAl hM hp hpt
  have hcost' : ∀ c : Fin n → ℕ, S.cost c ≤ planCost c P := fun c => by
    have := hcost c
    rwa [hL, sum_landCost_planLeg] at this
  exact ⟨S, hS, hsize, le_planLandings_iff_forall_cost_le.mpr fun c => by
    rw [← S.cost_eq_cost_landings]
    exact hcost' c, hcost', htmpl⟩

/-! ### Corollaries for aligned instances -/

theorem schedDominated_of_aligned {N : Network n} (hT : N.ATriHub2) (hAl : N.Aligned)
    (hpt : p ≤ t) : SchedDominated N t p :=
  fun _ hP => schedulableDomination_aligned hpt hT hAl hP

/-- Every feasible plan is dominated by the template of a scheduled configuration. -/
theorem schedulableDomination_template_aligned {N : Network n} (hT : N.ATriHub2)
    (hAl : N.Aligned) (hpt : p ≤ t) {P : Plan n t p} (hP : Feasible N P) :
    ∃ S : Sched n p, S.Valid ∧ S.size = 2 * t - p ∧ S.landings ≤ planLandings P ∧
      (∀ c : Fin n → ℕ, S.cost c ≤ planCost c P) ∧
      Feasible N (S.tmplPlan (t := t) N.d N.dbar) ∧
      planLandings (S.tmplPlan (t := t) N.d N.dbar) = S.landings ∧
      (∀ c : Fin n → ℕ, planCost c (S.tmplPlan (t := t) N.d N.dbar) = S.cost c) ∧
      planMakespan (S.tmplPlan (t := t) N.d N.dbar) ≤ planMakespan P :=
  (schedDominated_of_aligned hT hAl hpt).template hP

/-- Every feasible plan gives a role configuration with `2t − p` landings and role loads at most
its makespan. -/
theorem Feasible.exists_roleConfig_aligned {N : Network n} (hT : N.ATriHub2) (hAl : N.Aligned)
    {P : Plan n t p} (hP : Feasible N P) (hpt : p ≤ t) :
    ∃ cfg : RoleConfig n p, size cfg.groups = 2 * t - p ∧
      landings cfg.groups ≤ planLandings P ∧
      (∀ c : Fin n → ℕ, totalCost c cfg.groups ≤ planCost c P) ∧
      ∀ k, cfg.roleLoad N k ≤ planMakespan P :=
  (schedDominated_of_aligned hT hAl hpt).exists_roleConfig hP

theorem minimal_achievable_iff_schedPoints_aligned {N : Network n} (hT : N.ATriHub2)
    (hAl : N.Aligned) (c : Fin n → ℕ) (hpt : p ≤ t) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable N c t p) x ↔ Minimal (· ∈ schedPoints N c t p) x :=
  (schedDominated_of_aligned hT hAl hpt).minimal_achievable_iff_schedPoints c x

theorem isParetoFront_achievable_iff_schedPoints_aligned {N : Network n} (hT : N.ATriHub2)
    (hAl : N.Aligned) (c : Fin n → ℕ) (hpt : p ≤ t) (F : List (ℕ × ℕ)) :
    IsParetoFront (achievable N c t p) F ↔ IsParetoFront (schedPoints N c t p) F :=
  (schedDominated_of_aligned hT hAl hpt).isParetoFront_achievable_iff_schedPoints c F

theorem minimal_achievable_iff_configPoints_aligned {N : Network n} (hT : N.ATriHub2)
    (hAl : N.Aligned) (c : Fin n → ℕ) (hpt : p ≤ t) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable N c t p) x ↔ Minimal (· ∈ configPoints N c t p) x :=
  (schedDominated_of_aligned hT hAl hpt).minimal_achievable_iff_configPoints c x

/-- Two networks with the same hub durations, both satisfying (T), have the same front. -/
theorem minimal_achievable_congr_aligned {N N' : Network n} (hd : N'.d = N.d)
    (hdb : N'.dbar = N.dbar) (hT : N.ATriHub2) (hT' : N'.ATriHub2) (hAl : N.Aligned)
    (c : Fin n → ℕ) (hpt : p ≤ t) (x : ℕ × ℕ) :
    Minimal (· ∈ achievable N c t p) x ↔ Minimal (· ∈ achievable N' c t p) x := by
  have hAl' : N'.Aligned := fun a b => by
    rw [hd, hdb]
    exact hAl a b
  have hS : schedPoints N' c t p = schedPoints N c t p := by
    unfold schedPoints
    rw [hd, hdb]
  rw [minimal_achievable_iff_schedPoints_aligned hT hAl c hpt,
    minimal_achievable_iff_schedPoints_aligned hT' hAl' c hpt, hS]

/-- One scheduled configuration dominates a plan for every cost and every max-type objective. -/
theorem schedulableDomination_family_aligned {N : Network n} (hT : N.ATriHub2)
    (hAl : N.Aligned) (hpt : p ≤ t) {P : Plan n t p} (hP : Feasible N P) :
    ∃ S : Sched n p, S.Valid ∧ S.size = 2 * t - p ∧ S.tmpl N.d N.dbar ≤ planMakespan P ∧
      (∀ c : Fin n → ℕ, S.cost c ≤ planCost c P) ∧
      (∀ i : Fin n, S.landings.count i ≤ (planLandings P).count i) ∧
      (∀ i ∈ S.landings, i ∈ planLandings P) ∧
      (∀ w : Fin n → ℕ, (S.landings.map w).sup ≤ ((planLandings P).map w).sup) ∧
      Feasible N (S.tmplPlan (t := t) N.d N.dbar) ∧
      planLandings (S.tmplPlan (t := t) N.d N.dbar) = S.landings ∧
      planMakespan (S.tmplPlan (t := t) N.d N.dbar) = S.tmpl N.d N.dbar :=
  (schedDominated_of_aligned hT hAl hpt).family hP

end ZenoFront
