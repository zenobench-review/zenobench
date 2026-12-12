/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Checker.CheckerAligned

/-!
# Certificates that list central flights

`CentralCert.check` accepts plans with central legs of listed durations;
`CentralCert.check_sound_listed` proves the front for agreeing tables under the listed assumptions.
-/

@[expose] public section

namespace ZenoFront

variable {n t p : ℕ}

/-- The duration listed for the flight between `i` and `j`, in either order. -/
def centralLookup (entries : List (Fin n × Fin n × ℕ)) (i j : Fin n) : Option ℕ :=
  (entries.find? fun e => (e.1 = i ∧ e.2.1 = j) ∨ (e.1 = j ∧ e.2.1 = i)).map (·.2.2)

/-- Each listed flight lasts the listed duration, in both directions. -/
def CentralAgrees (dc : Fin n → Fin n → ℕ) (entries : List (Fin n × Fin n × ℕ)) : Prop :=
  ∀ e ∈ entries, dc e.1 e.2.1 = e.2.2 ∧ dc e.2.1 e.1 = e.2.2

theorem CentralAgrees.of_lookup {dc : Fin n → Fin n → ℕ} {entries : List (Fin n × Fin n × ℕ)}
    (hag : CentralAgrees dc entries) {i j : Fin n} {δ : ℕ}
    (h : centralLookup entries i j = some δ) : dc i j = δ := by
  simp only [centralLookup, Option.map_eq_some_iff] at h
  obtain ⟨e, he, rfl⟩ := h
  have hmem := List.mem_of_find?_eq_some he
  have hp := List.find?_some he
  simp only [decide_eq_true_eq] at hp
  rcases hp with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩
  · exact (hag e hmem).1
  · exact (hag e hmem).2

/-- A hub–central leg of the right duration, or a central–central leg of the listed duration. -/
def legOKC (d dbar : Fin n → ℕ) (entries : List (Fin n × Fin n × ℕ)) (ℓ : Leg n t) : Bool :=
  match ℓ.src, ℓ.dst with
  | .city i, .city j =>
    decide (i ≠ j) && match centralLookup entries i j with
      | some δ => ℓ.arr == ℓ.dep + δ
      | none => false
  | _, _ => legOK d dbar ℓ

theorem flies_of_legOKC {d dbar : Fin n → ℕ} {dc : Fin n → Fin n → ℕ}
    {entries : List (Fin n × Fin n × ℕ)} (hag : CentralAgrees dc entries) {ℓ : Leg n t}
    (h : legOKC d dbar entries ℓ = true) : Flies ⟨d, dbar, dc⟩ ℓ := by
  obtain ⟨src, dst, dep, arr, pax⟩ := ℓ
  cases src with
  | city i =>
    cases dst with
    | city j =>
      simp only [legOKC, Bool.and_eq_true, decide_eq_true_eq] at h
      obtain ⟨-, h⟩ := h
      split at h
      · rename_i δ hδ
        exact ⟨dc i j, rfl, by rw [hag.of_lookup hδ]; simpa using h⟩
      · exact absurd h (by simp)
    | ci => exact flies_of_legOK dc h
    | cg => exact flies_of_legOK dc h
  | ci => exact flies_of_legOK dc h
  | cg => exact flies_of_legOK dc h

/-- A plane is feasible, with the listed central flights. -/
def planeOKC (d dbar : Fin n → ℕ) (entries : List (Fin n × Fin n × ℕ)) (legs : List (Leg n t)) :
    Bool :=
  legs.all (legOKC d dbar entries) && routeOK .ci 0 legs && decide (finalLoc .ci legs = .cg)

theorem planeFeasible_of_planeOKC {d dbar : Fin n → ℕ} {dc : Fin n → Fin n → ℕ}
    {entries : List (Fin n × Fin n × ℕ)} (hag : CentralAgrees dc entries) {legs : List (Leg n t)}
    (h : planeOKC d dbar entries legs = true) : PlaneFeasible ⟨d, dbar, dc⟩ legs := by
  simp only [planeOKC, Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq] at h
  exact ⟨fun ℓ hℓ => flies_of_legOKC hag (h.1.1 ℓ hℓ), isRoute_of_routeOK h.1.2, h.2⟩

/-- The plan is feasible, with the listed central flights. -/
def planOKC (d dbar : Fin n → ℕ) (entries : List (Fin n × Fin n × ℕ)) (P : Plan n t p) : Bool :=
  (List.finRange p).all (fun k => planeOKC d dbar entries (P k)) &&
    (let all := allLegs P
     (List.finRange t).all (paxOKIn all))

