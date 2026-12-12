/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Solver.Solver

/-!
# The step count of the link-forest DP

With a step counter (a step is a minimum-loop iteration or a table cell), the link-forest DP takes
a number of steps polynomial in `n`, `t`, `p` and `T`, and the scan of every level gives the front.
-/

@[expose] public section

namespace ZenoFront

open Finset

variable {n p : ℕ}

/-! ### Counted loops -/

/-- `minUpToAux` with a step counter. -/
def minUpToCAux (f : ℕ → WithTop ℕ × ℕ) : ℕ → WithTop ℕ × ℕ → WithTop ℕ × ℕ
  | 0, acc => acc
  | u + 1, acc => minUpToCAux f u (min acc.1 (f u).1, acc.2 + (f u).2 + 1)

/-- `minUpTo` with a step counter: `min_{i < u} f i`, one step per iteration plus the body's. -/
def minUpToC (f : ℕ → WithTop ℕ × ℕ) (u : ℕ) : WithTop ℕ × ℕ := minUpToCAux f u (⊤, 0)

theorem minUpToCAux_fst (f : ℕ → WithTop ℕ × ℕ) : ∀ (u : ℕ) (acc : WithTop ℕ × ℕ),
    (minUpToCAux f u acc).1 = minUpToAux (fun i => (f i).1) u acc.1
  | 0, _ => rfl
  | u + 1, acc => by rw [minUpToCAux, minUpToCAux_fst f u]; rfl

theorem minUpToCAux_snd (f : ℕ → WithTop ℕ × ℕ) : ∀ (u : ℕ) (acc : WithTop ℕ × ℕ),
    (minUpToCAux f u acc).2 = acc.2 + ∑ i ∈ range u, ((f i).2 + 1)
  | 0, _ => by simp [minUpToCAux]
  | u + 1, acc => by
    rw [minUpToCAux, minUpToCAux_snd f u, Finset.sum_range_succ]
    simp only
    omega

@[simp] theorem minUpToC_fst (f : ℕ → WithTop ℕ × ℕ) (u : ℕ) :
    (minUpToC f u).1 = minUpTo (fun i => (f i).1) u :=
  minUpToCAux_fst f u _

theorem minUpToC_snd_le {f : ℕ → WithTop ℕ × ℕ} {u B : ℕ} (h : ∀ i < u, (f i).2 + 1 ≤ B) :
    (minUpToC f u).2 ≤ u * B := by
  rw [minUpToC, minUpToCAux_snd, zero_add]
  calc ∑ i ∈ range u, ((f i).2 + 1) ≤ ∑ _i ∈ range u, B :=
        Finset.sum_le_sum fun i hi => h i (Finset.mem_range.mp hi)
    _ = u * B := by simp

/-- `minList` with a step counter. -/
def minListC {β : Type} (l : List β) (f : β → WithTop ℕ × ℕ) : WithTop ℕ × ℕ :=
  l.foldr (fun b acc => (min (f b).1 acc.1, (f b).2 + 1 + acc.2)) (⊤, 0)

@[simp] theorem minListC_fst {β : Type} (f : β → WithTop ℕ × ℕ) :
    ∀ l : List β, (minListC l f).1 = minList l fun b => (f b).1
  | [] => rfl
  | b :: l => by
    change min (f b).1 (minListC l f).1 = min (f b).1 (minList l fun b => (f b).1)
    rw [minListC_fst f l]

theorem minListC_snd_le {β : Type} {f : β → WithTop ℕ × ℕ} {B : ℕ} :
    ∀ {l : List β}, (∀ b ∈ l, (f b).2 + 1 ≤ B) → (minListC l f).2 ≤ l.length * B
  | [], _ => by simp [minListC]
  | b :: l, h => by
    change (f b).2 + 1 + (minListC l f).2 ≤ (l.length + 1) * B
    have := minListC_snd_le fun b' hb' => h b' (List.mem_cons_of_mem b hb')
    have := h b List.mem_cons_self
    rw [add_mul, one_mul]
    omega

/-- `Array.ofFn` with a step counter: one step per cell plus the steps of its computation. -/
def ofFnC {α : Type} {m : ℕ} (f : Fin m → α × ℕ) : Array α × ℕ :=
  (Array.ofFn fun i => (f i).1, ∑ i, ((f i).2 + 1))

@[simp] theorem ofFnC_fst {α : Type} {m : ℕ} (f : Fin m → α × ℕ) :
    (ofFnC f).1 = Array.ofFn fun i => (f i).1 := rfl

theorem ofFnC_snd_le {α : Type} {m : ℕ} {f : Fin m → α × ℕ} {B : ℕ}
    (h : ∀ i, (f i).2 + 1 ≤ B) : (ofFnC f).2 ≤ m * B := by
  calc ∑ i, ((f i).2 + 1) ≤ ∑ _i : Fin m, B := Finset.sum_le_sum fun i _ => h i
    _ = m * B := by simp

