/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Threads.Config
public import ZenoFront.Threads.LongestPath

/-!
# The makespan of a thread configuration is a longest walk

The timetables are the solutions of the difference constraints of a precedence graph whose
vertices are a source, a sink and the flights.
-/

@[expose] public section

namespace ZenoFront

open LongestPath

/-- The vertices of the precedence graph: the source, the sink and the flights. -/
inductive PNode (r : ℕ) where
  | src : PNode r
  | snk : PNode r
  | fl (f : Fin r × ℕ) : PNode r
  deriving DecidableEq

namespace ThreadConfig

variable {n p r : ℕ} (K : ThreadConfig n p r) (N : Network n)

/-- The arcs of the routes: `e_{i+1} → e_i` of weight `-ℓ_i`. -/
def threadArcs : List (Arc (PNode r)) :=
  (List.finRange r).flatMap fun k => (List.range (K.route k).length).map fun i =>
    (.fl (k, i + 1), .fl (k, i), -(K.len N (k, i) : ℤ))

/-- The arcs of plane `k` from the vertex `u`, in `a` a time `δ` after `u` leaves, before `fs`. -/
def blockArcs (k : Fin p) : Loc n → PNode r → ℤ → ℕ → List (Fin r × ℕ) → List (Arc (PNode r))
  | a, u, δ, j, [] => [(u, .snk, δ + N.hop (K.via k j) a .cg)]
  | a, u, δ, j, f :: fs => (u, .fl f, δ + N.hop (K.via k j) a (K.orig f)) ::
      blockArcs k (K.dest f) (.fl f) (K.len N f) (j + 1) fs

def arcs : List (Arc (PNode r)) :=
  K.threadArcs N ++ (List.finRange p).flatMap fun k => K.blockArcs N k .ci .src 0 0 (K.block k)

/-- Departures as values: `0` at the source, `M` at the sink. -/
def pot (dep : Fin r × ℕ → ℕ) (M : ℤ) : PNode r → ℤ
  | .src => 0
  | .snk => M
  | .fl f => dep f

variable {K N}

theorem mem_threadArcs {e : Arc (PNode r)} : e ∈ K.threadArcs N ↔
    ∃ k i, i < (K.route k).length ∧ e = (.fl (k, i + 1), .fl (k, i), -(K.len N (k, i) : ℤ)) := by
  simp only [threadArcs, List.mem_flatMap, List.mem_finRange, List.mem_map, List.mem_range,
    true_and]
  constructor
  · rintro ⟨k, i, hi, rfl⟩
    exact ⟨k, i, hi, rfl⟩
  · rintro ⟨k, i, hi, rfl⟩
    exact ⟨k, i, hi, rfl⟩

theorem mem_arcs {e : Arc (PNode r)} : e ∈ K.arcs N ↔
    e ∈ K.threadArcs N ∨ ∃ k, e ∈ K.blockArcs N k .ci .src 0 0 (K.block k) := by
  simp [arcs]

/-! ### The arcs of a block -/

/-- The arcs of a block encode its timetable inequalities and the arrival by the sink value. -/
theorem blockArcs_iff (x : PNode r → ℤ) (dep : Fin r × ℕ → ℕ) (k : Fin p) :
    ∀ (fs : List (Fin r × ℕ)) (a : Loc n) (u : PNode r) (δ : ℤ) (τ j : ℕ),
      (∀ f ∈ fs, x (.fl f) = dep f) → x u + δ = τ →
      ((∀ e ∈ K.blockArcs N k a u δ j fs, x e.1 + e.2.2 ≤ x e.2.1) ↔
        K.BlockOK N dep k a τ j fs ∧ (K.blockArr N dep k a τ j fs : ℤ) ≤ x .snk)
  | [], a, u, δ, τ, j, _, hu => by
    simp only [blockArcs, List.forall_mem_singleton, BlockOK, blockArr, true_and]
    push_cast
    constructor <;> intro h <;> omega
  | f :: fs, a, u, δ, τ, j, hfs, hu => by
    have hf := hfs f List.mem_cons_self
    have ih := blockArcs_iff x dep k fs (K.dest f) (.fl f) (K.len N f) (dep f + K.len N f)
      (j + 1) (fun g hg => hfs g (List.mem_cons_of_mem _ hg)) (by push_cast; omega)
    simp only [blockArcs, List.forall_mem_cons, BlockOK, blockArr, ih, and_assoc]
    refine and_congr_left' ?_
    constructor <;> intro h <;> omega

