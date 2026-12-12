/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Checker.CheckerV2
public import ZenoFront.NoHandover.NoHandover

/-!
# The v2 checker on one-plane certificates

`Cert2.checkOdd` verifies the `odd` bound of one-plane certificates; `Cert2.checkOdd_sound` proves
it sound under the hub triangles through `C_I`.
-/

@[expose] public section

namespace ZenoFront

/-- With `p = 1`, no passenger changes plane. -/
theorem noHandover_of_eq_one {n t p : ℕ} (hp : p = 1) (P : Plan n t p) : NoHandover P := by
  subst hp
  exact noHandover_of_one P

namespace Cert2

variable (C : Cert2)

/-- The crossing weight of a city, `w_x = d_x + d̄_x`. -/
def wcross (i : Fin C.n) : ℕ := C.d i + C.dbar i

/-- Whether the certificate lists `H`, the hub triangles through `C_I`. -/
def hubAssumed : Bool := C.assumptions.contains "H"

/-- The `odd` bound below makespan `M`, read from `table` at level `⌊(M − 1)/g⌋`. -/
def oddWith (scale Tmax : ℕ) (table : Array (Array (WithTop ℕ))) (M : ℕ) : WithTop ℕ :=
  relaxedBoundAt C.p C.s Tmax table ((M - 1) / scale)

/-- `b` for `odd`, `0` for the other kinds. -/
def oddKindBound (b : ℕ → WithTop ℕ) : Kind2 → ℕ → WithTop ℕ
  | .odd => b
  | _ => fun _ => 0

/-- The `fastest` kind is `odd` with an infinite bound, or the first makespan is `0`. -/
def fastestOddOK (b : ℕ → WithTop ℕ) : Bool :=
  match C.front.head? with
  | none => false
  | some x => decide (x.2 = 0) || (decide (C.fastest = .odd) && decide (b x.2 = ⊤))

/-- The bound obligations, with the scale, top level and table computed once. -/
def oddBoundsCheck : Bool :=
  let scale := durationScale C.wcross
  let Tmax := C.maxLevel scale
  let wArr := Array.ofFn (n := C.n) fun i => C.wcross i / scale
  let b := C.oddWith scale Tmax (oneplaneTable (fun i => wArr.getD i 0) C.c Tmax C.s)
  C.fastestOddOK b && gapsOK (oddKindBound b) C.front C.gaps

/-- The `odd` bound of the checker, as specified. -/
def oddBound : ℕ → WithTop ℕ :=
  C.oddWith (durationScale C.wcross) (C.maxLevel (durationScale C.wcross))
    (oneplaneTable (scaledDurations C.wcross) C.c (C.maxLevel (durationScale C.wcross)) C.s)

theorem oddBoundsCheck_eq : C.oddBoundsCheck =
    (C.fastestOddOK C.oddBound && gapsOK (oddKindBound C.oddBound) C.front C.gaps) := by
  have hwS : (fun i : Fin C.n => (Array.ofFn (n := C.n) fun i =>
      C.wcross i / durationScale C.wcross).getD i 0) = scaledDurations C.wcross := by
    funext i
    simp [Array.getD_eq_getD_getElem?, scaledDurations]
  simp only [oddBoundsCheck]
  rw [hwS]
  rfl

def checkOdd : Bool :=
  C.headerOK && decide (C.p = 1) && C.hubAssumed && strictlyMonotone C.front && C.plansOK &&
    C.lastOK && C.oddBoundsCheck

/-- An accepted one-plane certificate has one plane: the checker tests it. -/
theorem one_of_checkOdd (h : C.checkOdd = true) : C.p = 1 := by
  simp only [checkOdd, Bool.and_eq_true, decide_eq_true_eq] at h
  exact h.1.1.1.1.1.2

/-- An accepted one-plane certificate lists `H`. -/
theorem hub_of_checkOdd (h : C.checkOdd = true) : C.assumptions.contains "H" = true := by
  simp only [checkOdd, Bool.and_eq_true, hubAssumed] at h
  exact h.1.1.1.1.2

/-- A certificate with two planes or more is rejected. -/
theorem checkOdd_eq_false_of_two_planes (hp : 2 ≤ C.p) : C.checkOdd = false := by
  by_contra h
  have := C.one_of_checkOdd (Bool.not_eq_false _ ▸ h)
  omega

/-- If every plan gives an odd partition, a plan faster than `M` costs at least `oddBound M`. -/
theorem oddBound_le {dc : Fin C.n → Fin C.n → ℕ} {P : Plan C.n C.t C.p}
    (hX : ∃ X : Groups C.n C.p, (∀ k, Odd (X k).card) ∧ size X = 2 * C.t - C.p ∧
      landings X ≤ planLandings P ∧ ∀ k, load (C.network dc).wcross (X k) ≤ planMakespan P)
    {M : ℕ} (hM : planMakespan P < M) : C.oddBound M ≤ (planCost C.c P : WithTop ℕ) := by
  obtain ⟨X, hodd, hsize, hland, hload⟩ := hX
  refine (relaxedBoundAt_le_totalCost (scaledDurations C.wcross) C.c X (fun k => (hodd k).pos)
    hsize fun k => ?_).trans (WithTop.coe_le_coe.mpr ?_)
  · apply load_scaled_le_of_load_le
    have : load C.wcross (X k) ≤ planMakespan P := hload k
    omega
  · rw [totalCost_eq_cost_landings, planCost_eq_cost_planLandings]
    exact cost_mono C.c hland

