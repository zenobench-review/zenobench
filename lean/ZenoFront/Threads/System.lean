/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Threads.Config
public import ZenoFront.Aligned.LegSystem

/-!
# Thread systems on legs

Legs with the next leg of their plane, and threads: lists of stops joined by flights or waits
back, from `C_G` to `C_I`, without common stop.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n t p r : ℕ} {ι : Type}

/-- Legs each leaving where the previous one arrives, no earlier, form a route. -/
theorem isRoute_map_of_isChain (leg : ι → Leg n t) : ∀ (a : ι) (L : List ι) (τ : ℕ),
    (a :: L).IsChain (fun x y => (leg x).dst = (leg y).src ∧ (leg x).arr ≤ (leg y).dep) →
    τ ≤ (leg a).dep → IsRoute (leg a).src τ ((a :: L).map leg)
  | a, [], τ, _, hτ => ⟨rfl, hτ, trivial⟩
  | a, b :: L, τ, h, hτ => by
    obtain ⟨⟨hloc, htime⟩, h'⟩ := List.isChain_cons_cons.mp h
    refine ⟨rfl, hτ, ?_⟩
    rw [hloc]
    exact isRoute_map_of_isChain leg b L _ h' htime

/-- A thread system: legs, live legs, next leg of the plane, first legs, and threads. -/
structure ThreadSys (n t p r : ℕ) (ι : Type) where
  leg : ι → Leg n t
  /-- The legs that the planes fly. -/
  live : Finset ι
  /-- The next leg of the plane. -/
  succ : ι ≃. ι
  /-- The first leg of every plane. -/
  start : Fin p → ι
  /-- The threads: lists of stops. -/
  thread : Fin r → List ι

namespace ThreadSys

variable (S : ThreadSys n t p r ι)

/-- A step from `x` to `y`: a flight, or a wait back arriving where the next leg of `x` leaves. -/
def Step (x y : ι) : Prop :=
  S.succ x = some y ∨
    ∃ o, S.succ x = some o ∧ (S.leg y).dst = (S.leg o).src ∧ (S.leg y).arr ≤ (S.leg o).dep

/-- The next leg of `i` leaves where `i` arrives, no earlier. -/
def LinkedAt (i : ι) : Prop :=
  ∀ j, S.succ i = some j → (S.leg i).dst = (S.leg j).src ∧ (S.leg i).arr ≤ (S.leg j).dep

/-- The conditions on a thread system that the moves never break. -/
structure Base (N : Network n) (M : ℕ) : Prop where
  flies : ∀ i ∈ S.live, Flies N (S.leg i)
  /-- The live legs of duration `0` form no closed walk. -/
  pos : ∃ ρ : Loc n → ℕ, ∀ i ∈ S.live,
    (S.leg i).dep < (S.leg i).arr ∨ ρ (S.leg i).src < ρ (S.leg i).dst
  bound : ∀ i ∈ S.live, (S.leg i).arr ≤ M
  succ_live : ∀ i j, S.succ i = some j → i ∈ S.live ∧ j ∈ S.live
  /-- A live leg without next leg arrives in `C_G`. -/
  sink : ∀ i ∈ S.live, S.succ i = none → (S.leg i).dst = .cg
  /-- The live legs without previous leg are the first legs of the planes. -/
  source : ∀ j ∈ S.live, S.succ.symm j = none ↔ ∃ k, S.start k = j
  start_inj : Function.Injective S.start
  start_live : ∀ k, S.start k ∈ S.live
  start_ci : ∀ k, (S.leg (S.start k)).src = .ci
  /-- The elements of a thread are stops. -/
  stop : ∀ κ, ∀ x ∈ S.thread κ, (S.succ x).isSome
  /-- Two consecutive stops of a thread are joined by a step. -/
  chain : ∀ κ, (S.thread κ).IsChain S.Step
  /-- A thread starts at `C_G`. -/
  head : ∀ κ, ∃ x, (S.thread κ).head? = some x ∧ (S.leg x).dst = .cg
  /-- A thread ends at `C_I`: the plane of its last stop leaves from there. -/
  last : ∀ κ, ∃ x o, (S.thread κ).getLast? = some x ∧ S.succ x = some o ∧ (S.leg o).src = .ci
  /-- No stop is in two threads, or twice in one. -/
  nodup : ((List.finRange r).flatMap S.thread).Nodup

