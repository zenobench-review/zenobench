/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Mathlib.PartialInj
public import ZenoFront.Aligned.Aligned
public import ZenoFront.Symmetric.TriCore

/-!
# Leg systems

Legs with the next leg of each plane and of each passenger as partial injections; every feasible
plan gives one.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n t p : ℕ} {ι : Type}

/-- The first leg lands in a central city and the second leaves it no earlier. -/
def Hop (leg : ι → Leg n t) (a b : ι) : Prop :=
  ∃ x, (leg a).dst = .city x ∧ (leg b).src = .city x ∧ (leg a).arr ≤ (leg b).dep

/-- Legs, the next leg of the plane (`succ`) and of the passenger (`cnext`), first legs. -/
structure LegSys (n t p : ℕ) (ι : Type) where
  leg : ι → Leg n t
  succ : ι ≃. ι
  cnext : ι ≃. ι
  first : Fin t → ι
  start : Fin p → ι

namespace LegSys

variable (L : LegSys n t p ι)

/-- The first leg of a passenger, or the next leg of some leg. -/
def InChain (i : ι) : Prop := (∃ π, L.first π = i) ∨ ∃ j, L.cnext j = some i

structure OK (N : Network n) : Prop where
  flies : ∀ i, Flies N (L.leg i)
  succ_ok : ∀ i j, L.succ i = some j →
    (L.leg i).dst = (L.leg j).src ∧ (L.leg i).arr ≤ (L.leg j).dep
  sink : ∀ i, L.succ i = none → (L.leg i).dst = .cg
  source : ∀ j, L.succ.symm j = none ↔ ∃ k, L.start k = j
  start_inj : Function.Injective L.start
  start_ci : ∀ k, (L.leg (L.start k)).src = .ci
  cnext_ok : ∀ i j, L.cnext i = some j → Hop L.leg i j
  first_ci : ∀ π, (L.leg (L.first π)).src = .ci
  first_inj : Function.Injective L.first
  chain_end : ∀ i, L.InChain i → L.cnext i = none → (L.leg i).dst = .cg

end LegSys

/-! ### Routes -/

theorem IsRoute.getElem_succ : ∀ {x : Loc n} {τ : ℕ} {l : List (Leg n t)}, IsRoute x τ l →
    ∀ (i : ℕ) (h : i + 1 < l.length), l[i].dst = l[i + 1].src ∧ l[i].arr ≤ l[i + 1].dep
  | _, _, [], _, _, h => absurd h (by simp)
  | _, _, [_], _, _, h => absurd h (by simp)
  | _, _, _ :: _ :: _, hr, 0, _ => ⟨hr.2.2.1.symm, hr.2.2.2.1⟩
  | _, _, _ :: b :: rest, hr, i + 1, h => by
    have := IsRoute.getElem_succ (l := b :: rest) hr.2.2 i (by simpa using h)
    simpa using this

theorem finalLoc_eq_getLast : ∀ (x : Loc n) (l : List (Leg n t)) (h : l ≠ []),
    finalLoc x l = (l.getLast h).dst
  | _, [], h => absurd rfl h
  | _, [_], _ => rfl
  | _, _ :: b :: rest, _ => by
    rw [finalLoc_cons, List.getLast_cons_cons]
    exact finalLoc_eq_getLast _ (b :: rest) (List.cons_ne_nil _ _)

/-! ### The passengers' chains, on keyed legs -/

section Chains

variable {α : Type}

