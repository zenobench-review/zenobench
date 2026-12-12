/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Threads.ConfigPlan
public import ZenoFront.Mathlib.PartialInj
public import ZenoFront.Scheduled.Template

/-!
# The passengers of a thread configuration

A valid thread configuration with a timetable is flown by a feasible plan with `p + r`
passengers.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n p r t : ℕ}

/-! ### Lists of legs -/

theorem coe_flatMap_eq_sum_map {α β : Type*} (l : List α) (f : α → List β) :
    ((l.flatMap f : List β) : Multiset β) = (l.map fun x => (f x : Multiset β)).sum := by
  induction l with
  | nil => rfl
  | cons a l ih => rw [List.flatMap_cons, ← Multiset.coe_add, ih, List.map_cons, List.sum_cons]

/-- Lists of legs that follow one another concatenate to a route. -/
theorem isRoute_flatMap_of_isChain {α : Type*} (g : α → List (Leg n t)) (sl el : α → Loc n)
    (st et : α → ℕ) (hg : ∀ σ, IsRoute (sl σ) (st σ) (g σ) ∧ finalLoc (sl σ) (g σ) = el σ ∧
      endTime (st σ) (g σ) ≤ et σ) : ∀ (W : List α) (σ₀ : α),
    (σ₀ :: W).IsChain (fun σ σ' => el σ = sl σ' ∧ et σ ≤ st σ') →
    IsRoute (sl σ₀) (st σ₀) ((σ₀ :: W).flatMap g) ∧
      ∃ z, (σ₀ :: W).getLast? = some z ∧ finalLoc (sl σ₀) ((σ₀ :: W).flatMap g) = el z
  | [], σ₀, _ => by
    simpa using ⟨(hg σ₀).1, (hg σ₀).2.1⟩
  | σ₁ :: W, σ₀, h => by
    obtain ⟨⟨hloc, htime⟩, h'⟩ := List.isChain_cons_cons.mp h
    obtain ⟨ih₁, z, hz, ih₂⟩ := isRoute_flatMap_of_isChain g sl el st et hg W σ₁ h'
    rw [List.flatMap_cons, isRoute_append, finalLoc_append, (hg σ₀).2.1, hloc]
    exact ⟨⟨(hg σ₀).1, ih₁.mono (((hg σ₀).2.2).trans htime)⟩, z,
      by rwa [List.getLast?_cons_cons], ih₂⟩

theorem filter_hopLegs (N : Network n) (z : Fin n) (a b : Loc n) (τ : ℕ) (π' : Option (Fin t))
    (π : Fin t) : (hopLegs N z a b τ π').filter (fun ℓ => decide (ℓ.pax = some π)) =
      if π' = some π then hopLegs N z a b τ π' else [] := by
  split_ifs with h
  · exact List.filter_eq_self.mpr fun ℓ hℓ => by simp [pax_of_mem_hopLegs N z a b τ π' hℓ, h]
  · exact List.filter_eq_nil_iff.mpr fun ℓ hℓ => by simp [pax_of_mem_hopLegs N z a b τ π' hℓ, h]

namespace ThreadConfig

variable (K : ThreadConfig n p r)

/-! ### The ways of a plane -/

/-- Start of the `j`-th way of plane `k`: `C_I` or the destination of its `j`-th flight. -/
def wayFrom (k : Fin p) : ℕ → Loc n
  | 0 => .ci
  | j + 1 =>
    match (K.block k)[j]? with
    | some f => K.dest f
    | none => .ci

/-- Start time of the `j`-th way: `0` or the arrival of its `j`-th flight. -/
def wayStart (N : Network n) (dep : Fin r × ℕ → ℕ) (k : Fin p) : ℕ → ℕ
  | 0 => 0
  | j + 1 =>
    match (K.block k)[j]? with
    | some f => dep f + K.len N f
    | none => 0

/-- End of the `j`-th way: the origin of the next flight, or `C_G`. -/
def wayTo (k : Fin p) (j : ℕ) : Loc n :=
  match (K.block k)[j]? with
  | some f => K.orig f
  | none => .cg

/-- Deadline of the `j`-th way: the departure of the next flight. -/
def wayDue (N : Network n) (dep : Fin r × ℕ → ℕ) (k : Fin p) (j : ℕ) : ℕ :=
  match (K.block k)[j]? with
  | some f => dep f
  | none => K.wayStart N dep k j + N.hop (K.via k j) (K.wayFrom k j) .cg

def wayLegs (N : Network n) (dep : Fin r × ℕ → ℕ) (k : Fin p) (lab : ℕ → Option (Fin t))
    (j : ℕ) : List (Leg n t) :=
  hopLegs N (K.via k j) (K.wayFrom k j) (K.wayTo k j) (K.wayStart N dep k j) (lab j)

variable {K} {N : Network n} {dep : Fin r × ℕ → ℕ} (k : Fin p) (lab : ℕ → Option (Fin t))

/-- The legs of a plane from its `j`-th way on. -/
theorem blockLegs_drop (j : ℕ) :
    K.blockLegs N dep k lab (K.wayFrom k j) (K.wayStart N dep k j) j ((K.block k).drop j) =
      K.wayLegs N dep k lab j ++
        match (K.block k)[j]? with
        | some f => ⟨K.orig f, K.dest f, dep f, dep f + K.len N f, none⟩ ::
            K.blockLegs N dep k lab (K.wayFrom k (j + 1)) (K.wayStart N dep k (j + 1)) (j + 1)
              ((K.block k).drop (j + 1))
        | none => [] := by
  cases h : (K.block k)[j]? with
  | none =>
    rw [List.drop_eq_nil_of_le (List.getElem?_eq_none_iff.mp h)]
    simp [blockLegs, wayLegs, wayTo, h]
  | some f =>
    obtain ⟨hj, rfl⟩ := List.getElem?_eq_some_iff.mp h
    rw [← List.getElem_cons_drop hj]
    simp [blockLegs, wayLegs, wayTo, wayFrom, wayStart, h]

/-- The legs carrying `π` from the `j`-th way on are the ways with that passenger. -/
theorem filter_blockLegs_drop (π : Fin t) : ∀ (m j : ℕ), (K.block k).length - j = m →
    j ≤ (K.block k).length →
    (K.blockLegs N dep k lab (K.wayFrom k j) (K.wayStart N dep k j) j
      ((K.block k).drop j)).filter (fun ℓ => decide (ℓ.pax = some π)) =
      (List.range' j (m + 1)).flatMap fun i =>
        if lab i = some π then K.wayLegs N dep k lab i else []
  | 0, j, hm, hj => by
    have h : (K.block k)[j]? = none := List.getElem?_eq_none (by omega)
    rw [blockLegs_drop, h]
    simp [wayLegs, filter_hopLegs]
  | m + 1, j, hm, hj => by
    have hlt : j < (K.block k).length := by omega
    have h : (K.block k)[j]? = some (K.block k)[j] := List.getElem?_eq_getElem hlt
    rw [blockLegs_drop, h, List.range'_succ, List.flatMap_cons, List.filter_append,
      List.filter_cons_of_neg (by simp),
      filter_blockLegs_drop π m (j + 1) (by omega) (by omega)]
    simp [wayLegs, filter_hopLegs]

theorem IsTimetable.blockOK_drop (hdep : K.IsTimetable N dep) : ∀ j : ℕ,
    K.BlockOK N dep k (K.wayFrom k j) (K.wayStart N dep k j) j ((K.block k).drop j)
  | 0 => hdep.block k
  | j + 1 => by
    have ih := hdep.blockOK_drop j
    cases h : (K.block k)[j]? with
    | none =>
      rw [List.drop_eq_nil_of_le (by have := List.getElem?_eq_none_iff.mp h; omega)]
      trivial
    | some f =>
      obtain ⟨hj, rfl⟩ := List.getElem?_eq_some_iff.mp h
      rw [← List.getElem_cons_drop hj] at ih
      simpa [wayFrom, wayStart, h] using ih.2

/-- Every way is over when its next flight leaves. -/
theorem IsTimetable.wayStart_add_hop_le (hdep : K.IsTimetable N dep) (j : ℕ) :
    K.wayStart N dep k j + N.hop (K.via k j) (K.wayFrom k j) (K.wayTo k j) ≤
      K.wayDue N dep k j := by
  have ih := hdep.blockOK_drop k j
  cases h : (K.block k)[j]? with
  | none => simp [wayTo, wayDue, h]
  | some f =>
    obtain ⟨hj, rfl⟩ := List.getElem?_eq_some_iff.mp h
    rw [← List.getElem_cons_drop hj] at ih
    simpa [wayTo, wayDue, h] using ih.1

/-! ### The passengers -/

variable (K) in
/-- The ways of the planes: a plane and the number of flights it has flown. -/
abbrev Seg := (k : Fin p) × Fin ((K.block k).length + 1)

theorem Seg.ext' {σ σ' : K.Seg} (h₁ : σ.1 = σ'.1) (h₂ : σ.2.val = σ'.2.val) : σ = σ' := by
  obtain ⟨k, j⟩ := σ
  obtain ⟨k', j'⟩ := σ'
  dsimp only at h₁ h₂
  subst h₁
  exact congrArg _ (Fin.ext h₂)

namespace Valid

variable (hK : K.Valid)

/-- Next way of a passenger: left at the origin of `(κ, i + 1)`, it boards the plane of `(κ, i)`. -/
noncomputable def next : K.Seg ≃. K.Seg :=
  pequivOfRel (fun σ σ' => ∃ (κ : Fin r) (i j' : ℕ), (K.block σ.1)[σ.2.val]? = some (κ, i + 1) ∧
      σ'.2.val = j' + 1 ∧ (K.block σ'.1)[j']? = some (κ, i))
    (fun σ σ₁ σ₂ ⟨κ, i, j₁, h, h₁, h₁'⟩ ⟨κ', i', j₂, h', h₂, h₂'⟩ => by
      obtain ⟨rfl, hi⟩ := Prod.mk.inj (Option.some.inj (h.symm.trans h'))
      obtain rfl : i = i' := by omega
      obtain ⟨hk, hj⟩ := hK.getElem?_inj h₁' h₂'
      exact Seg.ext' hk (by omega))
    (fun σ₁ σ₂ σ ⟨κ, i, j, h₁, hj, h⟩ ⟨κ', i', j', h₂, hj', h'⟩ => by
      obtain rfl : j = j' := by omega
      obtain ⟨rfl, rfl⟩ := Prod.mk.inj (Option.some.inj (h.symm.trans h'))
      obtain ⟨hk, hj⟩ := hK.getElem?_inj h₁ h₂
      exact Seg.ext' hk hj)

theorem next_eq_some {σ σ' : K.Seg} : hK.next σ = some σ' ↔
    ∃ (κ : Fin r) (i j' : ℕ), (K.block σ.1)[σ.2.val]? = some (κ, i + 1) ∧
      σ'.2.val = j' + 1 ∧ (K.block σ'.1)[j']? = some (κ, i) :=
  pequivOfRel_eq_some

/-- The way after the last flight of a route. -/
noncomputable def lastSeg (κ : Fin r) : K.Seg :=
  have h := hK.exists_getElem? (K.mem_flights.mpr (le_refl (K.route κ).length) :
    (κ, (K.route κ).length) ∈ K.flights)
  ⟨h.choose, ⟨h.choose_spec.choose + 1, by
    have := (List.getElem?_eq_some_iff.mp h.choose_spec.choose_spec).1
    omega⟩⟩

theorem lastSeg_spec (κ : Fin r) : ∃ j, (hK.lastSeg κ).2.val = j + 1 ∧
    (K.block (hK.lastSeg κ).1)[j]? = some (κ, (K.route κ).length) :=
  ⟨_, rfl, (hK.exists_getElem? (K.mem_flights.mpr (le_refl (K.route κ).length) :
    (κ, (K.route κ).length) ∈ K.flights)).choose_spec.choose_spec⟩

/-- First way of a passenger: a plane's first way, or the way after a route's last flight. -/
noncomputable def srcSeg : Fin (p + r) → K.Seg :=
  Fin.addCases (fun k => ⟨k, 0⟩) hK.lastSeg

@[simp] theorem srcSeg_castAdd (k : Fin p) : hK.srcSeg (Fin.castAdd r k) = ⟨k, 0⟩ :=
  Fin.addCases_left _

@[simp] theorem srcSeg_natAdd (κ : Fin r) : hK.srcSeg (Fin.natAdd p κ) = hK.lastSeg κ :=
  Fin.addCases_right _

theorem srcSeg_injective : Function.Injective hK.srcSeg := by
  intro π π' h
  induction π using Fin.addCases with
  | left k =>
    induction π' using Fin.addCases with
    | left k' =>
      rw [srcSeg_castAdd, srcSeg_castAdd] at h
      have := congrArg Sigma.fst h
      dsimp only at this
      rw [this]
    | right κ' =>
      rw [srcSeg_castAdd, srcSeg_natAdd] at h
      obtain ⟨j, hj, -⟩ := hK.lastSeg_spec κ'
      rw [← h] at hj
      simp at hj
  | right κ =>
    induction π' using Fin.addCases with
    | left k' =>
      rw [srcSeg_castAdd, srcSeg_natAdd] at h
      obtain ⟨j, hj, -⟩ := hK.lastSeg_spec κ
      rw [h] at hj
      simp at hj
    | right κ' =>
      rw [srcSeg_natAdd, srcSeg_natAdd] at h
      obtain ⟨j, hj, hf⟩ := hK.lastSeg_spec κ
      obtain ⟨j', hj', hf'⟩ := hK.lastSeg_spec κ'
      rw [h] at hj hf
      obtain rfl : j = j' := by omega
      rw [(Prod.mk.inj (Option.some.inj (hf.symm.trans hf'))).1]

theorem next_symm_srcSeg (π : Fin (p + r)) : hK.next.symm (hK.srcSeg π) = none := by
  induction π using Fin.addCases with
  | left k =>
    rw [srcSeg_castAdd, next, pequivOfRel_symm_eq_none]
    rintro σ ⟨κ, i, j', -, hj', -⟩
    simp at hj'
  | right κ' =>
    rw [srcSeg_natAdd, next, pequivOfRel_symm_eq_none]
    rintro σ ⟨κ, i, j', h, hj', h'⟩
    obtain ⟨j, hj, hf⟩ := hK.lastSeg_spec κ'
    obtain rfl : j = j' := by omega
    obtain ⟨rfl, rfl⟩ := Prod.mk.inj (Option.some.inj (hf.symm.trans h'))
    have := K.mem_flights.mp (hK.mem_flights_of_getElem? h)
    simp at this

theorem wayFrom_srcSeg (π : Fin (p + r)) :
    K.wayFrom (hK.srcSeg π).1 (hK.srcSeg π).2.val = .ci := by
  induction π using Fin.addCases with
  | left k =>
    rw [srcSeg_castAdd]
    rfl
  | right κ =>
    rw [srcSeg_natAdd]
    obtain ⟨j, hj, hf⟩ := hK.lastSeg_spec κ
    rw [hj, wayFrom, hf]
    exact K.dest_eq_ci (le_refl _)

open Classical in
/-- The passenger whose track passes through a way, if any. -/
noncomputable def paxOf (σ : K.Seg) : Option (Fin (p + r)) :=
  if h : ∃ π, Reach hK.next (hK.srcSeg π) σ then some h.choose else none

theorem paxOf_eq_some {σ : K.Seg} {π : Fin (p + r)} :
    hK.paxOf σ = some π ↔ Reach hK.next (hK.srcSeg π) σ := by
  unfold paxOf
  constructor
  · intro h
    split_ifs at h with h'
    obtain rfl := Option.some.inj h
    exact h'.choose_spec
  · intro h
    have h' : ∃ π, Reach hK.next (hK.srcSeg π) σ := ⟨π, h⟩
    simp only [h', ↓reduceDIte]
    congr 1
    apply hK.srcSeg_injective
    rcases Reach.total_left h'.choose_spec h with h'' | h''
    · exact h''.eq_of_source (hK.next_symm_srcSeg π)
    · exact (h''.eq_of_source (hK.next_symm_srcSeg _)).symm

noncomputable def paxAt (k : Fin p) (j : ℕ) : Option (Fin (p + r)) :=
  if h : j < (K.block k).length + 1 then hK.paxOf ⟨k, ⟨j, h⟩⟩ else none

theorem paxAt_val (σ : K.Seg) : hK.paxAt σ.1 σ.2.val = hK.paxOf σ := by
  simp [paxAt, σ.2.isLt]

variable (N dep) in
noncomputable def segLegs (σ : K.Seg) : List (Leg n (p + r)) :=
  K.wayLegs N dep σ.1 (hK.paxAt σ.1) σ.2.val

/-- The passenger of a way goes on where the way ends, after it is over. -/
theorem wayTo_eq_of_next (hdep : K.IsTimetable N dep) {σ σ' : K.Seg}
    (h : hK.next σ = some σ') : K.wayTo σ.1 σ.2.val = K.wayFrom σ'.1 σ'.2.val ∧
      K.wayDue N dep σ.1 σ.2.val ≤ K.wayStart N dep σ'.1 σ'.2.val := by
  obtain ⟨κ, i, j', hf, hj', hf'⟩ := hK.next_eq_some.mp h
  have hi := K.mem_flights.mp (hK.mem_flights_of_getElem? hf)
  rw [hj']
  simp only [wayTo, wayDue, wayFrom, wayStart, hf, hf', orig_succ, true_and]
  exact hdep.thread κ i hi

theorem wayTo_eq_cg_of_next_eq_none {σ : K.Seg} (h : hK.next σ = none) :
    K.wayTo σ.1 σ.2.val = .cg := by
  unfold wayTo
  cases hf : (K.block σ.1)[σ.2.val]? with
  | none => rfl
  | some f =>
    obtain ⟨κ, i⟩ := f
    cases i with
    | zero => rfl
    | succ i =>
      exfalso
      have hi := K.mem_flights.mp (hK.mem_flights_of_getElem? hf)
      obtain ⟨k', j', hf'⟩ := hK.exists_getElem? (f := (κ, i)) (K.mem_flights.mpr (by
        dsimp only at hi ⊢
        omega))
      have hj' := (List.getElem?_eq_some_iff.mp hf').1
      rw [next, pequivOfRel_eq_none] at h
      exact h ⟨k', ⟨j' + 1, by omega⟩⟩ ⟨κ, i, j', hf, rfl, hf'⟩

/-- Every passenger rides a route from `C_I` to `C_G`. -/
theorem pax_plan (hdep : K.IsTimetable N dep) (π : Fin (p + r)) :
    ∃ route : List (Leg n (p + r)), route.Perm (paxLegs (K.plan N dep hK.paxAt) π) ∧
      IsRoute .ci 0 route ∧ finalLoc .ci route = .cg := by
  classical
  have hsrc := onTrack_of_source (hK.next_symm_srcSeg π)
  obtain ⟨σ₀, W', hWeq⟩ := List.exists_cons_of_ne_nil (walk_ne_nil hsrc)
  obtain rfl : σ₀ = hK.srcSeg π := by
    have := walk_head? hsrc
    rw [hWeq] at this
    exact Option.some.inj this
  have hchain := walk_isChain hsrc
  rw [hWeq] at hchain
  obtain ⟨hroute, z, hz, hfin⟩ := isRoute_flatMap_of_isChain (hK.segLegs N dep)
    (fun σ => K.wayFrom σ.1 σ.2.val) (fun σ => K.wayTo σ.1 σ.2.val)
    (fun σ => K.wayStart N dep σ.1 σ.2.val) (fun σ => K.wayDue N dep σ.1 σ.2.val)
    (fun σ => ⟨isRoute_hopLegs .., finalLoc_hopLegs .., by
      rw [segLegs, wayLegs, endTime_hopLegs]
      exact hdep.wayStart_add_hop_le σ.1 σ.2.val⟩) W' (hK.srcSeg π)
    (hchain.imp fun _ _ h => hK.wayTo_eq_of_next hdep h)
  obtain ⟨z', hz', hnone⟩ := walk_getLast? hsrc
  rw [hWeq, hz] at hz'
  obtain rfl := Option.some.inj hz'
  rw [hK.wayFrom_srcSeg] at hroute hfin
  refine ⟨(walk hK.next (hK.srcSeg π)).flatMap (hK.segLegs N dep), ?_,
    by rw [hWeq]; exact hroute.mono (Nat.zero_le _), by
      rw [hWeq, hfin]
      exact hK.wayTo_eq_cg_of_next_eq_none hnone⟩
  -- The legs that carry `π`, plane by plane, are the ways of its track.
  rw [← Multiset.coe_eq_coe]
  have hplane : ∀ k : Fin p, ((K.plan N dep hK.paxAt k).filter fun ℓ => decide (ℓ.pax = some π)) =
      (List.finRange ((K.block k).length + 1)).flatMap fun j =>
        if hK.paxOf ⟨k, j⟩ = some π then hK.segLegs N dep ⟨k, j⟩ else [] := by
    intro k
    have := filter_blockLegs_drop (K := K) (N := N) (dep := dep) k (hK.paxAt k) π
      (K.block k).length 0 (by simp) (by simp)
    rw [List.drop_zero] at this
    change (K.blockLegs N dep k (hK.paxAt k) .ci 0 0 (K.block k)).filter _ = _ at this
    rw [plan, this, ← List.range_eq_range', ← List.map_coe_finRange_eq_range, List.flatMap_map]
    refine List.flatMap_congr fun j _ => ?_
    rw [hK.paxAt_val ⟨k, j⟩, segLegs]
  rw [paxLegs, allLegs, List.filter_flatMap, coe_flatMap_finRange]
  simp only [hplane, coe_flatMap_finRange]
  have hmem : ∀ σ : K.Seg, σ ∈ (walk hK.next (hK.srcSeg π)).toFinset ↔ hK.paxOf σ = some π :=
    fun σ => by rw [List.mem_toFinset, mem_walk hsrc, hK.paxOf_eq_some]
  calc ((walk hK.next (hK.srcSeg π)).flatMap (hK.segLegs N dep) : Multiset (Leg n (p + r)))
      = ∑ σ ∈ (walk hK.next (hK.srcSeg π)).toFinset,
          (hK.segLegs N dep σ : Multiset (Leg n (p + r))) := by
        rw [coe_flatMap_eq_sum_map, List.sum_toFinset _ (walk_nodup hsrc)]
    _ = ∑ σ : K.Seg, if hK.paxOf σ = some π then
          (hK.segLegs N dep σ : Multiset (Leg n (p + r))) else 0 := by
        rw [← Finset.sum_filter]
        exact Finset.sum_congr (Finset.ext fun σ => by simp [hmem]) fun _ _ => rfl
    _ = _ := by
        rw [Fintype.sum_sigma]
        refine Finset.sum_congr rfl fun k _ => Finset.sum_congr rfl fun j _ => ?_
        split_ifs <;> rfl

end Valid

/-- A valid configuration with a timetable is flown by a feasible plan with `p + r` passengers. -/
theorem exists_plan (hK : K.Valid) (hdep : K.IsTimetable N dep) :
    ∃ P : Plan n (p + r) p, Feasible N P ∧ planLandings P = K.landings ∧
      planMakespan P = K.arrival N dep :=
  ⟨K.plan N dep hK.paxAt, ⟨hK.planeFeasible_plan hK.paxAt hdep, hK.pax_plan hdep⟩,
    hK.planLandings_plan hK.paxAt, planMakespan_plan hK.paxAt⟩

end ThreadConfig

end ZenoFront