/-- A sound thread system: `Base`, and every leg linked to its next leg. -/
structure OK (N : Network n) (M : ℕ) : Prop extends S.Base N M where
  linked : ∀ i, S.LinkedAt i

/-- The central landings of the live legs. -/
def landings : Multiset (Fin n) := ∑ i ∈ S.live, (S.leg i).dst.cities

/-- The number of stops of the threads. -/
def size : ℕ := ∑ κ, (S.thread κ).length

/-- The total time by which the departures of the live legs are before `M`. -/
def slack (M : ℕ) : ℕ := ∑ i ∈ S.live, (M - (S.leg i).dep)

/-- The legs of plane `k`, in order. -/
noncomputable def track [Fintype ι] (k : Fin p) : List ι := walk S.succ (S.start k)

variable {S} {N : Network n} {M : ℕ}

theorem Base.live_of_mem_thread (h : S.Base N M) {κ : Fin r} {x : ι} (hx : x ∈ S.thread κ) :
    x ∈ S.live := by
  obtain ⟨o, ho⟩ := Option.isSome_iff_exists.mp (h.stop κ x hx)
  exact (h.succ_live x o ho).1

theorem Base.thread_nodup (h : S.Base N M) (κ : Fin r) : (S.thread κ).Nodup :=
  (List.nodup_flatMap.mp h.nodup).1 κ (List.mem_finRange κ)