/-- A route from a city that never leaves `C_I` and ends in `C_G` starts with a chain. -/
theorem chain_of_central (f : α → Leg n t) : ∀ (l : List α) (y : Fin n) (τ : ℕ),
    IsRoute (.city y) τ (l.map f) → finalLoc (.city y) (l.map f) = .cg →
    (∀ a ∈ l, (f a).src ≠ .ci) →
    ∃ a c, (a :: c).Sublist l ∧ (f a).src = .city y ∧ τ ≤ (f a).dep ∧ (a :: c).IsChain (Hop f) ∧
      ∃ z, (a :: c).getLast? = some z ∧ (f z).dst = .cg
  | [], y, τ, _, hfin, _ => by simp at hfin
  | a :: rest, y, τ, hr, hfin, hnci => by
    simp only [List.map_cons, isRoute_cons] at hr
    obtain ⟨hsrc, hdep, hrest⟩ := hr
    have hfin' : finalLoc (f a).dst (rest.map f) = .cg := by simpa using hfin
    cases hdst : (f a).dst with
    | ci =>
      exfalso
      rw [hdst] at hrest hfin'
      cases rest with
      | nil => simp at hfin'
      | cons a' r =>
        simp only [List.map_cons, isRoute_cons] at hrest
        exact hnci a' (by simp) hrest.1
    | cg => exact ⟨a, [], by simp, hsrc, hdep, List.isChain_singleton a, a, rfl, hdst⟩
    | city y' =>
      rw [hdst] at hrest hfin'
      obtain ⟨a', c, hsub, hsrc', hdep', hch, z, hz, hzd⟩ := chain_of_central f rest y' (f a).arr
        hrest hfin' fun m hm => hnci m (List.mem_cons_of_mem _ hm)
      exact ⟨a, a' :: c, hsub.cons_cons a, hsrc, hdep,
        List.isChain_cons_cons.mpr ⟨⟨y', hdst, hsrc', hdep'⟩, hch⟩, z,
        by rwa [List.getLast?_cons_cons], hzd⟩