theorem blockArcs_nonneg (x : PNode r → ℤ) (k : Fin p) :
    ∀ (fs : List (Fin r × ℕ)) (a : Loc n) (u : PNode r) (δ : ℤ) (j : ℕ),
      (∀ e ∈ K.blockArcs N k a u δ j fs, x e.1 + e.2.2 ≤ x e.2.1) → 0 ≤ x u + δ →
      ∀ f ∈ fs, 0 ≤ x (.fl f)
  | [], _, _, _, _, _, _ => by simp
  | f :: fs, a, u, δ, j, h, hu => by
    simp only [blockArcs, List.forall_mem_cons] at h
    have hf : 0 ≤ x (.fl f) := by
      have := h.1
      omega
    intro g hg
    rcases List.mem_cons.mp hg with rfl | hg
    · exact hf
    · exact blockArcs_nonneg x k fs _ _ _ _ h.2 (by omega) g hg

theorem ne_bot_of_add_le {a b : WithBot ℤ} {w : ℤ} (ha : a ≠ ⊥) (h : a + (w : WithBot ℤ) ≤ b) :
    b ≠ ⊥ := fun hb => by
  rw [hb, le_bot_iff, WithBot.add_eq_bot] at h
  exact h.elim ha WithBot.coe_ne_bot

/-- A closed table finite where a block starts is finite at its flights and at the sink. -/
theorem blockArcs_ne_bot (d : PNode r → WithBot ℤ) (k : Fin p) :
    ∀ (fs : List (Fin r × ℕ)) (a : Loc n) (u : PNode r) (δ : ℤ) (j : ℕ),
      (∀ e ∈ K.blockArcs N k a u δ j fs, d e.1 + (e.2.2 : WithBot ℤ) ≤ d e.2.1) → d u ≠ ⊥ →
      (∀ f ∈ fs, d (.fl f) ≠ ⊥) ∧ d .snk ≠ ⊥
  | [], _, _, _, _, h, hu => by
    simp only [blockArcs, List.forall_mem_singleton] at h
    exact ⟨by simp, ne_bot_of_add_le hu h⟩
  | f :: fs, a, u, δ, j, h, hu => by
    simp only [blockArcs, List.forall_mem_cons] at h
    have hf := ne_bot_of_add_le hu h.1
    obtain ⟨h₁, h₂⟩ := blockArcs_ne_bot d k fs _ _ _ _ h.2 hf
    refine ⟨fun g hg => ?_, h₂⟩
    rcases List.mem_cons.mp hg with rfl | hg
    · exact hf
    · exact h₁ g hg

/-- An arc of a block leaves its start or one of its flights, and does not enter the source. -/
theorem blockArcs_ends (k : Fin p) :
    ∀ (fs : List (Fin r × ℕ)) (a : Loc n) (u : PNode r) (δ : ℤ) (j : ℕ),
      ∀ e ∈ K.blockArcs N k a u δ j fs, (e.1 = u ∨ ∃ f ∈ fs, e.1 = .fl f) ∧ e.2.1 ≠ .src
  | [], _, _, _, _, e, he => by
    obtain rfl : e = _ := List.mem_singleton.mp he
    exact ⟨Or.inl rfl, by simp⟩
  | f :: fs, a, u, δ, j, e, he => by
    rcases List.mem_cons.mp he with rfl | he
    · exact ⟨Or.inl rfl, by simp⟩
    · obtain ⟨h₁, h₂⟩ := blockArcs_ends k fs _ _ _ _ e he
      refine ⟨Or.inr ?_, h₂⟩
      rcases h₁ with h₁ | ⟨g, hg, h₁⟩
      · exact ⟨f, List.mem_cons_self, h₁⟩
      · exact ⟨g, List.mem_cons_of_mem _ hg, h₁⟩

/-! ### Timetables are the solutions -/

