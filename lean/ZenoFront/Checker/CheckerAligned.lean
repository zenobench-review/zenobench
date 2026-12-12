/-
Copyright (c) 2026 the authors.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import ZenoFront.Checker.CheckerV2
public import ZenoFront.Aligned.AlignedDomination

/-!
# The v2 checker under the hub triangles (T)

Soundness of `Cert2.check` for certificates listing `T+AL` or `T`, and for the `price` bound.
Kept apart from CheckerV2.lean so that the other checkers do not import the alignment proof.
-/

@[expose] public section

namespace ZenoFront

namespace Cert2

variable (C : Cert2)

/-- An accepted certificate that lists `T+AL` has aligned durations. -/
theorem network_aligned_of_check (h : C.check = true)
    (hAL : C.assumptions.contains "T+AL" = true) (dc : Fin C.n → Fin C.n → ℕ) :
    (C.network dc).Aligned :=
  (C.aligned_iff dc).mp (C.aligned_of_check h hAL)

/-- If `check` accepts a certificate listing `T+AL`, its points are the Pareto front under (T). -/
theorem check_sound_aligned (h : C.check = true) (hAL : C.assumptions.contains "T+AL" = true)
    (dc : Fin C.n → Fin C.n → ℕ) (hT : (C.network dc).ATriHub2) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front :=
  C.check_sound_of_schedDominated h dc (fun _ =>
    schedDominated_of_aligned hT (C.network_aligned_of_check h hAL dc) (C.le_of_check h))
    fun _ => hT

theorem check_sound_aligned_ATri (h : C.check = true)
    (hAL : C.assumptions.contains "T+AL" = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hT : (C.network dc).ATri) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front :=
  C.check_sound_aligned h hAL dc hT.hub2

/-- Accepted certificates list the Pareto front under the assumptions they list. -/
theorem check_sound_listed (h : C.check = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hA : C.assumptions.contains "A1-NS" = true → (C.network dc).A1NS)
    (hT : C.assumptions.contains "T+AL" = true → (C.network dc).ATriHub2)
    (hW : C.assumptions.contains "T" = true → (C.network dc).ATriHub2) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front := by
  by_cases hAL : C.assumptions.contains "T+AL" = true
  · exact C.check_sound_aligned h hAL dc (hT hAL)
  · exact C.check_sound h (Bool.eq_false_iff.mpr hAL) dc hA hW

/-- Accepted certificates list the Pareto front under (T), and (A1-NS) if listed. -/
theorem check_sound_price (h : C.check = true) (dc : Fin C.n → Fin C.n → ℕ)
    (hT : (C.network dc).ATriHub2)
    (hA : C.assumptions.contains "A1-NS" = true → (C.network dc).A1NS) :
    IsParetoFront (achievable (C.network dc) C.c C.t C.p) C.front :=
  C.check_sound_listed h dc hA (fun _ => hT) fun _ => hT

end Cert2

end ZenoFront