/-- `buildLayers` with a step counter: the steps of every layer. -/
def buildLayersC {α : Type} (f : (ℕ → α) → ℕ → α × ℕ) (dflt : α) : ℕ → Array α × ℕ
  | 0 => (#[(f (fun _ => dflt) 0).1], (f (fun _ => dflt) 0).2)
  | q + 1 =>
    let a := buildLayersC f dflt q
    let r := f (fun i => a.1.getD i dflt) (q + 1)
    (a.1.push r.1, a.2 + r.2)

theorem buildLayersC_fst {α : Type} (f : (ℕ → α) → ℕ → α × ℕ) (dflt : α) :
    ∀ q, (buildLayersC f dflt q).1 = buildLayers (fun look i => (f look i).1) dflt q
  | 0 => rfl
  | q + 1 => by simp only [buildLayersC, buildLayers, buildLayersC_fst f dflt q]

theorem buildLayersC_snd_le {α : Type} (f : (ℕ → α) → ℕ → α × ℕ) (dflt : α) {B : ℕ} :
    ∀ q, (∀ look i, i ≤ q → (f look i).2 ≤ B) → (buildLayersC f dflt q).2 ≤ (q + 1) * B
  | 0, h => by simpa [buildLayersC] using h _ 0 le_rfl
  | q + 1, h => by
    have ih := buildLayersC_snd_le f dflt q fun look i hi => h look i (by omega)
    have := h (fun i => (buildLayersC f dflt q).1.getD i dflt) (q + 1) le_rfl
    simp only [buildLayersC]
    rw [add_mul, one_mul]
    omega

/-- `x ≤ k·y` gives `x + 1 ≤ (k + 1)·y` when `y ≥ 1`. -/
theorem succ_le_succ_mul {x k y : ℕ} (h : x ≤ k * y) (hy : 1 ≤ y) : x + 1 ≤ (k + 1) * y := by
  rw [add_mul, one_mul]
  omega

theorem minListC_succ_le {β : Type} {f : β → WithTop ℕ × ℕ} {l : List β} {N B : ℕ}
    (h : ∀ b ∈ l, (f b).2 + 1 ≤ B) (hl : l.length ≤ N) (hB : 1 ≤ B) :
    (minListC l f).2 + 1 ≤ (N + 1) * B :=
  succ_le_succ_mul ((minListC_snd_le h).trans (Nat.mul_le_mul_right B hl)) hB

theorem ofFnC_succ_le {α : Type} {m : ℕ} {f : Fin m → α × ℕ} {B : ℕ} (h : ∀ i, (f i).2 + 1 ≤ B)
    (hB : 1 ≤ B) : (ofFnC f).2 + 1 ≤ (m + 1) * B :=
  succ_le_succ_mul (ofFnC_snd_le h) hB

theorem one_le_of_ne_zero' {x : ℕ} (h : x ≠ 0) : 1 ≤ x := Nat.one_le_iff_ne_zero.mpr h

/-- The innermost loops have bodies of no steps. -/
theorem minUpToC_const_snd_le {g : ℕ → WithTop ℕ} {u : ℕ} :
    (minUpToC (fun i => (g i, 0)) u).2 ≤ u := by
  simpa using minUpToC_snd_le (f := fun i => (g i, 0)) (u := u) (B := 1) fun _ _ => le_rfl

/-! ### The link-forest DP with a step counter -/

namespace TreeData

variable (D : TreeData n)

/-- `chEntry` with a step counter. -/
def chEntryC (look : ℕ → TLayer) (q τ j : ℕ) : WithTop ℕ × ℕ :=
  if q = 0 then ((if τ = 0 ∧ j = 0 then 0 else ⊤), 0) else
    minUpToC (fun q₁ =>
      let A := (look (q - 1 - q₁)).1
      let B := (look q₁).2
      minListC D.reps fun b =>
        if D.d b ≤ τ then
          let row := A.getD (τ - D.d b) #[]
          let srow := B.getD b #[]
          minUpToC (fun j₁ =>
            (row.getD (j - 1 - j₁) ⊤ + (D.c b : WithTop ℕ) + srow.getD j₁ ⊤, 0)) j
        else (⊤, 0)) q

/-- `subEntry` with a step counter. -/
def subEntryC (ch : Array (Array (WithTop ℕ))) (b : Fin n) (j₁ : ℕ) : WithTop ℕ × ℕ :=
  let r := minUpToC (fun τ =>
    if D.d b + τ ≤ D.T then
      let row := ch.getD τ #[]
      minUpToC (fun j₂ => (if (j₁ - 1 - j₂) % 2 = 1 then
        row.getD j₂ ⊤ + D.G (j₁ - 1 - j₂) (D.T - D.d b - τ) else ⊤, 0)) j₁
    else (⊤, 0)) (D.T + 1)
  ((D.c b : WithTop ℕ) + r.1, r.2)

/-- `chArr` with a step counter. -/
def chArrC (look : ℕ → TLayer) (q : ℕ) : Array (Array (WithTop ℕ)) × ℕ :=
  ofFnC (m := D.T + 1) fun τ => ofFnC (m := D.S + 1) fun j => D.chEntryC look q τ j

/-- `subArr` with a step counter; the membership test `b ∈ reps` scans the list of labels. -/
def subArrC (ch : Array (Array (WithTop ℕ))) : Array (Array (WithTop ℕ)) × ℕ :=
  ofFnC (m := n) fun b =>
    if b ∈ D.reps then
      let r := ofFnC (m := D.S + 1) fun j₁ => D.subEntryC ch b j₁
      (r.1, D.reps.length + r.2)
    else (#[], D.reps.length)

/-- `layer` with a step counter. -/
def layerC (look : ℕ → TLayer) (q : ℕ) : TLayer × ℕ :=
  let ch := D.chArrC look q
  let sb := D.subArrC ch.1
  ((ch.1, sb.1), ch.2 + sb.2)

/-- `layers` with a step counter. -/
def layersC (Q : ℕ) : Array TLayer × ℕ := buildLayersC D.layerC (#[], #[]) Q

/-- `rootEntry` with a step counter. -/
def rootEntryC (ch : Array (Array (WithTop ℕ))) (j : ℕ) : WithTop ℕ × ℕ :=
  minUpToC (fun τ =>
    let row := ch.getD τ #[]
    minUpToC (fun j₂ => (if (j - j₂) % 2 = 1 then row.getD j₂ ⊤ + D.G (j - j₂) (D.T - τ) else ⊤,
      0)) (j + 1)) (D.T + 1)

/-- `roots` with a step counter. -/
def rootsC (L : Array TLayer) (P : ℕ) : Array (Array (WithTop ℕ)) × ℕ :=
  ofFnC (m := P) fun q => ofFnC (m := D.S + 1) fun j => D.rootEntryC (L.getD q (#[], #[])).1 j

/-- `forEntry` with a step counter. -/
def forEntryC (R : Array (Array (WithTop ℕ))) (look : ℕ → Array (WithTop ℕ)) (P' J : ℕ) :
    WithTop ℕ × ℕ :=
  if P' = 0 then ((if J = 0 then 0 else ⊤), 0) else
    minUpToC (fun q =>
      let prev := look (P' - 1 - q)
      let rrow := R.getD q #[]
      minUpToC (fun j => (prev.getD (J - j) ⊤ + rrow.getD j ⊤, 0)) (J + 1)) P'

/-- `forLayer` with a step counter. -/
def forLayerC (R : Array (Array (WithTop ℕ))) (look : ℕ → Array (WithTop ℕ)) (P' : ℕ) :
    Array (WithTop ℕ) × ℕ :=
  ofFnC (m := D.S + 1) fun J => forEntryC R look P' J

/-- `value` with a step counter: the value of the DP for `P` planes and its number of steps. -/
def valueC (P : ℕ) : WithTop ℕ × ℕ :=
  let L := D.layersC (P - 1)
  let R := D.rootsC L.1 P
  let F := buildLayersC (D.forLayerC R.1) #[] P
  ((F.1.getD P #[]).getD D.S ⊤, L.2 + R.2 + F.2)

/-! #### The counted tables are the tables -/

theorem chEntryC_fst (look : ℕ → TLayer) (q τ j : ℕ) :
    (D.chEntryC look q τ j).1 = D.chEntry look q τ j := by
  unfold chEntryC chEntry
  by_cases hq : q = 0
  · simp only [hq, ite_true]
  · rw [ite_eq_right hq, ite_eq_right hq, minUpToC_fst]
    congr 1
    funext q₁
    dsimp only
    rw [minListC_fst]
    congr 1
    funext b
    split_ifs
    · simp
    · rfl

theorem subEntryC_fst (ch : Array (Array (WithTop ℕ))) (b : Fin n) (j₁ : ℕ) :
    (D.subEntryC ch b j₁).1 = D.subEntry ch b j₁ := by
  unfold subEntryC subEntry
  dsimp only
  rw [minUpToC_fst]
  congr 2
  funext τ
  split_ifs
  · simp
  · rfl

theorem chArrC_fst (look : ℕ → TLayer) (q : ℕ) : (D.chArrC look q).1 = D.chArr look q := by
  simp [chArrC, chArr, chEntryC_fst]

theorem subArrC_fst (ch : Array (Array (WithTop ℕ))) : (D.subArrC ch).1 = D.subArr ch := by
  unfold subArrC subArr
  rw [ofFnC_fst]
  congr 1
  funext b
  split_ifs
  · simp [subEntryC_fst]
  · rfl

theorem layerC_fst (look : ℕ → TLayer) (q : ℕ) : (D.layerC look q).1 = D.layer look q := by
  simp [layerC, layer, chArrC_fst, subArrC_fst]

theorem layersC_fst (Q : ℕ) : (D.layersC Q).1 = D.layers Q := by
  rw [layersC, buildLayersC_fst]
  congr 1
  funext look q
  exact D.layerC_fst look q

theorem rootEntryC_fst (ch : Array (Array (WithTop ℕ))) (j : ℕ) :
    (D.rootEntryC ch j).1 = D.rootEntry ch j := by
  simp [rootEntryC, rootEntry]

theorem rootsC_fst (L : Array TLayer) (P : ℕ) : (D.rootsC L P).1 = D.roots L P := by
  simp [rootsC, roots, rootEntryC_fst]

theorem forEntryC_fst (R : Array (Array (WithTop ℕ))) (look : ℕ → Array (WithTop ℕ)) (P' J : ℕ) :
    (forEntryC R look P' J).1 = forEntry R look P' J := by
  unfold forEntryC forEntry
  by_cases hP : P' = 0
  · simp only [hP, ite_true]
  · rw [ite_eq_right hP, ite_eq_right hP, minUpToC_fst]
    congr 1
    funext q
    dsimp only
    rw [minUpToC_fst]

theorem forLayerC_fst (R : Array (Array (WithTop ℕ))) (look : ℕ → Array (WithTop ℕ)) (P' : ℕ) :
    (D.forLayerC R look P').1 = D.forLayer R look P' := by
  simp [forLayerC, forLayer, forEntryC_fst]

theorem valueC_fst (P : ℕ) : (D.valueC P).1 = D.value P := by
  simp only [valueC, value, layersC_fst, rootsC_fst, buildLayersC_fst]
  congr 4
  funext look P'
  exact D.forLayerC_fst _ look P'

end TreeData

/-! #### The number of steps of each table -/

namespace TreeData

variable (D : TreeData n)

theorem chEntryC_snd_le (hR : D.reps.length ≤ n) (look : ℕ → TLayer) (q τ : ℕ) {j : ℕ}
    (hj : j ≤ D.S) : (D.chEntryC look q τ j).2 ≤ q * ((n + 1) * (D.S + 1)) := by
  unfold chEntryC
  by_cases hq : q = 0
  · simp [hq]
  rw [ite_eq_right hq]
  refine minUpToC_snd_le fun q₁ _ => ?_
  dsimp only
  refine minListC_succ_le (fun b _ => ?_) hR (by omega)
  split_ifs
  · have := minUpToC_const_snd_le (g := fun j₁ =>
      (((look (q - 1 - q₁)).1.getD (τ - D.d b) #[]).getD (j - 1 - j₁) ⊤ + (D.c b : WithTop ℕ) +
        (((look q₁).2.getD b #[]).getD j₁ ⊤))) (u := j)
    omega
  · simp

theorem chArrC_snd_le (hR : D.reps.length ≤ n) (look : ℕ → TLayer) (q : ℕ) :
    (D.chArrC look q).2 ≤ (D.T + 1) * ((D.S + 2) * ((q + 1) * ((n + 1) * (D.S + 1)))) := by
  refine ofFnC_snd_le fun τ => ?_
  refine ofFnC_succ_le (fun j => ?_) (one_le_of_ne_zero' (by positivity))
  exact succ_le_succ_mul (D.chEntryC_snd_le hR look q τ (by omega))
    (one_le_of_ne_zero' (by positivity))

theorem subEntryC_snd_le (ch : Array (Array (WithTop ℕ))) (b : Fin n) {j₁ : ℕ} (hj : j₁ ≤ D.S) :
    (D.subEntryC ch b j₁).2 ≤ (D.T + 1) * (D.S + 1) := by
  unfold subEntryC
  dsimp only
  refine minUpToC_snd_le fun τ _ => ?_
  split_ifs
  · have := minUpToC_const_snd_le (g := fun j₂ => if (j₁ - 1 - j₂) % 2 = 1 then
      (ch.getD τ #[]).getD j₂ ⊤ + D.G (j₁ - 1 - j₂) (D.T - D.d b - τ) else ⊤) (u := j₁)
    omega
  · simp

theorem subArrC_snd_le (hR : D.reps.length ≤ n) (ch : Array (Array (WithTop ℕ))) :
    (D.subArrC ch).2 ≤ n * ((n + 1) * ((D.T + 1) * (D.S + 2) * (D.S + 2))) := by
  refine ofFnC_snd_le fun b => ?_
  have hrow : (ofFnC (m := D.S + 1) fun j₁ => D.subEntryC ch b j₁).2 ≤
      (D.S + 1) * ((D.T + 1) * (D.S + 2)) := by
    refine ofFnC_snd_le fun j₁ => ?_
    have := D.subEntryC_snd_le ch b (j₁ := j₁) (by omega)
    have h : (D.T + 1) * (D.S + 2) = (D.T + 1) * (D.S + 1) + (D.T + 1) := by ring
    omega
  have key : n + 1 + (D.S + 1) * ((D.T + 1) * (D.S + 2)) ≤
      (n + 1) * ((D.T + 1) * (D.S + 2) * (D.S + 2)) := by
    have h₁ : 0 < (D.T + 1) * (D.S + 2) := by positivity
    have h₂ : (D.S + 1) * ((D.T + 1) * (D.S + 2)) ≤ (n + 1) * ((D.S + 1) * ((D.T + 1) * (D.S + 2))) :=
      Nat.le_mul_of_pos_left _ (by omega)
    have h₃ : n + 1 ≤ (n + 1) * ((D.T + 1) * (D.S + 2)) := Nat.le_mul_of_pos_right _ h₁
    have h₄ : (n + 1) * ((D.T + 1) * (D.S + 2) * (D.S + 2)) =
        (n + 1) * ((D.S + 1) * ((D.T + 1) * (D.S + 2))) + (n + 1) * ((D.T + 1) * (D.S + 2)) := by
      ring
    omega
  split_ifs
  · dsimp only
    omega
  · dsimp only
    have : 0 ≤ (D.S + 1) * ((D.T + 1) * (D.S + 2)) := Nat.zero_le _
    omega

/-- The bound of one level: `(P + 1)² (n + 1)² (T + 1) (S + 2)²`. -/
def levelBound (n P S T : ℕ) : ℕ := (P + 1) ^ 2 * (n + 1) ^ 2 * (T + 1) * (S + 2) ^ 2

theorem layerC_snd_le (hR : D.reps.length ≤ n) {P : ℕ} (look : ℕ → TLayer) {q : ℕ} (hq : q ≤ P) :
    (D.layerC look q).2 ≤ 2 * ((P + 1) * (n + 1) ^ 2 * (D.T + 1) * (D.S + 2) ^ 2) := by
  have h₁ := D.chArrC_snd_le hR look q
  have h₂ := D.subArrC_snd_le hR (D.chArrC look q).1
  have h₁' : (D.T + 1) * ((D.S + 2) * ((q + 1) * ((n + 1) * (D.S + 1)))) ≤
      (P + 1) * (n + 1) ^ 2 * (D.T + 1) * (D.S + 2) ^ 2 := by
    calc (D.T + 1) * ((D.S + 2) * ((q + 1) * ((n + 1) * (D.S + 1))))
        ≤ (D.T + 1) * ((D.S + 2) * ((P + 1) * ((n + 1) ^ 2 * (D.S + 2)))) := by
          gcongr
          · nlinarith
          · omega
      _ = (P + 1) * (n + 1) ^ 2 * (D.T + 1) * (D.S + 2) ^ 2 := by ring
  have h₂' : n * ((n + 1) * ((D.T + 1) * (D.S + 2) * (D.S + 2))) ≤
      (P + 1) * (n + 1) ^ 2 * (D.T + 1) * (D.S + 2) ^ 2 := by
    calc n * ((n + 1) * ((D.T + 1) * (D.S + 2) * (D.S + 2)))
        ≤ (n + 1) * ((n + 1) * ((D.T + 1) * (D.S + 2) * (D.S + 2))) := by gcongr; omega
      _ ≤ (P + 1) * ((n + 1) * ((n + 1) * ((D.T + 1) * (D.S + 2) * (D.S + 2)))) :=
          Nat.le_mul_of_pos_left _ (by omega)
      _ = (P + 1) * (n + 1) ^ 2 * (D.T + 1) * (D.S + 2) ^ 2 := by ring
  calc (D.layerC look q).2 = (D.chArrC look q).2 + (D.subArrC (D.chArrC look q).1).2 := rfl
    _ ≤ (P + 1) * (n + 1) ^ 2 * (D.T + 1) * (D.S + 2) ^ 2 +
        (P + 1) * (n + 1) ^ 2 * (D.T + 1) * (D.S + 2) ^ 2 :=
        Nat.add_le_add (h₁.trans h₁') (h₂.trans h₂')
    _ = 2 * ((P + 1) * (n + 1) ^ 2 * (D.T + 1) * (D.S + 2) ^ 2) := by ring

theorem layersC_snd_le (hR : D.reps.length ≤ n) (P : ℕ) :
    (D.layersC (P - 1)).2 ≤ 2 * levelBound n P D.S D.T := by
  have := buildLayersC_snd_le D.layerC (#[], #[]) (P - 1) fun look i hi =>
    D.layerC_snd_le hR (P := P) look (by omega)
  calc (D.layersC (P - 1)).2
      ≤ (P - 1 + 1) * (2 * ((P + 1) * (n + 1) ^ 2 * (D.T + 1) * (D.S + 2) ^ 2)) := this
    _ ≤ (P + 1) * (2 * ((P + 1) * (n + 1) ^ 2 * (D.T + 1) * (D.S + 2) ^ 2)) := by
        gcongr
        omega
    _ = 2 * levelBound n P D.S D.T := by unfold levelBound; ring

theorem rootEntryC_snd_le (ch : Array (Array (WithTop ℕ))) {j : ℕ} (hj : j ≤ D.S) :
    (D.rootEntryC ch j).2 ≤ (D.T + 1) * (D.S + 2) := by
  refine minUpToC_snd_le fun τ _ => ?_
  have := minUpToC_const_snd_le (g := fun j₂ => if (j - j₂) % 2 = 1 then
    (ch.getD τ #[]).getD j₂ ⊤ + D.G (j - j₂) (D.T - τ) else ⊤) (u := j + 1)
  dsimp only
  omega

theorem rootsC_snd_le (L : Array TLayer) (P : ℕ) :
    (D.rootsC L P).2 ≤ 2 * levelBound n P D.S D.T := by
  have h : (D.rootsC L P).2 ≤ P * ((D.S + 2) * ((D.T + 1) * (D.S + 2) + 1)) := by
    refine ofFnC_snd_le fun q => ?_
    refine ofFnC_succ_le (fun j => ?_) (by omega)
    have := D.rootEntryC_snd_le (L.getD q (#[], #[])).1 (j := j) (by omega)
    omega
  refine h.trans ?_
  have h₁ : (D.T + 1) * (D.S + 2) + 1 ≤ 2 * ((D.T + 1) * (D.S + 2)) := by
    have : 0 < (D.T + 1) * (D.S + 2) := by positivity
    omega
  have hP : P ≤ (P + 1) ^ 2 * (n + 1) ^ 2 :=
    calc P ≤ P + 1 := by omega
      _ ≤ (P + 1) ^ 2 := Nat.le_self_pow two_ne_zero _
      _ ≤ (P + 1) ^ 2 * (n + 1) ^ 2 := Nat.le_mul_of_pos_right _ (by positivity)
  calc P * ((D.S + 2) * ((D.T + 1) * (D.S + 2) + 1))
      ≤ (P + 1) ^ 2 * (n + 1) ^ 2 * ((D.S + 2) * (2 * ((D.T + 1) * (D.S + 2)))) :=
        Nat.mul_le_mul hP (Nat.mul_le_mul_left _ h₁)
    _ = 2 * levelBound n P D.S D.T := by unfold levelBound; ring

theorem forEntryC_snd_le (R : Array (Array (WithTop ℕ))) (look : ℕ → Array (WithTop ℕ))
    (P' : ℕ) {J S : ℕ} (hJ : J ≤ S) : (forEntryC R look P' J).2 ≤ P' * (S + 2) := by
  unfold forEntryC
  by_cases hP : P' = 0
  · simp [hP]
  rw [ite_eq_right hP]
  refine minUpToC_snd_le fun q _ => ?_
  have := minUpToC_const_snd_le (g := fun j =>
    (look (P' - 1 - q)).getD (J - j) ⊤ + (R.getD q #[]).getD j ⊤) (u := J + 1)
  dsimp only
  omega

theorem forLayersC_snd_le (R : Array (Array (WithTop ℕ))) (P : ℕ) :
    (buildLayersC (D.forLayerC R) #[] P).2 ≤ levelBound n P D.S D.T := by
  have h := buildLayersC_snd_le (D.forLayerC R) #[] (B := (D.S + 1) * ((P + 1) * (D.S + 2))) P
    fun look P' hP' => by
      refine ofFnC_snd_le fun J => ?_
      exact succ_le_succ_mul ((forEntryC_snd_le R look P' (S := D.S) (by omega)).trans
        (Nat.mul_le_mul_right _ (by omega))) (by omega) |>.trans (by gcongr)
  refine h.trans ?_
  calc (P + 1) * ((D.S + 1) * ((P + 1) * (D.S + 2)))
      ≤ (P + 1) * ((D.S + 2) * ((P + 1) * (D.S + 2))) := by gcongr; omega
    _ = (P + 1) ^ 2 * 1 * 1 * (D.S + 2) ^ 2 := by ring
    _ ≤ levelBound n P D.S D.T :=
        Nat.mul_le_mul (Nat.mul_le_mul (Nat.mul_le_mul_left _
          (one_le_of_ne_zero' (by positivity))) (by omega)) le_rfl

/-- The DP takes at most `5 (P + 1)² (n + 1)² (T + 1) (S + 2)²` steps. -/
theorem valueC_snd_le (hR : D.reps.length ≤ n) (P : ℕ) :
    (D.valueC P).2 ≤ 5 * levelBound n P D.S D.T := by
  have h₁ := D.layersC_snd_le hR P
  have h₂ := D.rootsC_snd_le (D.layersC (P - 1)).1 P
  have h₃ := D.forLayersC_snd_le (D.rootsC (D.layersC (P - 1)).1 P).1 P
  simp only [valueC]
  omega

end TreeData

/-! ### One level -/

/-- The link labels with a step counter: `n²` steps for the representatives, `n²` to list them. -/
def repListC (d c : Fin n → ℕ) : List (Fin n) × ℕ :=
  let img := (List.finRange n).map (domRep d c)
  ((List.finRange n).filter fun b => decide (b ∈ img), n * n + n * n)

theorem repListC_fst (d c : Fin n → ℕ) : (repListC d c).1 = repList d c := by
  simp only [repListC, repList]
  congr 1
  funext b
  simp [domReps]

theorem length_repList_le (d c : Fin n → ℕ) : (repList d c).length ≤ n :=
  (List.length_filter_le _ _).trans (List.length_finRange).le

/-- The link-forest DP at level `T` with a step counter, the link labels included. -/
def treeBoundSteps (d c : Fin n → ℕ) (p s Tmax : ℕ) (table : Array (Array (WithTop ℕ))) (T : ℕ) :
    WithTop ℕ × ℕ :=
  if T ≤ Tmax then
    let R := repListC d c
    let v := TreeData.valueC ⟨d, c, R.1, fun m τ => (table.getD m #[]).getD τ ⊤, T, s⟩ p
    (v.1, R.2 + v.2)
  else (0, 0)

theorem treeBoundSteps_value (d c : Fin n → ℕ) (p s Tmax : ℕ) (table : Array (Array (WithTop ℕ)))
    (T : ℕ) : (treeBoundSteps d c p s Tmax table T).1 = treeBoundAt d c p s Tmax table T := by
  unfold treeBoundSteps treeBoundAt
  split_ifs
  · simp only [repListC_fst]
    exact TreeData.valueC_fst _ p
  · rfl

/-- The value of the counted DP is `E(T)` at every level `T ≤ Tmax`. -/
theorem treeBoundSteps_eq_minCost (d c : Fin n → ℕ) {p t Tmax T : ℕ} (hp : 1 ≤ p)
    (hT : T ≤ Tmax) :
    (treeBoundSteps d c p (2 * t - p) Tmax (oneplaneTable d c Tmax (2 * t - p)) T).1 =
      minCost d c t p T := by
  rw [treeBoundSteps_value, treeBoundAt_eq_minCost d c hp hT]

theorem sq_le_levelBound (n P S T : ℕ) : (n + 1) ^ 2 ≤ TreeData.levelBound n P S T := by
  unfold TreeData.levelBound
  calc (n + 1) ^ 2 = 1 * (n + 1) ^ 2 * 1 * 1 := by ring
    _ ≤ (P + 1) ^ 2 * (n + 1) ^ 2 * (T + 1) * (S + 2) ^ 2 :=
      Nat.mul_le_mul (Nat.mul_le_mul (Nat.mul_le_mul (one_le_of_ne_zero' (by positivity)) le_rfl)
        (by omega)) (one_le_of_ne_zero' (by positivity))

/-- One level takes at most `7 (p + 1)² (n + 1)² (T + 1) (s + 2)²` steps. -/
theorem treeBoundSteps_le_levelBound (d c : Fin n → ℕ) (p s Tmax : ℕ)
    (table : Array (Array (WithTop ℕ))) (T : ℕ) :
    (treeBoundSteps d c p s Tmax table T).2 ≤ 7 * TreeData.levelBound n p s T := by
  unfold treeBoundSteps
  split_ifs
  · have hR : (repListC d c).1.length ≤ n := by rw [repListC_fst]; exact length_repList_le d c
    have hv := TreeData.valueC_snd_le
      ⟨d, c, (repListC d c).1, fun m τ => (table.getD m #[]).getD τ ⊤, T, s⟩ hR p
    have hsq := sq_le_levelBound n p s T
    have hnn : n * n ≤ (n + 1) ^ 2 := by rw [sq]; exact Nat.mul_le_mul (by omega) (by omega)
    change n * n + n * n + _ ≤ _
    change _ ≤ 5 * TreeData.levelBound n p s T at hv
    omega
  · exact Nat.zero_le _

/-- `P(n, t, p, T) = 30 (n + 1)² (p + 1)² (t + 1)² (T + 1)`. -/
def stepBound (n t p T : ℕ) : ℕ := 30 * (n + 1) ^ 2 * (p + 1) ^ 2 * (t + 1) ^ 2 * (T + 1)

theorem levelBound_le (n t p T : ℕ) :
    7 * TreeData.levelBound n p (2 * t - p) T + 2 * (t + 1) * (n + 1) ≤ stepBound n t p T := by
  have h₁ : 7 * TreeData.levelBound n p (2 * t - p) T ≤
      28 * ((n + 1) ^ 2 * (p + 1) ^ 2 * (t + 1) ^ 2 * (T + 1)) := by
    calc 7 * TreeData.levelBound n p (2 * t - p) T
        ≤ 7 * ((p + 1) ^ 2 * (n + 1) ^ 2 * (T + 1) * (2 * (t + 1)) ^ 2) := by
          unfold TreeData.levelBound
          gcongr
          omega
      _ = 28 * ((n + 1) ^ 2 * (p + 1) ^ 2 * (t + 1) ^ 2 * (T + 1)) := by ring
  have h₂ : 2 * (t + 1) * (n + 1) ≤ 2 * ((n + 1) ^ 2 * (p + 1) ^ 2 * (t + 1) ^ 2 * (T + 1)) := by
    calc 2 * (t + 1) * (n + 1) = 2 * ((n + 1) * 1 * (t + 1) * 1) := by ring
      _ ≤ 2 * ((n + 1) ^ 2 * (p + 1) ^ 2 * (t + 1) ^ 2 * (T + 1)) := by
        gcongr
        · exact Nat.le_self_pow two_ne_zero _
        · exact one_le_of_ne_zero' (by positivity)
        · exact Nat.le_self_pow two_ne_zero _
        · omega
  have h₃ : stepBound n t p T = 30 * ((n + 1) ^ 2 * (p + 1) ^ 2 * (t + 1) ^ 2 * (T + 1)) := by
    unfold stepBound
    ring
  omega

/-- One level takes at most `P(n, t, p, T)` steps, whatever the one-plane table. -/
theorem treeBoundSteps_le (d c : Fin n → ℕ) (t p Tmax : ℕ) (table : Array (Array (WithTop ℕ)))
    (T : ℕ) : (treeBoundSteps d c p (2 * t - p) Tmax table T).2 ≤ stepBound n t p T :=
  (treeBoundSteps_le_levelBound d c p _ Tmax table T).trans
    ((Nat.le_add_right _ _).trans (levelBound_le n t p T))

/-! ### The scan of every level -/

/-- `minFin` with a step counter. -/
def minFinC (f : Fin n → WithTop ℕ × ℕ) : WithTop ℕ × ℕ :=
  minUpToC (fun i => if h : i < n then f ⟨i, h⟩ else (⊤, 0)) n

theorem minFinC_fst (f : Fin n → WithTop ℕ × ℕ) : (minFinC f).1 = minFin fun i => (f i).1 := by
  simp only [minFinC, minFin, minUpToC_fst]
  congr 1
  funext i
  split_ifs <;> rfl

/-- `oneplaneNextRow` with a step counter. -/
def oneplaneNextRowC (d c : Fin n → ℕ) (Tmax : ℕ) (row : Array (WithTop ℕ)) :
    Array (WithTop ℕ) × ℕ :=
  ofFnC (m := Tmax + 1) fun T =>
    minFinC fun i => (if d i ≤ (T : ℕ) then (c i : WithTop ℕ) + row.getD (T - d i) ⊤ else ⊤, 0)

/-- `oneplaneTable` with a step counter; the first row costs one step per cell. -/
def oneplaneTableC (d c : Fin n → ℕ) (Tmax : ℕ) : ℕ → Array (Array (WithTop ℕ)) × ℕ
  | 0 => (#[oneplaneRow d c Tmax 0], Tmax + 1)
  | m + 1 =>
    let t := oneplaneTableC d c Tmax m
    let r := oneplaneNextRowC d c Tmax (t.1.back?.getD #[])
    (t.1.push r.1, t.2 + r.2)

theorem oneplaneNextRowC_fst (d c : Fin n → ℕ) (Tmax : ℕ) (row : Array (WithTop ℕ)) :
    (oneplaneNextRowC d c Tmax row).1 = oneplaneNextRow d c Tmax row := by
  simp only [oneplaneNextRowC, oneplaneNextRow, ofFnC_fst, minFinC_fst]

theorem oneplaneTableC_fst (d c : Fin n → ℕ) (Tmax : ℕ) :
    ∀ m, (oneplaneTableC d c Tmax m).1 = oneplaneTable d c Tmax m
  | 0 => rfl
  | m + 1 => by
    simp only [oneplaneTableC, oneplaneTable, oneplaneTableC_fst d c Tmax m, oneplaneNextRowC_fst]

theorem oneplaneNextRowC_snd_le (d c : Fin n → ℕ) (Tmax : ℕ) (row : Array (WithTop ℕ)) :
    (oneplaneNextRowC d c Tmax row).2 ≤ (Tmax + 1) * (n + 1) := by
  refine ofFnC_snd_le fun T => ?_
  have : (minFinC fun i => ((if d i ≤ (T : ℕ) then (c i : WithTop ℕ) + row.getD (T - d i) ⊤
      else ⊤), 0)).2 ≤ n * 1 := by
    refine minUpToC_snd_le fun i _ => ?_
    split_ifs
    simp
  omega

theorem oneplaneTableC_snd_le (d c : Fin n → ℕ) (Tmax : ℕ) :
    ∀ m, (oneplaneTableC d c Tmax m).2 ≤ (m + 1) * ((Tmax + 1) * (n + 1))
  | 0 => by
    change Tmax + 1 ≤ _
    rw [zero_add, one_mul]
    exact Nat.le_mul_of_pos_right _ (by omega)
  | m + 1 => by
    have ih := oneplaneTableC_snd_le d c Tmax m
    have := oneplaneNextRowC_snd_le d c Tmax ((oneplaneTableC d c Tmax m).1.back?.getD #[])
    simp only [oneplaneTableC]
    rw [add_mul, one_mul]
    omega

/-- `scanFront` with a step counter: one step per level plus the steps of `E` at it. -/
def scanFrontC (E : ℕ → WithTop ℕ × ℕ) : ℕ → ℕ → WithTop ℕ → List (ℕ × ℕ) × ℕ
  | _, 0, _ => ([], 0)
  | T, k + 1, prev =>
    if (E T).1 < prev then
      let r := scanFrontC E (T + 1) k (E T).1
      (((E T).1.untopD 0, 2 * T) :: r.1, (E T).2 + 1 + r.2)
    else
      let r := scanFrontC E (T + 1) k prev
      (r.1, (E T).2 + 1 + r.2)

theorem scanFrontC_fst (E : ℕ → WithTop ℕ × ℕ) : ∀ (T k : ℕ) (prev : WithTop ℕ),
    (scanFrontC E T k prev).1 = scanFront (fun T => (E T).1) T k prev
  | _, 0, _ => rfl
  | T, k + 1, prev => by
    simp only [scanFrontC, scanFront]
    split_ifs <;> simp [scanFrontC_fst E (T + 1) k]

theorem scanFrontC_snd_le (E : ℕ → WithTop ℕ × ℕ) {B : ℕ} : ∀ (T k : ℕ) (prev : WithTop ℕ),
    (∀ T', T ≤ T' → T' < T + k → (E T').2 + 1 ≤ B) → (scanFrontC E T k prev).2 ≤ k * B
  | _, 0, _, _ => by simp [scanFrontC]
  | T, k + 1, prev, h => by
    have h₀ := h T le_rfl (by omega)
    have ih₁ := scanFrontC_snd_le E (T + 1) k (E T).1 fun T' h₁ h₂ => h T' (by omega) (by omega)
    have ih₂ := scanFrontC_snd_le E (T + 1) k prev fun T' h₁ h₂ => h T' (by omega) (by omega)
    simp only [scanFrontC]
    rw [add_mul, one_mul]
    split_ifs
    · dsimp only
      omega
    · dsimp only
      omega

/-- The front by scanning the levels `0, …, (2t − p) · d_max`, with a step counter. -/
def scanSteps (d c : Fin n → ℕ) (t p : ℕ) : List (ℕ × ℕ) × ℕ :=
  let s := 2 * t - p
  let Tmax := s * maxDur d
  let G := oneplaneTableC d c Tmax s
  let r := scanFrontC (fun T => treeBoundSteps d c p s Tmax G.1 T) 0 (Tmax + 1) ⊤
  (r.1, G.2 + r.2)

theorem scanSteps_fst (d c : Fin n → ℕ) {t p : ℕ} (hp : 1 ≤ p) (hpt : p ≤ t) :
    (scanSteps d c t p).1 = solveFront d c t p := by
  rw [solveFront_eq d c hp hpt]
  simp only [scanSteps, scanFrontC_fst, oneplaneTableC_fst]
  refine scanFront_congr 0 _ ⊤ fun T _ hT => ?_
  exact treeBoundSteps_eq_minCost d c hp (by omega)

/-- The scan takes at most `(Tmax + 1) · P(n, t, p, Tmax)` steps, `Tmax = (2t − p) · d_max`. -/
theorem scanSteps_le (d c : Fin n → ℕ) (t p : ℕ) :
    (scanSteps d c t p).2 ≤
      ((2 * t - p) * maxDur d + 1) * stepBound n t p ((2 * t - p) * maxDur d) := by
  set Tmax := (2 * t - p) * maxDur d with hTmax
  have hG := oneplaneTableC_snd_le d c Tmax (2 * t - p)
  have hscan := scanFrontC_snd_le (fun T => treeBoundSteps d c p (2 * t - p) Tmax
      (oneplaneTableC d c Tmax (2 * t - p)).1 T)
    (B := 7 * TreeData.levelBound n p (2 * t - p) Tmax + 1) 0 (Tmax + 1) ⊤ fun T _ hT => by
      have := treeBoundSteps_le_levelBound d c p (2 * t - p) Tmax
        (oneplaneTableC d c Tmax (2 * t - p)).1 T
      have hmono : TreeData.levelBound n p (2 * t - p) T ≤
          TreeData.levelBound n p (2 * t - p) Tmax := by
        unfold TreeData.levelBound
        gcongr
        omega
      omega
  have hb := levelBound_le n t p Tmax
  have hG' : (2 * t - p + 1) * ((Tmax + 1) * (n + 1)) + (Tmax + 1) ≤
      (Tmax + 1) * (2 * (t + 1) * (n + 1)) := by
    have : 2 * t - p + 1 ≤ 2 * t + 1 := by omega
    calc (2 * t - p + 1) * ((Tmax + 1) * (n + 1)) + (Tmax + 1)
        ≤ (2 * t + 1) * ((Tmax + 1) * (n + 1)) + (Tmax + 1) * (n + 1) := by
          gcongr
          exact Nat.le_mul_of_pos_right _ (by omega)
      _ = (Tmax + 1) * (2 * (t + 1) * (n + 1)) := by ring
  change (oneplaneTableC d c Tmax (2 * t - p)).2 + (scanFrontC _ 0 (Tmax + 1) ⊤).2 ≤ _
  calc (oneplaneTableC d c Tmax (2 * t - p)).2 + (scanFrontC (fun T => treeBoundSteps d c p
          (2 * t - p) Tmax (oneplaneTableC d c Tmax (2 * t - p)).1 T) 0 (Tmax + 1) ⊤).2
      ≤ (2 * t - p + 1) * ((Tmax + 1) * (n + 1)) +
          (Tmax + 1) * (7 * TreeData.levelBound n p (2 * t - p) Tmax + 1) :=
        Nat.add_le_add hG hscan
    _ = (2 * t - p + 1) * ((Tmax + 1) * (n + 1)) + (Tmax + 1) +
          (Tmax + 1) * (7 * TreeData.levelBound n p (2 * t - p) Tmax) := by ring
    _ ≤ (Tmax + 1) * (2 * (t + 1) * (n + 1)) +
          (Tmax + 1) * (7 * TreeData.levelBound n p (2 * t - p) Tmax) := by gcongr
    _ = (Tmax + 1) * (7 * TreeData.levelBound n p (2 * t - p) Tmax + 2 * (t + 1) * (n + 1)) := by
        ring
    _ ≤ (Tmax + 1) * stepBound n t p Tmax := Nat.mul_le_mul_left _ hb

/-- Under (S) and (A1), with `1 ≤ p ≤ t`, the counted scan gives the Pareto front. -/
theorem scanSteps_isParetoFront {N : Network n} (hS : N.dbar = N.d) (hA1 : N.A1) (c : Fin n → ℕ)
    {t p : ℕ} (hp : 1 ≤ p) (hpt : p ≤ t) :
    IsParetoFront (achievable N c t p) (scanSteps N.d c t p).1 := by
  rw [scanSteps_fst N.d c hp hpt]
  exact solveFront_isParetoFront hS hA1 c hp hpt

end ZenoFront
