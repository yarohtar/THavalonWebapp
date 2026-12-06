import Avalon.Info

/-!
# Examples and exercises: what players can deduce

Two kinds of statement:

* **"p knows φ"** (`Knows p i φ`) means φ holds in every possible deal. You
  prove it for an arbitrary deal: `intro d hd`, then use the rules
  (`WellFormed d`) and the fact that `p` was handed `i` (`Told d p i`).
* **"p doesn't know φ"** (`¬ Knows p i φ`) needs one counterexample: a
  possible deal where φ fails. For a concrete deal, `decide` checks that
  it's possible.

Exercises are left as `sorry`.
-/

namespace Avalon
open Role

/-! ## Example 1: knowledge follows logic -/

/-- Everyone knows their own role. -/
theorem knows_own_role {n : Nat} (p : Fin n) (i : Info n) : Knows p i (fun d => d p = i.role) := by
  intro d ⟨_, hrole, _⟩
  exact hrole.symm

/-- If you know φ and you know φ implies ψ, you know ψ. -/
theorem Knows.mp {n : Nat} {p : Fin n} {i : Info n} {φ ψ : Deal n → Prop}
    (h : Knows p i φ) (himp : Knows p i (fun d => φ d → ψ d)) : Knows p i ψ := by
  intro d hd
  exact himp d hd (h d hd)

/-! ## Example 2: Merlin knows everyone they see is Evil or Lancelot

The usual pattern: take an arbitrary possible deal, pull out the parts of
`Told` you need, then finish with a fact about the tables proved by `decide`. -/

theorem merlin_table : ∀ s, seesRole merlin s = true → s.team = .evil ∨ s = lancelot := by
  decide

theorem merlin_knows_seen {n : Nat} {p q : Fin n} {i : Info n}
    (hr : i.role = merlin) (hq : q ∈ i.seen) :
    Knows p i (fun d => (d q).team = .evil ∨ d q = lancelot) := by
  intro d ⟨_, hrole, hseen, _⟩
  -- in this deal, `p` is Merlin ...
  have hp : d p = merlin := hrole.symm.trans hr
  -- ... and the rules say Merlin's list holds exactly the players Merlin sees
  have hs : seesRole (d p) (d q) = true := ((hseen q).mp hq).2
  rw [hp] at hs
  exact merlin_table (d q) hs

/-! ## Example 3: Percival doesn't know which one is Merlin

A concrete 5-player game. Seat 1 is Percival and sees seats 0 and 2. In
the real deal seat 0 is Merlin, but the deal with Merlin and Morgana
swapped gives Percival the same info, so Percival can't know it. -/

/-- Merlin, Percival, Morgana, Mordred, a Servant. -/
def deal5 : Deal 5 := fun q => [merlin, percival, morgana, mordred, servant][q.val]!

/-- The same with Merlin and Morgana swapped. -/
def deal5' : Deal 5 := fun q => [morgana, percival, merlin, mordred, servant][q.val]!

def percivalInfo : Info 5 := { role := percival, seen := [0, 2] }

/-- This info is what Percival really gets (`decide` checks every rule). -/
example : Possible 1 percivalInfo deal5 := by decide

theorem percival_doesnt_know : ¬ Knows 1 percivalInfo (fun d => d 0 = merlin) := by
  intro h
  have h0 : deal5' 0 = merlin := h deal5' (by decide)
  exact absurd h0 (by decide)

/-! ## Exercises -/

theorem Knows.and {n : Nat} {p : Fin n} {i : Info n} {φ ψ : Deal n → Prop}
    (h1 : Knows p i φ) (h2 : Knows p i ψ) : Knows p i (fun d => φ d ∧ ψ d) := by
  sorry

theorem uther_knows_stalked_good {n : Nat} {p q : Fin n} {i : Info n}
    (hr : i.role = uther) (hq : i.stalked = some q) :
    Knows p i (fun d => (d q).team = .good) := by
  sorry

/-- An Evil player (not Oberon) told there's no Oberon knows that everyone
they don't see as Evil is Good. -/
theorem evil_knows_the_rest_are_good {n : Nat} {p q : Fin n} {i : Info n}
    (hr : i.role.team = .evil) (hno : i.role ≠ oberon) (hlurk : i.oberonLurks = false)
    (hq : q ≠ p) (hnot : q ∉ i.evils) :
    Knows p i (fun d => (d q).team = .good) := by
  sorry

/-- In `deal5`, Merlin (seat 0) doesn't know that seat 3 is Mordred.
Same method as Example 3: find a deal that gives Merlin the same info. -/
theorem merlin_doesnt_know_mordred :
    ¬ Knows (0 : Fin 5) { role := merlin, seen := [2] } (fun d => d 3 = mordred) := by
  sorry

/-- **Harder.** Percival never knows which of the two players they see is
Merlin, in any game. Needs: swapping two seats keeps a deal `WellFormed`
(so you'll want `Deal.count_swap`-style lemmas) and keeps it giving
Percival the same info. -/
theorem percival_never_knows {n : Nat} {p a b : Fin n} {i : Info n} {d : Deal n}
    (hd : Possible p i d) (hr : i.role = percival)
    (ha : a ∈ i.seen) (hb : b ∈ i.seen) (hab : a ≠ b) :
    ¬ Knows p i (fun d => d a = merlin) := by
  sorry

end Avalon