theorem blockArr_le_arrival (dep : Fin r × ℕ → ℕ) (k : Fin p) :
    K.blockArr N dep k .ci 0 0 (K.block k) ≤ K.arrival N dep :=
  Finset.le_sup (f := fun k => K.blockArr N dep k .ci 0 0 (K.block k)) (Finset.mem_univ k)

/-- The constraints of the precedence graph, route by route and block by block. -/
theorem feasible_arcs_iff (x : PNode r → ℤ) : LongestPath.Feasible (K.arcs N) x ↔
    (∀ k i, i < (K.route k).length → x (.fl (k, i + 1)) - K.len N (k, i) ≤ x (.fl (k, i))) ∧
      ∀ k, ∀ e ∈ K.blockArcs N k .ci .src 0 0 (K.block k), x e.1 + e.2.2 ≤ x e.2.1 := by
  constructor
  · intro h
    refine ⟨fun k i hi => ?_, fun k e he => h e (mem_arcs.mpr (Or.inr ⟨k, he⟩))⟩
    have := h _ (mem_arcs.mpr (Or.inl (mem_threadArcs.mpr ⟨k, i, hi, rfl⟩)))
    simp only at this
    omega
  · rintro ⟨h₁, h₂⟩ e he
    rcases mem_arcs.mp he with he | ⟨k, he⟩
    · obtain ⟨k, i, hi, rfl⟩ := mem_threadArcs.mp he
      have := h₁ k i hi
      simp only
      omega
    · exact h₂ k e he

/-- Timetables arriving by `M` are the solutions with `0` at the source and `M` at the sink. -/
theorem feasible_pot_iff (dep : Fin r × ℕ → ℕ) (M : ℤ) : LongestPath.Feasible (K.arcs N) (pot dep M) ↔
    K.IsTimetable N dep ∧ ∀ k, (K.blockArr N dep k .ci 0 0 (K.block k) : ℤ) ≤ M := by
  rw [feasible_arcs_iff]
  have hb : ∀ k, (∀ e ∈ K.blockArcs N k .ci .src 0 0 (K.block k),
      pot dep M e.1 + e.2.2 ≤ pot dep M e.2.1) ↔ K.BlockOK N dep k .ci 0 0 (K.block k) ∧
        (K.blockArr N dep k .ci 0 0 (K.block k) : ℤ) ≤ M :=
    fun k => blockArcs_iff (pot dep M) dep k (K.block k) .ci .src 0 0 0 (fun _ _ => rfl) rfl
  simp only [hb, forall_and]
  constructor
  · rintro ⟨h₁, h₂, h₃⟩
    refine ⟨⟨h₂, fun k i hi => ?_⟩, h₃⟩
    have := h₁ k i hi
    simp only [pot] at this
    omega
  · rintro ⟨⟨h₂, h₁⟩, h₃⟩
    refine ⟨fun k i hi => ?_, h₂, h₃⟩
    have := h₁ k i hi
    simp only [pot]
    omega

/-- A solution of the precedence graph gives a timetable arriving by the value of the sink. -/
theorem Valid.exists_isTimetable_of_feasible (hK : K.Valid) {x : PNode r → ℤ}
    (hx : LongestPath.Feasible (K.arcs N) x) (hs : x .src = 0) :
    ∃ dep, K.IsTimetable N dep ∧ ∀ k, (K.blockArr N dep k .ci 0 0 (K.block k) : ℤ) ≤ x .snk := by
  obtain ⟨hth, hbl⟩ := (feasible_arcs_iff x).mp hx
  have hnn : ∀ k, ∀ f ∈ K.block k, 0 ≤ x (.fl f) := fun k =>
    blockArcs_nonneg x k (K.block k) .ci .src 0 0 (hbl k) (by omega)
  have hfl : ∀ f ∈ K.flights, 0 ≤ x (.fl f) := fun f hf => by
    obtain ⟨k, j, hj⟩ := hK.exists_getElem? hf
    exact hnn k f (List.mem_of_getElem? hj)
  have hblock := fun k => (blockArcs_iff x (fun f => (x (.fl f)).toNat) k (K.block k) .ci .src
    0 0 0 (fun f hf => (Int.toNat_of_nonneg (hnn k f hf)).symm) (by simp [hs])).mp (hbl k)
  refine ⟨fun f => (x (.fl f)).toNat, ⟨fun k => (hblock k).1, fun k i hi => ?_⟩,
    fun k => (hblock k).2⟩
  have h₁ := hfl (k, i + 1) (K.mem_flights.mpr (by simpa using hi))
  have h₂ := hfl (k, i) (K.mem_flights.mpr (by simp only; omega))
  have := hth k i hi
  omega