theorem Base.thread_inj (h : S.Base N M) {κ κ' : Fin r} {x : ι} (hx : x ∈ S.thread κ)
    (hx' : x ∈ S.thread κ') : κ = κ' := by
  by_contra hne
  have : Std.Symm (Function.onFun List.Disjoint S.thread) := ⟨fun _ _ h => h.symm⟩
  exact List.disjoint_left.mp ((List.nodup_flatMap.mp h.nodup).2.forall (List.mem_finRange κ)
    (List.mem_finRange κ') hne) hx hx'

theorem Base.dep_le_arr (h : S.Base N M) {i : ι} (hi : i ∈ S.live) :
    (S.leg i).dep ≤ (S.leg i).arr := by
  obtain ⟨τ, -, harr⟩ := h.flies i hi
  omega

theorem rank_le_sum (ρ : Loc n → ℕ) (a : Loc n) :
    ρ a ≤ ρ .ci + ρ .cg + ∑ x : Fin n, ρ (.city x) := by
  rcases a with _ | x | _
  · omega
  · have := Finset.single_le_sum (f := fun x : Fin n => ρ (.city x)) (fun _ _ => Nat.zero_le _)
      (Finset.mem_univ x)
    omega
  · omega

/-- A key that increases along `succ`: the arrival, then the rank of the destination. -/
theorem OK.exists_key (h : S.OK N M) :
    ∃ key : ι → ℕ, ∀ i j, S.succ i = some j → key i < key j := by
  obtain ⟨ρ, hρ⟩ := h.pos
  obtain ⟨B, hB⟩ : ∃ B, ∀ a, ρ a ≤ B := ⟨_, rank_le_sum ρ⟩
  refine ⟨fun i => (S.leg i).arr * (B + 1) + ρ (S.leg i).dst, fun i j hij => ?_⟩
  obtain ⟨hloc, htime⟩ := h.linked i j hij
  have hj := (h.succ_live i j hij).2
  have hle := h.dep_le_arr hj
  have hbi := hB (S.leg i).dst
  beta_reduce
  rcases hρ j hj with hlt | hlt
  · have h₁ : ((S.leg i).arr + 1) * (B + 1) ≤ (S.leg j).arr * (B + 1) :=
      Nat.mul_le_mul_right _ (by omega)
    rw [Nat.add_mul, Nat.one_mul] at h₁
    omega
  · have h₁ : (S.leg i).arr * (B + 1) ≤ (S.leg j).arr * (B + 1) :=
      Nat.mul_le_mul_right _ (by omega)
    rw [hloc] at hbi ⊢
    omega

theorem OK.succ_ne (h : S.OK N M) {i j : ι} (hij : S.succ i = some j) : i ≠ j := by
  obtain ⟨key, hkey⟩ := h.exists_key
  rintro rfl
  exact lt_irrefl _ (hkey i i hij)

/-- Every live leg is on a track: a key increases along `succ`. -/
theorem OK.onTrack (h : S.OK N M) (i : ι) : OnTrack S.succ i := by
  obtain ⟨key, hkey⟩ := h.exists_key
  suffices H : ∀ (a : ℕ) (i : ι), key i = a → OnTrack S.succ i from H _ i rfl
  intro a
  induction a using Nat.strong_induction_on with
  | _ a ih =>
    intro i ha
    cases hj : S.succ.symm i with
    | none => exact onTrack_of_source hj
    | some j =>
      have hji : S.succ j = some i := S.succ.eq_some_iff.mp hj
      have := hkey j i hji
      exact (ih (key j) (by omega) j rfl).step hji

theorem OK.onTrack_start (h : S.OK N M) (k : Fin p) : OnTrack S.succ (S.start k) :=
  h.onTrack _

variable [Fintype ι]

theorem OK.live_of_mem_track (h : S.OK N M) {k : Fin p} {i : ι} (hi : i ∈ S.track k) :
    i ∈ S.live := by
  have hr : Reach S.succ (S.start k) i := (mem_walk (h.onTrack_start k)).mp hi
  rcases Relation.ReflTransGen.cases_tail hr with heq | ⟨j, -, hji⟩
  · rw [heq]
    exact h.start_live k
  · exact (h.succ_live j i hji).2

theorem OK.exists_mem_track (h : S.OK N M) {i : ι} (hi : i ∈ S.live) : ∃ k, i ∈ S.track k := by
  obtain ⟨s, hs, hr⟩ := h.onTrack i
  have hslive : s ∈ S.live := by
    rcases Relation.ReflTransGen.cases_head hr with heq | ⟨j, hsj, -⟩
    · rwa [heq]
    · exact (h.succ_live s j hsj).1
  obtain ⟨k, rfl⟩ := (h.source s hslive).mp hs
  exact ⟨k, (mem_walk (h.onTrack_start k)).mpr hr⟩

theorem OK.track_inj (h : S.OK N M) {k k' : Fin p} {i : ι} (hi : i ∈ S.track k)
    (hi' : i ∈ S.track k') : k = k' :=
  h.start_inj (source_eq_of_mem_walk ((h.source _ (h.start_live k)).mpr ⟨k, rfl⟩)
    ((h.source _ (h.start_live k')).mpr ⟨k', rfl⟩) hi hi')

theorem OK.track_nodup (h : S.OK N M) (k : Fin p) : (S.track k).Nodup :=
  walk_nodup (h.onTrack_start k)

/-- The legs of a plane form a route from `C_I`. -/
theorem OK.isRoute_track (h : S.OK N M) (k : Fin p) :
    IsRoute .ci 0 ((S.track k).map S.leg) := by
  have hon := h.onTrack_start k
  obtain ⟨a, L, hL⟩ := List.exists_cons_of_ne_nil (walk_ne_nil hon)
  have ha : a = S.start k := by
    have := walk_head? hon
    rw [hL] at this
    exact Option.some.inj this
  have hch := walk_isChain hon
  unfold track
  rw [hL] at hch ⊢
  have := isRoute_map_of_isChain S.leg a L 0 (hch.imp fun x y hxy => h.linked x y hxy)
    (Nat.zero_le _)
  have hsrc : (S.leg a).src = .ci := by rw [ha, h.start_ci]
  rwa [hsrc] at this

theorem OK.finalLoc_track (h : S.OK N M) (k : Fin p) :
    finalLoc .ci ((S.track k).map S.leg) = .cg := by
  have hon := h.onTrack_start k
  obtain ⟨z, hz, hnone⟩ := walk_getLast? hon
  have hne : (S.track k).map S.leg ≠ [] := by simpa [track] using walk_ne_nil hon
  rw [finalLoc_eq_getLast _ _ hne, List.getLast_map (by simpa using hne)]
  have hzmem : z ∈ S.track k := List.mem_of_getLast? hz
  have : (S.track k).getLast (by simpa using hne) = z := by
    apply Option.some.inj
    rw [← List.getLast?_eq_some_getLast, ← hz, track]
  rw [this]
  exact h.sink z (h.live_of_mem_track hzmem) hnone

theorem OK.flies_of_mem_track (h : S.OK N M) {k : Fin p} {ℓ : Leg n t}
    (hℓ : ℓ ∈ (S.track k).map S.leg) : Flies N ℓ := by
  obtain ⟨i, hi, rfl⟩ := List.mem_map.mp hℓ
  exact h.flies i (h.live_of_mem_track hi)

end ThreadSys

end ZenoFront
