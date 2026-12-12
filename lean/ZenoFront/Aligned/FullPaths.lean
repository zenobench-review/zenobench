/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Aligned.NormalForm
public import ZenoFront.Aligned.HubTimes
public import Mathlib.Data.List.GetD

/-!
# Arrows and full paths

Passengers link the segment of their first leg to that of their last leg; full paths follow these
arrows from `C_I` to `C_G`.
-/

@[expose] public section

namespace ZenoFront

open Finset

open Classical in
noncomputable def chooseD {α : Sort*} (P : α → Prop) (d : α) : α :=
  if h : ∃ a, P a then h.choose else d

theorem chooseD_spec {α : Sort*} {P : α → Prop} {d : α} (h : ∃ a, P a) : P (chooseD P d) := by
  simp only [chooseD, h, ↓reduceDIte]
  exact h.choose_spec

variable {n t p : ℕ} {ι : Type}

namespace LegSys

variable {L : LegSys n t p ι} {N : Network n}

/-- A chain from `a` to `z` follows the plane all the way or up to a hand-off. -/
theorem OK.fwd_handOff (h : L.OK N) {a z : ι} (hr : Reach L.cnext a z) :
    Reach L.step a z ∨ ∃ b b', Reach L.cnext a b ∧ Reach L.step a b ∧ L.cnext b = some b' ∧
      L.succ b ≠ some b' := by
  induction hr using Relation.ReflTransGen.head_induction_on with
  | refl => exact Or.inl .refl
  | @head a' c hac _ ih =>
    by_cases hs : L.succ a' = some c
    · have hstep : L.step a' = some c := by
        obtain ⟨x, hx, -⟩ := h.cnext_ok _ _ hac
        exact L.step_eq_some.mpr ⟨⟨x, hx⟩, hs⟩
      rcases ih with ih | ⟨b, b', h₁, h₂, h₃, h₄⟩
      · exact Or.inl (Relation.ReflTransGen.head hstep ih)
      · exact Or.inr ⟨b, b', Relation.ReflTransGen.head hac h₁,
          Relation.ReflTransGen.head hstep h₂, h₃, h₄⟩
    · exact Or.inr ⟨a', c, .refl, .refl, hac, hs⟩

/-- A chain from `a` to `z` follows the plane all the way or from a hand-off on. -/
theorem OK.bwd_handOff (h : L.OK N) {a z : ι} (hr : Reach L.cnext a z) :
    Reach L.step a z ∨ ∃ b b', Reach L.cnext a b ∧ L.cnext b = some b' ∧ L.succ b ≠ some b' ∧
      Reach L.step b' z := by
  induction hr with
  | refl => exact Or.inl .refl
  | @tail y z' hay hyz ih =>
    by_cases hs : L.succ y = some z'
    · have hstep : L.step y = some z' := by
        obtain ⟨x, hx, -⟩ := h.cnext_ok _ _ hyz
        exact L.step_eq_some.mpr ⟨⟨x, hx⟩, hs⟩
      rcases ih with ih | ⟨b, b', h₁, h₂, h₃, h₄⟩
      · exact Or.inl (ih.tail hstep)
      · exact Or.inr ⟨b, b', h₁, h₂, h₃, h₄.tail hstep⟩
    · exact Or.inr ⟨y, z', hay, hyz, hs, .refl⟩