/-! ### The computed makespan -/

variable (K N)

/-- The Bellman–Ford table from the source after as many rounds as there are arcs. -/
def lpTable : PNode r → WithBot ℤ := dist (K.arcs N) .src (K.arcs N).length

/-- The computed makespan: the sink value of the table if it is closed, `⊤` otherwise. -/
def makespanLP : WithTop ℕ :=
  if Closed (K.arcs N) (K.lpTable N) then (((K.lpTable N .snk).unbotD 0).toNat : WithTop ℕ) else ⊤

variable {K N}

theorem IsTimetable.feasible_pot {dep : Fin r × ℕ → ℕ} (h : K.IsTimetable N dep) :
    LongestPath.Feasible (K.arcs N) (pot dep (K.arrival N dep)) :=
  (feasible_pot_iff dep (K.arrival N dep)).mpr
    ⟨h, fun k => by exact_mod_cast blockArr_le_arrival dep k⟩

theorem IsTimetable.closed_lpTable {dep : Fin r × ℕ → ℕ} (h : K.IsTimetable N dep) :
    Closed (K.arcs N) (K.lpTable N) :=
  closed_dist_of_noPosCycle h.feasible_pot.noPosCycle _

theorem arcs_head_ne_src : ∀ e ∈ K.arcs N, e.2.1 ≠ .src := fun e he => by
  rcases mem_arcs.mp he with he | ⟨k, he⟩
  · obtain ⟨k, i, -, rfl⟩ := mem_threadArcs.mp he
    simp
  · exact (blockArcs_ends k _ _ _ _ _ e he).2

theorem lpTable_src : K.lpTable N .src = 0 := dist_self_eq_zero arcs_head_ne_src _

/-- The closed table is finite at the origin of every arc, and at the sink if there is a plane. -/
theorem Valid.lpTable_ne_bot (hK : K.Valid) (h : Closed (K.arcs N) (K.lpTable N)) :
    (∀ e ∈ K.arcs N, K.lpTable N e.1 ≠ ⊥) ∧ (0 < p → K.lpTable N .snk ≠ ⊥) := by
  have hsrc : K.lpTable N .src ≠ ⊥ := by simp [lpTable_src]
  have hbl := fun k => blockArcs_ne_bot (K.lpTable N) k (K.block k) .ci .src 0 0
    (fun e he => h e (mem_arcs.mpr (Or.inr ⟨k, he⟩))) hsrc
  have hfl : ∀ f ∈ K.flights, K.lpTable N (.fl f) ≠ ⊥ := fun f hf => by
    obtain ⟨k, j, hj⟩ := hK.exists_getElem? hf
    exact (hbl k).1 f (List.mem_of_getElem? hj)
  refine ⟨fun e he => ?_, fun hp => (hbl ⟨0, hp⟩).2⟩
  rcases mem_arcs.mp he with he | ⟨k, he⟩
  · obtain ⟨k, i, hi, rfl⟩ := mem_threadArcs.mp he
    exact hfl _ (K.mem_flights.mpr (by simpa using hi))
  · rcases (blockArcs_ends k _ _ _ _ _ e he).1 with h₁ | ⟨f, hf, h₁⟩
    · rw [h₁]
      exact hsrc
    · rw [h₁]
      exact (hbl k).1 f hf

/-- A valid configuration whose table is closed has a timetable arriving by the sink value. -/
theorem Valid.exists_isTimetable_of_closed (hK : K.Valid)
    (h : Closed (K.arcs N) (K.lpTable N)) : ∃ dep, K.IsTimetable N dep ∧
      ∀ k, (K.blockArr N dep k .ci 0 0 (K.block k) : ℤ) ≤ (K.lpTable N .snk).unbotD 0 :=
  hK.exists_isTimetable_of_feasible (h.feasible (hK.lpTable_ne_bot h).1) (by simp [lpTable_src])