/-- A plan `planOKC` accepts is feasible for every table that agrees with the entries. -/
theorem planOKC_feasible {d dbar : Fin n → ℕ} {dc : Fin n → Fin n → ℕ}
    {entries : List (Fin n × Fin n × ℕ)} (hag : CentralAgrees dc entries) {P : Plan n t p}
    (h : planOKC d dbar entries P = true) : Feasible ⟨d, dbar, dc⟩ P := by
  simp only [planOKC, Bool.and_eq_true, List.all_eq_true, List.mem_finRange, true_implies] at h
  refine ⟨fun k => planeFeasible_of_planeOKC hag (h.1 k), fun π => ?_⟩
  have := h.2 π
  simp only [paxOKIn, decide_eq_true_eq] at this
  exact follow_sound _ _ _ _ _ rfl this

/-- A v2 certificate with its central flights: `(i, j, δ)` says `i → j` and `j → i` last `δ`. -/
structure CentralCert where
  base : Cert2
  central : List (Fin base.n × Fin base.n × ℕ)

namespace CentralCert

variable (K : CentralCert)

/-- Whether the certificate lists `H`, the hub triangles through `C_I`. -/
def hubListed : Bool := K.base.assumptions.contains "H"

/-- An entry satisfies the hub triangles through `C_I`: `|d_i − d_j| ≤ δ`. -/
def entryHub (e : Fin K.base.n × Fin K.base.n × ℕ) : Bool :=
  decide (K.base.d e.2.1 ≤ K.base.d e.1 + e.2.2) && decide (K.base.d e.1 ≤ e.2.2 + K.base.d e.2.1)

/-- An entry satisfies the hub triangles through `C_G`: `|d̄_i − d̄_j| ≤ δ`. -/
def entryGoal (e : Fin K.base.n × Fin K.base.n × ℕ) : Bool :=
  decide (K.base.dbar e.2.1 ≤ K.base.dbar e.1 + e.2.2) &&
    decide (K.base.dbar e.1 ≤ e.2.2 + K.base.dbar e.2.1)

/-- An entry satisfies (A1-NS): `min(d_i + d_j, d̄_i + d̄_j) ≤ δ`. -/
def entryA1NS (e : Fin K.base.n × Fin K.base.n × ℕ) : Bool :=
  decide (min (K.base.d e.1 + K.base.d e.2.1) (K.base.dbar e.1 + K.base.dbar e.2.1) ≤ e.2.2)

/-- Entries name pairs `i < j` once each and contradict no listed assumption. -/
def entriesOK : Bool :=
  K.base.fastest != .odd && K.base.gaps.all (· != .odd) &&
  K.central.all (fun e => decide (e.1 < e.2.1)) &&
    decide ((K.central.map fun e => (e.1, e.2.1)).Nodup) &&
    (!K.base.triAssumed || K.central.all fun e => K.entryHub e && K.entryGoal e) &&
    (!K.base.assumptions.contains "A1-NS" || K.central.all K.entryA1NS) &&
    (!K.hubListed || K.central.all K.entryHub)

/-- One plan per point, each accepted by `planOKC` with the point's cost and makespan. -/
def plansOK : Bool :=
  decide (K.base.plans.length = K.base.front.length) &&
    (K.base.plans.zip K.base.front).all fun x => planOKC K.base.d K.base.dbar K.central x.1 &&
      decide (planCost K.base.c x.1 = x.2.1) && decide (planMakespan x.1 = x.2.2)

def check : Bool :=
  K.base.headerOK && strictlyMonotone K.base.front && K.plansOK && K.base.lastOK &&
    K.base.boundsCheck && K.entriesOK