variable (L) in
/-- A hand-off of `π` whose first leg lies in the segment of the first leg of `π`. -/
def HandR (π : Fin t) (b b' : ι) : Prop :=
  Reach L.cnext (L.first π) b ∧ Reach L.step (L.first π) b ∧ L.cnext b = some b' ∧
    L.succ b ≠ some b'

variable (L) in
/-- A hand-off of `π` whose second leg lies in the segment of the last leg of `π`. -/
def HandF (π : Fin t) (b b' : ι) : Prop :=
  Reach L.cnext (L.first π) b ∧ L.cnext b = some b' ∧ L.succ b ≠ some b' ∧
    Reach L.step b' (L.last π)

variable (L) in
noncomputable def linkR (s : ι) : ι × ι :=
  chooseD (fun q : ι × ι => ∃ π, L.first π = s ∧ L.HandR π q.1 q.2) (s, s)

variable (L) in
noncomputable def linkF (s : ι) : ι × ι :=
  chooseD (fun q : ι × ι => ∃ π, L.first π = s ∧ L.HandF π q.1 q.2) (s, s)

variable [Fintype ι]

theorem OK.linkR_spec (h : L.OK N) {π : Fin t} (hne : L.seg (L.first π) ≠ some (L.last π)) :
    L.HandR π (L.linkR (L.first π)).1 (L.linkR (L.first π)).2 := by
  have hex : ∃ q : ι × ι, ∃ π', L.first π' = L.first π ∧ L.HandR π' q.1 q.2 := by
    obtain ⟨hr, -, hcg⟩ := h.last_spec π
    rcases h.fwd_handOff hr with hstep | ⟨b, b', h₁, h₂, h₃, h₄⟩
    · exact absurd (h.seg_of_reach (by simp [IsStart, h.first_ci π]) hstep
        (by simp [IsEnd, hcg])) hne
    · exact ⟨(b, b'), π, rfl, h₁, h₂, h₃, h₄⟩
  obtain ⟨π', hπ', hH⟩ := chooseD_spec (d := (L.first π, L.first π)) hex
  obtain rfl := h.first_inj hπ'
  exact hH

theorem OK.linkF_spec (h : L.OK N) {π : Fin t} (hne : L.seg (L.first π) ≠ some (L.last π)) :
    L.HandF π (L.linkF (L.first π)).1 (L.linkF (L.first π)).2 := by
  have hex : ∃ q : ι × ι, ∃ π', L.first π' = L.first π ∧ L.HandF π' q.1 q.2 := by
    obtain ⟨hr, -, hcg⟩ := h.last_spec π
    rcases h.bwd_handOff hr with hstep | ⟨b, b', h₁, h₂, h₃, h₄⟩
    · exact absurd (h.seg_of_reach (by simp [IsStart, h.first_ci π]) hstep
        (by simp [IsEnd, hcg])) hne
    · exact ⟨(b, b'), π, rfl, h₁, h₂, h₃, h₄⟩
  obtain ⟨π', hπ', hH⟩ := chooseD_spec (d := (L.first π, L.first π)) hex
  obtain rfl := h.first_inj hπ'
  exact hH

/-! ### Arrows -/

/-- `arrow s = s'` when a passenger rides from the start `s` to the end of the segment of `s'`. -/
noncomputable def OK.arrow (h : L.OK N) : ι ≃. ι :=
  pequivOfRel (fun s s' => ∃ π, L.first π = s ∧ L.seg s' = some (L.last π))
    (fun _ _ _ ⟨π, hπ, h₁⟩ ⟨π', hπ', h₂⟩ => by
      obtain rfl := h.first_inj (hπ.trans hπ'.symm)
      exact L.seg.inj h₁ h₂)
    (fun _ _ _ ⟨π, hπ, h₁⟩ ⟨π', hπ', h₂⟩ => by
      obtain rfl := h.last_inj (Option.some.inj (h₁.symm.trans h₂))
      exact hπ.symm.trans hπ')

variable {h : L.OK N} {s s' s₀ s₁ : ι}

theorem OK.arrow_eq_some :
    h.arrow s = some s' ↔ ∃ π, L.first π = s ∧ L.seg s' = some (L.last π) :=
  pequivOfRel_eq_some

theorem OK.arrow_eq_none_of_cg (hs : (L.leg s).src = .cg) : h.arrow s = none := by
  rw [Option.eq_none_iff_forall_ne_some]
  intro s' hs'
  obtain ⟨π, rfl, -⟩ := h.arrow_eq_some.mp hs'
  rw [h.first_ci π] at hs
  cases hs

theorem OK.arrow_symm_eq_none_of_ci {e : ι} (hse : L.seg s = some e)
    (he : (L.leg e).dst = .ci) : h.arrow.symm s = none := by
  rw [Option.eq_none_iff_forall_ne_some]
  intro s' hs'
  obtain ⟨π, -, hπ⟩ := h.arrow_eq_some.mp (h.arrow.eq_some_iff.mp hs')
  obtain rfl : e = L.last π := Option.some.inj (hse.symm.trans hπ)
  rw [(h.last_spec π).2.2] at he
  cases he

/-! ### Full paths -/

/-- A segment from `C_I` to `C_I` whose arrows lead to a segment that starts in `C_G`. -/
def OK.FullHead (h : L.OK N) (s₀ : ι) : Prop :=
  (L.leg s₀).src = .ci ∧ (∃ e, L.seg s₀ = some e ∧ (L.leg e).dst = .ci) ∧
    ∃ z, Reach h.arrow s₀ z ∧ (L.leg z).src = .cg

noncomputable def OK.path (h : L.OK N) (s₀ : ι) : List ι := walk h.arrow s₀

noncomputable def OK.len (h : L.OK N) (s₀ : ι) : ℕ := (h.path s₀).length

noncomputable def OK.nth (h : L.OK N) (s₀ : ι) (i : ℕ) : ι := (h.path s₀).getD i s₀

def OK.OnFull (h : L.OK N) (s : ι) : Prop := ∃ s₀, h.FullHead s₀ ∧ Reach h.arrow s₀ s

def OK.EndsBbar (h : L.OK N) (s : ι) : Prop := ∃ z, Reach h.arrow s z ∧ (L.leg z).src = .cg

theorem OK.FullHead.source (hF : h.FullHead s₀) : h.arrow.symm s₀ = none := by
  obtain ⟨-, ⟨e, hse, he⟩, -⟩ := hF
  exact h.arrow_symm_eq_none_of_ci hse he

theorem OK.FullHead.onTrack (hF : h.FullHead s₀) : OnTrack h.arrow s₀ :=
  onTrack_of_source hF.source

theorem OK.nth_eq_getElem {i : ℕ} (hi : i < h.len s₀) : h.nth s₀ i = (h.path s₀)[i] :=
  List.getD_eq_getElem _ _ hi

theorem OK.FullHead.len_pos (hF : h.FullHead s₀) : 0 < h.len s₀ := walk_length_pos hF.onTrack

theorem OK.FullHead.nth_zero (hF : h.FullHead s₀) : h.nth s₀ 0 = s₀ := by
  rw [h.nth_eq_getElem hF.len_pos]
  exact walk_getElem_zero hF.onTrack

theorem OK.FullHead.mem_path (hF : h.FullHead s₀) : s ∈ h.path s₀ ↔ Reach h.arrow s₀ s :=
  mem_walk hF.onTrack

theorem OK.FullHead.reach_nth (hF : h.FullHead s₀) {i : ℕ} (hi : i < h.len s₀) :
    Reach h.arrow s₀ (h.nth s₀ i) := by
  rw [h.nth_eq_getElem hi]
  exact hF.mem_path.mp (List.getElem_mem hi)

theorem OK.FullHead.exists_nth (hF : h.FullHead s₀) (hs : Reach h.arrow s₀ s) :
    ∃ i, i < h.len s₀ ∧ h.nth s₀ i = s := by
  obtain ⟨i, hi, he⟩ := List.mem_iff_getElem.mp (hF.mem_path.mpr hs)
  exact ⟨i, hi, (h.nth_eq_getElem hi).trans he⟩

theorem OK.FullHead.arrow_nth (hF : h.FullHead s₀) {i : ℕ} (hi : i + 1 < h.len s₀) :
    h.arrow (h.nth s₀ i) = some (h.nth s₀ (i + 1)) := by
  rw [h.nth_eq_getElem hi, h.nth_eq_getElem (Nat.lt_of_succ_lt hi)]
  exact walk_getElem_succ hF.onTrack hi

theorem OK.FullHead.nth_inj (hF : h.FullHead s₀) {i j : ℕ} (hi : i < h.len s₀)
    (hj : j < h.len s₀) (he : h.nth s₀ i = h.nth s₀ j) : i = j := by
  rw [h.nth_eq_getElem hi, h.nth_eq_getElem hj] at he
  exact ((walk_nodup hF.onTrack).getElem_inj_iff).mp he

theorem OK.FullHead.exists_pax (hF : h.FullHead s₀) {i : ℕ} (hi : i + 1 < h.len s₀) :
    ∃ π, L.first π = h.nth s₀ i ∧ L.seg (h.nth s₀ (i + 1)) = some (L.last π) :=
  h.arrow_eq_some.mp (hF.arrow_nth hi)

theorem OK.FullHead.src_last (hF : h.FullHead s₀) :
    (L.leg (h.nth s₀ (h.len s₀ - 1))).src = .cg := by
  obtain ⟨z, hz, hcg⟩ := hF.2.2
  obtain ⟨i, hi, rfl⟩ := hF.exists_nth hz
  have hlast : i + 1 = h.len s₀ := by
    by_contra hne
    have := hF.arrow_nth (i := i) (by omega)
    rw [h.arrow_eq_none_of_cg hcg] at this
    cases this
  have : h.len s₀ - 1 = i := by omega
  rw [this]
  exact hcg

theorem OK.FullHead.two_le_len (hF : h.FullHead s₀) : 2 ≤ h.len s₀ := by
  by_contra hlt
  have hlen : h.len s₀ - 1 = 0 := by omega
  have := hF.src_last
  rw [hlen, hF.nth_zero, hF.1] at this
  cases this

theorem OK.FullHead.src_nth (hF : h.FullHead s₀) {i : ℕ} (hi : i + 1 < h.len s₀) :
    (L.leg (h.nth s₀ i)).src = .ci := by
  obtain ⟨π, hπ, -⟩ := hF.exists_pax hi
  rw [← hπ]
  exact h.first_ci π

theorem OK.FullHead.unique (hF : h.FullHead s₀) (hF' : h.FullHead s₁) {i j : ℕ}
    (hi : i < h.len s₀) (hj : j < h.len s₁) (he : h.nth s₀ i = h.nth s₁ j) :
    s₀ = s₁ ∧ i = j := by
  have h₁ := hF.reach_nth hi
  have h₂ := hF'.reach_nth hj
  rw [he] at h₁
  obtain rfl : s₀ = s₁ := by
    rcases h₁.total_left h₂ with hr | hr
    · exact hr.eq_of_source hF'.source
    · exact (hr.eq_of_source hF.source).symm
  exact ⟨rfl, hF.nth_inj hi hj he⟩

theorem OK.FullHead.onFull_nth (hF : h.FullHead s₀) {i : ℕ} (hi : i < h.len s₀) :
    h.OnFull (h.nth s₀ i) :=
  ⟨s₀, hF, hF.reach_nth hi⟩

theorem OK.OnFull.exists_nth (hs : h.OnFull s) :
    ∃ s₀ i, h.FullHead s₀ ∧ i < h.len s₀ ∧ h.nth s₀ i = s := by
  obtain ⟨s₀, hF, hr⟩ := hs
  obtain ⟨i, hi, he⟩ := hF.exists_nth hr
  exact ⟨s₀, i, hF, hi, he⟩

theorem OK.endsBbar_of_arrow (ha : h.arrow s = some s') : h.EndsBbar s ↔ h.EndsBbar s' := by
  constructor
  · rintro ⟨z, hz, hcg⟩
    have hne : s ≠ z := by
      rintro rfl
      rw [h.arrow_eq_none_of_cg hcg] at ha
      cases ha
    obtain ⟨c, hc, hcz⟩ := hz.exists_succ hne
    obtain rfl : c = s' := Option.some.inj (hc.symm.trans ha)
    exact ⟨z, hcz, hcg⟩
  · rintro ⟨z, hz, hcg⟩
    exact ⟨z, Relation.ReflTransGen.head ha hz, hcg⟩

theorem OK.onFull_of_arrow (ha : h.arrow s = some s') : h.OnFull s ↔ h.OnFull s' := by
  constructor
  · rintro ⟨s₀, hF, hr⟩
    exact ⟨s₀, hF, hr.tail ha⟩
  · rintro ⟨s₀, hF, hr⟩
    have hne : s₀ ≠ s' := by
      rintro rfl
      rw [← h.arrow.eq_some_iff, hF.source] at ha
      cases ha
    obtain ⟨c, hc, hcs⟩ := hr.exists_pred hne
    obtain rfl : c = s := h.arrow.inj hcs ha
    exact ⟨s₀, hF, hc⟩

theorem OK.dst_cg_of_endsBbar {e : ι} (hs : (L.leg s).src = .ci) (hse : L.seg s = some e)
    (hE : h.EndsBbar s) (hnF : ¬ h.OnFull s) : (L.leg e).dst = .cg := by
  have hend := h.seg_isEnd hse
  unfold IsEnd at hend
  rcases hd : (L.leg e).dst with _ | x | _
  · exact absurd ⟨s, ⟨hs, ⟨e, hse, hd⟩, hE⟩, .refl⟩ hnF
  · simp [hd] at hend
  · rfl

noncomputable def OK.head (h : L.OK N) (s : ι) : ι :=
  chooseD (fun s₀ => h.FullHead s₀ ∧ Reach h.arrow s₀ s) s

variable [DecidableEq ι]

noncomputable def OK.idx (h : L.OK N) (s : ι) : ℕ := (h.path (h.head s)).idxOf s

theorem OK.OnFull.head_spec (hs : h.OnFull s) :
    h.FullHead (h.head s) ∧ h.idx s < h.len (h.head s) ∧ h.nth (h.head s) (h.idx s) = s := by
  obtain ⟨hF, hr⟩ := chooseD_spec (d := s) hs
  have hmem : s ∈ h.path (h.head s) := hF.mem_path.mpr hr
  have hlt : h.idx s < h.len (h.head s) := List.idxOf_lt_length_of_mem hmem
  exact ⟨hF, hlt, (h.nth_eq_getElem hlt).trans (List.getElem_idxOf hlt)⟩

theorem OK.FullHead.head_nth (hF : h.FullHead s₀) {i : ℕ} (hi : i < h.len s₀) :
    h.head (h.nth s₀ i) = s₀ ∧ h.idx (h.nth s₀ i) = i := by
  obtain ⟨hF', hlt, he⟩ := (hF.onFull_nth hi).head_spec
  obtain ⟨h₁, h₂⟩ := hF'.unique hF hlt hi he
  exact ⟨h₁, h₂⟩

end LegSys

end ZenoFront