/-- A route through `C_I` that ends in `C_G` contains a chain from `C_I`. -/
theorem exists_chain_sublist {N : Network n} (f : α → Leg n t) : ∀ (l : List α) (x : Loc n)
    (τ : ℕ), IsRoute x τ (l.map f) → (∀ a ∈ l, Flies N (f a)) → finalLoc x (l.map f) = .cg →
    (∃ a ∈ l, (f a).src = .ci) →
    ∃ a c, (a :: c).Sublist l ∧ (f a).src = .ci ∧ (a :: c).IsChain (Hop f) ∧
      ∃ z, (a :: c).getLast? = some z ∧ (f z).dst = .cg
  | [], _, _, _, _, _, h => by simp at h
  | a :: rest, x, τ, hr, hf, hfin, hci => by
    simp only [List.map_cons, isRoute_cons] at hr
    obtain ⟨-, -, hrest⟩ := hr
    have hfin' : finalLoc (f a).dst (rest.map f) = .cg := by simpa using hfin
    by_cases h' : ∃ a' ∈ rest, (f a').src = .ci
    · obtain ⟨a₀, c, hsub, h₁, h₂, h₃⟩ := exists_chain_sublist f rest (f a).dst (f a).arr hrest
        (fun m hm => hf m (List.mem_cons_of_mem _ hm)) hfin' h'
      exact ⟨a₀, c, hsub.cons a, h₁, h₂, h₃⟩
    · push Not at h'
      have ha : (f a).src = .ci := by
        obtain ⟨m, hm, hms⟩ := hci
        rcases List.mem_cons.mp hm with rfl | hm
        · exact hms
        · exact absurd hms (h' m hm)
      obtain ⟨y, hy⟩ := (hf a List.mem_cons_self).dst_city_of_src_isHub (by simp [ha])
      rw [hy] at hrest hfin'
      obtain ⟨a', c, hsub, hsrc', hdep', hch, z, hz, hzd⟩ :=
        chain_of_central f rest y (f a).arr hrest hfin' h'
      exact ⟨a, a' :: c, hsub.cons_cons a, ha,
        List.isChain_cons_cons.mpr ⟨⟨y, hy, hsrc', hdep'⟩, hch⟩, z,
        by rwa [List.getLast?_cons_cons], hzd⟩

/-- The next element in a family of disjoint lists without repetition. -/
noncomputable def chainNext {κ : Type*} (ch : κ → List α) (hnd : ∀ π, (ch π).Nodup)
    (hdisj : ∀ π π' a, a ∈ ch π → a ∈ ch π' → π = π') : α ≃. α :=
  pequivOfRel (fun a b => ∃ π i, (ch π)[i]? = some a ∧ (ch π)[i + 1]? = some b)
    (fun a b b' ⟨π, i, ha, hb⟩ ⟨π', i', ha', hb'⟩ => by
      obtain rfl := hdisj π π' a (List.mem_of_getElem? ha) (List.mem_of_getElem? ha')
      obtain ⟨hi, -⟩ := List.getElem?_eq_some_iff.mp ha
      obtain rfl := ((hnd π).getElem?_inj hi).mp (ha.trans ha'.symm)
      exact Option.some.inj (hb.symm.trans hb'))
    (fun a a' b ⟨π, i, ha, hb⟩ ⟨π', i', ha', hb'⟩ => by
      obtain rfl := hdisj π π' b (List.mem_of_getElem? hb) (List.mem_of_getElem? hb')
      obtain ⟨hi, -⟩ := List.getElem?_eq_some_iff.mp hb
      have := ((hnd π).getElem?_inj hi).mp (hb.trans hb'.symm)
      obtain rfl : i = i' := by omega
      exact Option.some.inj (ha.symm.trans ha'))

theorem chainNext_eq_some {κ : Type*} {ch : κ → List α} {hnd : ∀ π, (ch π).Nodup}
    {hdisj : ∀ π π' a, a ∈ ch π → a ∈ ch π' → π = π'} {a b : α} :
    chainNext ch hnd hdisj a = some b ↔ ∃ π i, (ch π)[i]? = some a ∧ (ch π)[i + 1]? = some b :=
  pequivOfRel_eq_some

end Chains

/-! ### The legs of a plan, with plane and position -/

abbrev PlanIdx (P : Plan n t p) := (k : Fin p) × Fin (P k).length

def planLeg (P : Plan n t p) (a : PlanIdx P) : Leg n t := (P a.1)[a.2]

section PlanLegs

variable {P : Plan n t p}

theorem PlanIdx.ext' {a b : PlanIdx P} (h₁ : a.1 = b.1) (h₂ : a.2.val = b.2.val) : a = b := by
  obtain ⟨k, i⟩ := a
  obtain ⟨k', j⟩ := b
  dsimp only at h₁ h₂
  subst h₁
  exact congrArg _ (Fin.ext h₂)

theorem planLeg_mem (a : PlanIdx P) : planLeg P a ∈ P a.1 := List.getElem_mem _

variable (P) in
def planIdxs : List (PlanIdx P) :=
  (List.finRange p).flatMap fun k => (List.finRange (P k).length).map fun i => ⟨k, i⟩

theorem planIdxs_map : (planIdxs P).map (planLeg P) = allLegs P := by
  simp only [planIdxs, allLegs, List.map_flatMap, List.map_map]
  refine List.flatMap_congr fun k _ => ?_
  exact List.map_getElem_finRange (P k)

theorem nodup_planIdxs : (planIdxs P).Nodup := by
  refine List.nodup_flatMap.mpr ⟨fun k _ => ?_, ?_⟩
  · exact (List.nodup_finRange _).map fun i j h => by simpa using h
  · refine (List.nodup_finRange p).pairwise_of_forall_ne fun k _ k' _ hkk' => ?_
    intro a ha ha'
    obtain ⟨i, -, rfl⟩ := List.mem_map.mp ha
    obtain ⟨j, -, hj⟩ := List.mem_map.mp ha'
    exact hkk' (congrArg Sigma.fst hj).symm

theorem sum_landCost_planLeg (c : Fin n → ℕ) (P : Plan n t p) :
    ∑ a : PlanIdx P, landCost c (planLeg P a) = planCost c P := by
  rw [Fintype.sum_sigma]
  exact Finset.sum_congr rfl fun k _ => sum_fin_getElem (P k) (landCost c)

/-- The next leg of the same plane. -/
noncomputable def planSucc (P : Plan n t p) : PlanIdx P ≃. PlanIdx P :=
  pequivOfRel (fun a b => a.1 = b.1 ∧ a.2.val + 1 = b.2.val)
    (fun _ _ _ h h' => PlanIdx.ext' (h.1.symm.trans h'.1) (h.2.symm.trans h'.2))
    (fun _ _ _ h h' => PlanIdx.ext' (h.1.trans h'.1.symm)
      (Nat.succ_injective (h.2.trans h'.2.symm)))

theorem planSucc_eq_some {a b : PlanIdx P} :
    planSucc P a = some b ↔ a.1 = b.1 ∧ a.2.val + 1 = b.2.val :=
  pequivOfRel_eq_some

theorem planSucc_eq_none {a : PlanIdx P} :
    planSucc P a = none ↔ a.2.val + 1 = (P a.1).length := by
  rw [planSucc, pequivOfRel_eq_none]
  obtain ⟨k, i⟩ := a
  dsimp only
  constructor
  · intro h
    by_contra hne
    exact h ⟨k, ⟨i.val + 1, by have := i.isLt; omega⟩⟩ ⟨rfl, rfl⟩
  · rintro h ⟨k', j⟩ ⟨h₁, h₂⟩
    dsimp only at h₁ h₂ h
    subst h₁
    have := j.isLt
    omega

theorem planSucc_symm_eq_none {b : PlanIdx P} : (planSucc P).symm b = none ↔ b.2.val = 0 := by
  rw [planSucc, pequivOfRel_symm_eq_none]
  obtain ⟨k, j⟩ := b
  dsimp only
  constructor
  · intro h
    by_contra hne
    exact h ⟨k, ⟨j.val - 1, by have := j.isLt; omega⟩⟩ ⟨rfl, by dsimp only; omega⟩
  · rintro h ⟨k', i⟩ ⟨-, h₂⟩
    dsimp only at h₂ h
    omega

/-- A list without repetition of legs carrying `π`, from `C_I` to `C_G` via central cities. -/
theorem Feasible.exists_chain_idx {N : Network n} (hP : Feasible N P) (π : Fin t) :
    ∃ a c, (a :: c).Nodup ∧ (∀ b ∈ a :: c, (planLeg P b).pax = some π) ∧
      (planLeg P a).src = .ci ∧ (a :: c).IsChain (Hop (planLeg P)) ∧
      ∃ z, (a :: c).getLast? = some z ∧ (planLeg P z).dst = .cg := by
  obtain ⟨route, hperm, hroute, hfin⟩ := hP.pax π
  set K := (planIdxs P).filter fun b => decide ((planLeg P b).pax = some π) with hK
  have hKmap : K.map (planLeg P) = paxLegs P π := by
    rw [paxLegs, ← planIdxs_map, List.filter_map]
    rfl
  have hKnd : K.Nodup := nodup_planIdxs.filter _
  obtain ⟨w, hw₁, hw₂⟩ := List.perm_comp_forall₂ (r := fun x b => x = planLeg P b)
    (hperm.trans (by rw [hKmap])) (List.forall₂_map_left_iff.mpr
      (List.forall₂_same.mpr fun _ _ => rfl) : List.Forall₂ _ (K.map (planLeg P)) K)
  have hroute_eq : route = w.map (planLeg P) := by
    have := List.forall₂_map_right_iff.mpr hw₁
    rwa [List.forall₂_eq_eq_eq] at this
  subst hroute_eq
  have hwnd : w.Nodup := hw₂.nodup_iff.mpr hKnd
  have hwpax : ∀ b ∈ w, (planLeg P b).pax = some π := fun b hb => by
    have := (List.mem_filter.mp (hw₂.mem_iff.mp hb)).2
    simpa using this
  have hci : ∃ b ∈ w, (planLeg P b).src = .ci := by
    cases w with
    | nil => simp at hfin
    | cons b r =>
      simp only [List.map_cons, isRoute_cons] at hroute
      exact ⟨b, List.mem_cons_self, hroute.1⟩
  obtain ⟨a, c, hsub, hsrc, hch, hz⟩ := exists_chain_sublist (N := N) (planLeg P) w .ci 0 hroute
    (fun b _ => (hP.planes b.1).flies _ (planLeg_mem b)) hfin hci
  exact ⟨a, c, hsub.nodup hwnd, fun b hb => hwpax b (hsub.subset hb), hsrc, hch, hz⟩

theorem Feasible.exists_legSys {N : Network n} (hP : Feasible N P) :
    ∃ L : LegSys n t p (PlanIdx P), L.OK N ∧ L.leg = planLeg P := by
  choose a c hnd hpax hsrc hch z hz hzd using hP.exists_chain_idx
  have hdisj : ∀ π π' b, b ∈ a π :: c π → b ∈ a π' :: c π' → π = π' := fun π π' b hb hb' =>
    Option.some.inj ((hpax π b hb).symm.trans (hpax π' b hb'))
  have hlen : ∀ k, 0 < (P k).length := fun k => by
    rw [List.length_pos_iff]
    rintro he
    have := (hP.planes k).ends
    rw [he] at this
    cases this
  refine ⟨⟨planLeg P, planSucc P, chainNext (fun π => a π :: c π) hnd hdisj, a,
    fun k => ⟨k, ⟨0, hlen k⟩⟩⟩, ⟨fun b => (hP.planes b.1).flies _ (planLeg_mem b), ?_, ?_, ?_,
      ?_, ?_, ?_, hsrc, ?_, ?_⟩, rfl⟩
  ·
    rintro ⟨k, i⟩ ⟨k', j⟩ h
    obtain ⟨h₁, h₂⟩ := planSucc_eq_some.mp h
    dsimp only at h₁ h₂
    subst h₁
    obtain ⟨j, hj⟩ := j
    dsimp only at h₂
    subst h₂
    exact IsRoute.getElem_succ (hP.planes k).route i.val hj
  ·
    rintro ⟨k, i⟩ h
    have hi := planSucc_eq_none.mp h
    dsimp only at hi
    have hne : P k ≠ [] := List.length_pos_iff.mp (hlen k)
    have hend := (hP.planes k).ends
    rw [finalLoc_eq_getLast _ _ hne, List.getLast_eq_getElem] at hend
    rw [← hend]
    show ((P k)[i.val]).dst = _
    exact congrArg Leg.dst (getElem_congr_idx (by omega))
  ·
    intro b
    rw [planSucc_symm_eq_none]
    constructor
    · intro h
      exact ⟨b.1, PlanIdx.ext' rfl h.symm⟩
    · rintro ⟨k, rfl⟩
      rfl
  · exact fun k k' h => congrArg Sigma.fst h
  · intro k
    have hr := (hP.planes k).route
    have hne : P k ≠ [] := List.length_pos_iff.mp (hlen k)
    obtain ⟨ℓ, rest, he⟩ := List.exists_cons_of_ne_nil hne
    rw [he] at hr
    show ((P k)[0]'(hlen k)).src = .ci
    simp only [he, List.getElem_cons_zero]
    exact hr.1
  ·
    intro i j h
    have h' : chainNext (fun π => a π :: c π) hnd hdisj i = some j := h
    obtain ⟨π, q, hi, hj⟩ := chainNext_eq_some.mp h'
    obtain ⟨hq, rfl⟩ := List.getElem?_eq_some_iff.mp hj
    obtain ⟨-, rfl⟩ := List.getElem?_eq_some_iff.mp hi
    exact (hch π).getElem q hq
  · intro π π' h
    have h' : a π = a π' := h
    exact hdisj π π' (a π) List.mem_cons_self (h' ▸ List.mem_cons_self)
  ·
    intro i hi hnone
    have hnone' : chainNext (fun π => a π :: c π) hnd hdisj i = none := hnone
    have hpos : ∃ (π : Fin t) (q : ℕ), (a π :: c π)[q]? = some i := by
      rcases hi with ⟨π, rfl⟩ | ⟨j, hj⟩
      · exact ⟨π, 0, rfl⟩
      · have hj' : chainNext (fun π => a π :: c π) hnd hdisj j = some i := hj
        obtain ⟨π, q, -, hq⟩ := chainNext_eq_some.mp hj'
        exact ⟨π, q + 1, hq⟩
    obtain ⟨π, q, hq⟩ := hpos
    obtain ⟨hlt, rfl⟩ := List.getElem?_eq_some_iff.mp hq
    have hlast : q + 1 = (a π :: c π).length := by
      by_contra hne
      have hq' : q + 1 < (a π :: c π).length := by omega
      have : chainNext (fun π => a π :: c π) hnd hdisj (a π :: c π)[q] =
          some (a π :: c π)[q + 1] :=
        chainNext_eq_some.mpr ⟨π, q, hq, List.getElem?_eq_getElem hq'⟩
      rw [hnone'] at this
      cases this
    have hzq := hz π
    rw [List.getLast?_eq_getElem?, List.getElem?_eq_getElem (by omega)] at hzq
    have e : (a π :: c π)[q] = z π := by
      rw [← Option.some.inj hzq]
      exact getElem_congr_idx (by omega)
    show (planLeg P (a π :: c π)[q]).dst = .cg
    rw [e]
    exact hzd π

end PlanLegs

end ZenoFront