/-- Accepted certificates list the front for every agreeing table under which the bounds hold. -/
theorem check_sound_of_workBounded (h : K.check = true) (dc : Fin K.base.n → Fin K.base.n → ℕ)
    (hag : CentralAgrees dc K.central)
    (hD : K.base.schedAssumed = true → SchedDominated (K.base.network dc) K.base.t K.base.p)
    (hW : K.base.fastest = .work → K.base.triAssumed = true →
      WorkBounded (K.base.network dc) K.base.t K.base.p)
    (hPr : K.base.usesPrice = true → K.base.triAssumed = true →
      (K.base.network dc).PriceBounded K.base.t K.base.p) :
    IsParetoFront (achievable (K.base.network dc) K.base.c K.base.t K.base.p) K.base.front := by
  simp only [check, Bool.and_eq_true] at h
  obtain ⟨⟨⟨⟨⟨hhead, hmono⟩, hplans⟩, hlast⟩, hbounds⟩, -⟩ := h
  simp only [plansOK, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at hplans
  exact K.base.sound_of_obligations hhead hmono hlast hbounds dc
    ⟨hplans.1, fun x hx => ⟨planOKC_feasible hag (hplans.2 x hx).1.1, (hplans.2 x hx).1.2,
      (hplans.2 x hx).2⟩⟩ hD hW hPr

/-- Accepted certificates list the front for every agreeing table under the listed assumptions. -/
theorem check_sound_listed (h : K.check = true) (dc : Fin K.base.n → Fin K.base.n → ℕ)
    (hag : CentralAgrees dc K.central)
    (hA : K.base.assumptions.contains "A1-NS" = true → (K.base.network dc).A1NS)
    (hT : K.base.assumptions.contains "T+AL" = true → (K.base.network dc).ATriHub2)
    (hW : K.base.assumptions.contains "T" = true → (K.base.network dc).ATriHub2) :
    IsParetoFront (achievable (K.base.network dc) K.base.c K.base.t K.base.p) K.base.front := by
  have hhead : K.base.headerOK = true := by
    simp only [check, Bool.and_eq_true] at h
    exact h.1.1.1.1.1
  simp only [Cert2.headerOK, Bool.and_eq_true, decide_eq_true_eq, Bool.or_eq_true,
    Bool.not_eq_true'] at hhead
  obtain ⟨⟨⟨⟨-, -⟩, hpt⟩, -⟩, hal⟩ := hhead
  -- `T` or `T+AL` is listed: (T) holds.
  have htri : K.base.triAssumed = true → (K.base.network dc).ATriHub2 := fun ht => by
    rw [Cert2.triAssumed, Bool.or_eq_true] at ht
    exact ht.elim hW hT
  refine K.check_sound_of_workBounded h dc hag (fun hs => ?_) (fun _ ht => (htri ht).workBounded)
    fun _ ht => (htri ht).priceBounded
  by_cases hAL : K.base.assumptions.contains "T+AL" = true
  · have haligned : K.base.aligned = true := hal.resolve_left fun hf => by
      rw [hAL] at hf
      exact Bool.noConfusion hf
    exact schedDominated_of_aligned (hT hAL) ((K.base.aligned_iff dc).mp haligned) hpt
  · exact schedDominated_of_A1NS
      (hA (K.base.contains_of_schedAssumed (Bool.eq_false_iff.mpr hAL) hs)) hpt

theorem check_sound_listed_minimal (h : K.check = true)
    (dc : Fin K.base.n → Fin K.base.n → ℕ) (hag : CentralAgrees dc K.central)
    (hA : K.base.assumptions.contains "A1-NS" = true → (K.base.network dc).A1NS)
    (hT : K.base.assumptions.contains "T+AL" = true → (K.base.network dc).ATriHub2)
    (hW : K.base.assumptions.contains "T" = true → (K.base.network dc).ATriHub2) (x : ℕ × ℕ) :
    x ∈ K.base.front ↔
      Minimal (· ∈ achievable (K.base.network dc) K.base.c K.base.t K.base.p) x :=
  (K.check_sound_listed h dc hag hA hT hW).mem_iff_minimal x

/-- Soundness under (T), and (A1-NS) if listed, for every agreeing table. -/
theorem check_sound_tri (h : K.check = true) (dc : Fin K.base.n → Fin K.base.n → ℕ)
    (hag : CentralAgrees dc K.central) (hT : (K.base.network dc).ATriHub2)
    (hA : K.base.assumptions.contains "A1-NS" = true → (K.base.network dc).A1NS) :
    IsParetoFront (achievable (K.base.network dc) K.base.c K.base.t K.base.p) K.base.front :=
  K.check_sound_listed h dc hag hA (fun _ => hT) fun _ => hT

/-- The least table that (T) allows, with the listed entries in their places. -/
def table (i j : Fin K.base.n) : ℕ :=
  match centralLookup K.central i j with
  | some δ => δ
  | none => max (K.base.d i - K.base.d j + (K.base.d j - K.base.d i))
      (K.base.dbar i - K.base.dbar j + (K.base.dbar j - K.base.dbar i))

theorem entriesOK_of_check (h : K.check = true) : K.entriesOK = true := by
  simp only [check, Bool.and_eq_true] at h
  exact h.2

/-- With well-formed entries, the listed duration of a pair is that of its entry. -/
theorem lookup_of_entriesOK (hok : K.entriesOK = true) {e : Fin K.base.n × Fin K.base.n × ℕ}
    (he : e ∈ K.central) :
    centralLookup K.central e.1 e.2.1 = some e.2.2 ∧
      centralLookup K.central e.2.1 e.1 = some e.2.2 := by
  simp only [entriesOK, Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq] at hok
  obtain ⟨⟨⟨⟨⟨-, hlt⟩, hnd⟩, -⟩, -⟩, -⟩ := hok
  -- Any entry that names the pair of `e`, in either order, is `e`.
  have huniq : ∀ f ∈ K.central, ((f.1 = e.1 ∧ f.2.1 = e.2.1) ∨ (f.1 = e.2.1 ∧ f.2.1 = e.1)) →
      f = e := by
    intro f hf hpair
    rcases hpair with ⟨h1, h2⟩ | ⟨h1, h2⟩
    · exact List.inj_on_of_nodup_map hnd hf he (Prod.ext h1 h2)
    · have := hlt f hf
      have := hlt e he
      rw [h1, h2] at *
      omega
  constructor
  · simp only [centralLookup, Option.map_eq_some_iff]
    obtain ⟨f, hf⟩ : ∃ f, K.central.find? (fun f => (f.1 = e.1 ∧ f.2.1 = e.2.1) ∨
        (f.1 = e.2.1 ∧ f.2.1 = e.1)) = some f := by
      rw [← Option.isSome_iff_exists, List.find?_isSome]
      exact ⟨e, he, by simp⟩
    refine ⟨f, hf, ?_⟩
    have hp := List.find?_some hf
    simp only [decide_eq_true_eq] at hp
    rw [huniq f (List.mem_of_find?_eq_some hf) hp]
  · simp only [centralLookup, Option.map_eq_some_iff]
    obtain ⟨f, hf⟩ : ∃ f, K.central.find? (fun f => (f.1 = e.2.1 ∧ f.2.1 = e.1) ∨
        (f.1 = e.1 ∧ f.2.1 = e.2.1)) = some f := by
      rw [← Option.isSome_iff_exists, List.find?_isSome]
      exact ⟨e, he, by simp⟩
    refine ⟨f, hf, ?_⟩
    have hp := List.find?_some hf
    simp only [decide_eq_true_eq] at hp
    rw [huniq f (List.mem_of_find?_eq_some hf) hp.symm]

/-- In an accepted certificate, the listed duration of a pair is the duration of its entry. -/
theorem lookup_of_mem (h : K.check = true) {e : Fin K.base.n × Fin K.base.n × ℕ}
    (he : e ∈ K.central) :
    centralLookup K.central e.1 e.2.1 = some e.2.2 ∧
      centralLookup K.central e.2.1 e.1 = some e.2.2 :=
  K.lookup_of_entriesOK (K.entriesOK_of_check h) he

/-- With well-formed entries, the table agrees with them. -/
theorem table_agrees_of_entriesOK (hok : K.entriesOK = true) : CentralAgrees K.table K.central :=
  fun e he => by
    obtain ⟨h1, h2⟩ := K.lookup_of_entriesOK hok he
    simp only [table, h1, h2, and_self]

/-- The table of an accepted certificate agrees with its entries. -/
theorem table_agrees (h : K.check = true) : CentralAgrees K.table K.central :=
  K.table_agrees_of_entriesOK (K.entriesOK_of_check h)

/-- With well-formed entries and `T` or `T+AL` listed, the table satisfies (T). -/
theorem table_aTriHub2 (hok : K.entriesOK = true) (ht : K.base.triAssumed = true) :
    (K.base.network K.table).ATriHub2 := by
  simp only [entriesOK, Bool.and_eq_true, List.all_eq_true, decide_eq_true_eq, Bool.or_eq_true,
    Bool.not_eq_true'] at hok
  obtain ⟨⟨⟨-, htri⟩, -⟩, -⟩ := hok
  have hall := htri.resolve_left (by simp [ht])
  -- The four inequalities of (T) for one pair of cities.
  have key : ∀ i j : Fin K.base.n,
      (K.base.d j ≤ K.base.d i + K.table i j ∧ K.base.d i ≤ K.table i j + K.base.d j) ∧
      (K.base.dbar j ≤ K.base.dbar i + K.table i j ∧
        K.base.dbar i ≤ K.table i j + K.base.dbar j) := by
    intro i j
    cases hl : centralLookup K.central i j with
    | none =>
      simp only [table, hl]
      omega
    | some δ =>
      simp only [table, hl]
      simp only [centralLookup, Option.map_eq_some_iff] at hl
      obtain ⟨e, he, rfl⟩ := hl
      have hb := hall e (List.mem_of_find?_eq_some he)
      simp only [entryHub, entryGoal, Bool.and_eq_true, decide_eq_true_eq] at hb
      have hp := List.find?_some he
      simp only [decide_eq_true_eq] at hp
      rcases hp with ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ <;> omega
  exact ⟨fun i j => (key i j).1, fun i j => (key i j).2⟩

/-- An accepted certificate listing `T` or `T+AL` has an agreeing table satisfying (T). -/
theorem exists_table (h : K.check = true) (ht : K.base.triAssumed = true) :
    ∃ dc : Fin K.base.n → Fin K.base.n → ℕ,
      CentralAgrees dc K.central ∧ (K.base.network dc).ATriHub2 :=
  ⟨K.table, K.table_agrees h, K.table_aTriHub2 (K.entriesOK_of_check h) ht⟩

end CentralCert

end ZenoFront