/-- Accepted certificates list the front wherever every feasible plan gives an odd partition. -/
theorem checkOdd_sound_of_oddPartition (h : C.checkOdd = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hX : ∀ P : Plan C.n C.t C.p, Feasible (C.network dc) P →
      ∃ X : Groups C.n C.p, (∀ k, Odd (X k).card) ∧ size X = 2 * C.t - C.p ∧
        landings X ≤ planLandings P ∧ ∀ k, load (C.network dc).wcross (X k) ≤ planMakespan P) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front := by
  simp only [checkOdd, Bool.and_eq_true] at h
  obtain ⟨⟨⟨⟨⟨⟨hhead, -⟩, -⟩, hmono⟩, hplans⟩, hlast⟩, hbounds⟩ := h
  rw [oddBoundsCheck_eq, Bool.and_eq_true] at hbounds
  obtain ⟨hfast, hgaps⟩ := hbounds
  simp only [headerOK, Bool.and_eq_true, decide_eq_true_eq] at hhead
  obtain ⟨⟨⟨⟨-, -⟩, hpt⟩, -⟩, -⟩ := hhead
  simp only [plansOK, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at hplans
  refine ⟨fun x hx => ?_, fun y hy => ?_, ?_⟩
  · -- Every point is achieved by its plan.
    obtain ⟨P, hPx⟩ := exists_mem_zip_of_mem hplans.1 hx
    obtain ⟨⟨hok, hcost⟩, hmk⟩ := hplans.2 _ hPx
    exact ⟨P, planOK_feasible dc hok, Prod.ext hcost hmk⟩
  · -- Every feasible plan is weakly dominated.
    obtain ⟨P, hP, rfl⟩ := hy
    refine exists_le_of_gapsOK (oddKindBound C.oddBound) _ C.front C.gaps
      (fun g _ M hM => ?_) hgaps (fun x hx => ?_) (fun x hx => ?_)
    · cases g with
      | odd => exact C.oddBound_le (hX P hP) hM
      | _ => exact bot_le
    · rw [Option.mem_def] at hx
      simp only [fastestOddOK, hx, Bool.or_eq_true, Bool.and_eq_true, decide_eq_true_eq] at hfast
      rcases hfast with h0 | ⟨-, htop⟩
      · rw [h0]
        exact Nat.zero_le _
      · by_contra hlt
        push Not at hlt
        have := C.oddBound_le (hX P hP) hlt
        rw [htop] at this
        exact absurd this (by simp)
    · simp only [lastOK] at hlast
      rw [Option.mem_def] at hx
      rw [hx] at hlast
      simp only [decide_eq_true_eq] at hlast
      rw [hlast]
      exact hP.minOf_le_cost_emin C.c hpt
  · -- The points are pairwise incomparable.
    refine (pairwise_of_strictlyMonotone hmono).imp fun {a b} hab => ⟨fun hle => ?_, fun hle => ?_⟩
    · exact absurd (Prod.le_def.mp hle).1 (not_le.mpr hab.2)
    · exact absurd (Prod.le_def.mp hle).2 (not_le.mpr hab.1)

/-- An accepted one-plane certificate has `p ≤ t`. -/
theorem le_of_checkOdd (h : C.checkOdd = true) : C.p ≤ C.t := by
  simp only [checkOdd, headerOK, Bool.and_eq_true, decide_eq_true_eq] at h
  exact h.1.1.1.1.1.1.1.1.2

/-- Accepted certificates list the front for every central table satisfying (H), whatever `d̄`. -/
theorem checkOdd_sound (h : C.checkOdd = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hH : (C.network dc).ATriHub) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front :=
  C.checkOdd_sound_of_oddPartition h dc fun P hP =>
    hP.exists_oddPartition_hub hH (noHandover_of_eq_one (C.one_of_checkOdd h) P)
      (C.le_of_checkOdd h)

theorem checkOdd_sound_hub2 (h : C.checkOdd = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hT : (C.network dc).ATriHub2) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front :=
  C.checkOdd_sound h dc hT.hub

theorem checkOdd_sound_ATri (h : C.checkOdd = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hT : (C.network dc).ATri) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front :=
  C.checkOdd_sound_hub2 h dc hT.hub2

theorem checkOdd_sound_A1NS (h : C.checkOdd = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hA : (C.network dc).A1NS) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front :=
  C.checkOdd_sound_of_oddPartition h dc fun P hP =>
    hP.exists_oddPartition_A1NS hA (noHandover_of_eq_one (C.one_of_checkOdd h) P)
      (C.le_of_checkOdd h)

theorem checkOdd_sound_minimal (h : C.checkOdd = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hH : (C.network dc).ATriHub) (x : ℕ × ℕ) :
    x ∈ C.front ↔ Minimal (· ∈ achievable (C.network dc) C.c C.t C.p) x :=
  (C.checkOdd_sound h dc hH).mem_iff_minimal x

end Cert2

end ZenoFront