theorem Valid.exists_isTimetable_iff_noPosCycle (hK : K.Valid) :
    (∃ dep, K.IsTimetable N dep) ↔ NoPosCycle (K.arcs N) :=
  ⟨fun ⟨_, h⟩ => h.feasible_pot.noPosCycle,
    fun h =>
      let ⟨dep, hdep, _⟩ := hK.exists_isTimetable_of_closed (closed_dist_of_noPosCycle h _)
      ⟨dep, hdep⟩⟩

/-- A valid configuration has a timetable iff its table is closed, which is decidable. -/
theorem Valid.exists_isTimetable_iff_closed (hK : K.Valid) :
    (∃ dep, K.IsTimetable N dep) ↔ Closed (K.arcs N) (K.lpTable N) :=
  ⟨fun ⟨_, h⟩ => h.closed_lpTable,
    fun h => let ⟨dep, hdep, _⟩ := hK.exists_isTimetable_of_closed h; ⟨dep, hdep⟩⟩

/-- The sink value is at most the latest arrival of every timetable. -/
theorem IsTimetable.lpTable_snk_le {dep : Fin r × ℕ → ℕ} (h : K.IsTimetable N dep) :
    ((K.lpTable N .snk).unbotD 0).toNat ≤ K.arrival N dep := by
  have hx := h.feasible_pot
  rcases eq_bot_or_coe (K.lpTable N .snk) with hz | ⟨z, hz⟩
  · simp [hz]
  · have := hx.dist_le hz
    simp only [pot] at this
    rw [hz, WithBot.unbotD_coe]
    omega

/-- The makespan is the value that the Bellman–Ford iteration computes. -/
theorem Valid.makespan_eq_makespanLP (hK : K.Valid) : K.makespan N = K.makespanLP N := by
  unfold makespanLP
  split_ifs with hc
  · refine le_antisymm ?_ (le_iInf (f := fun d : {dep // K.IsTimetable N dep} =>
      (K.arrival N d.1 : WithTop ℕ)) fun d => WithTop.coe_le_coe.mpr d.2.lpTable_snk_le)
    obtain ⟨dep, hdep, harr⟩ := hK.exists_isTimetable_of_closed hc
    refine hdep.makespan_le.trans (WithTop.coe_le_coe.mpr ?_)
    unfold arrival
    refine Finset.sup_le (α := ℕ) fun k _ => ?_
    simpa using Int.toNat_le_toNat (harr k)
  · have : IsEmpty {dep // K.IsTimetable N dep} := ⟨fun d => hc d.2.closed_lpTable⟩
    exact iInf_of_empty _

/-- A finite makespan is the largest weight of a walk from the source to the sink. -/
theorem Valid.isGreatest_weight_of_makespan_eq (hK : K.Valid) (hp : 0 < p) {M : ℕ}
    (h : K.makespan N = M) :
    IsGreatest {w | ∃ l, IsWalk (K.arcs N) .src l .snk ∧ weight l = w} (M : ℤ) := by
  obtain ⟨dep, hdep, harr⟩ := K.exists_isTimetable_of_makespan_eq h
  have hc := hdep.closed_lpTable
  have hA := (hK.exists_isTimetable_iff_noPosCycle).mp ⟨dep, hdep⟩
  obtain ⟨z, hz⟩ := WithBot.ne_bot_iff_exists.mp ((hK.lpTable_ne_bot hc).2 hp)
  rw [hK.makespan_eq_makespanLP] at h
  simp only [makespanLP, hc, ↓reduceIte, ← hz, WithBot.unbotD_coe] at h
  have hM : z.toNat = M := WithTop.coe_injective h
  obtain ⟨dep', -, harr'⟩ := hK.exists_isTimetable_of_closed hc
  have h0 := harr' ⟨0, hp⟩
  rw [← hz, WithBot.unbotD_coe] at h0
  have hzM : z = M := by omega
  exact (dist_eq_coe_iff_isGreatest hA).mp (hzM ▸ hz.symm)

end ThreadConfig

end ZenoFront
