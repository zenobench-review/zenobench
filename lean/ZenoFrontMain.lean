import ZenoFront.Solver.Solver
import ZenoFront.NoHandover.NoHandover
import ZenoFront.Checker.Parse

/-!
# `zeno-front`: the verified symmetric solver

`lake exe zeno-front [--no-handover] FILE` prints the Pareto front of the instance in the header of
`FILE`. The parser is not verified.
-/

open ZenoFront Parse

/-- The instance header. -/
def instanceHeader : ParseM (Σ _ : ℕ, ℕ × ℕ × Array ℕ × Array ℕ × Array ℕ) := do
  match ← get with
  | (_, tok :: _) :: rest => if tok == "zeno-certificate" then set rest
  | _ => pure ()
  let (num, head) ← nextLine "instance" (some 4)
  let n ← number num (head.getD 1 "")
  let t ← number num (head.getD 2 "")
  let p ← number num (head.getD 3 "")
  let d ← numbers "d" n
  let dbar ← numbers "dbar" n
  let c ← numbers "c" n
  return ⟨n, t, p, d, dbar, c⟩

def main (args : List String) : IO UInt32 := do
  let parsed : Option (Bool × String) := match args with
    | [file] => some (false, file)
    | ["--no-handover", file] => some (true, file)
    | _ => none
  let some (noHandover, file) := parsed | do
    IO.eprintln "usage: zeno-front [--no-handover] FILE"
    return 64
  let text ← IO.FS.readFile file
  match (instanceHeader.run (tokenize text)).map Prod.fst with
  | .error e =>
    IO.eprintln s!"error: {e}"
    return 1
  | .ok ⟨n, t, p, d, dbar, c⟩ =>
    if !(1 ≤ p && p ≤ t) then
      IO.eprintln "error: the solver needs 1 ≤ p ≤ t"
      return 1
    if noHandover then
      let front := solveFrontNH (n := n) (fun i => d.getD i.val 0 + dbar.getD i.val 0)
        (fun i => c.getD i.val 0) t p
      for (cost, makespan) in front.reverse do
        IO.println s!"{cost} {makespan}"
      return 0
    if d != dbar then
      IO.eprintln "error: the solver needs symmetric durations (d = dbar)"
      return 1
    let front := solveFront (n := n) (fun i => d.getD i.val 0) (fun i => c.getD i.val 0) t p
    for (cost, makespan) in front.reverse do
      IO.println s!"{cost} {makespan}"
    return 0
