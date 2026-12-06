import Avalon.Roles

/-!
# Deals

A deal gives every seat a role. Seats are `Fin n` (0 … n-1), in the order
of `AvalonBuilder.players`.

`WellFormed d` says the deal could come out of dealing under the default
rules: the right number of Evil players, each named role at most once,
roles only at player counts where they play, and lonely roles transformed
exactly when they should be. It describes *finished* deals, so a lonely
transformation shows up as "if you see this role, you don't see that one".
-/

namespace Avalon

/-- A deal: the role of every seat. -/
abbrev Deal (n : Nat) := Fin n → Role

/-- Evil players in an `n`-player game (no Gareth or Balin). -/
def numEvils (n : Nat) : Nat :=
  if n ≤ 6 then 2 else if n ≤ 8 then 3 else 4

namespace Deal
variable {n : Nat}

/-- Some seat has role `r`. -/
def has (d : Deal n) (r : Role) : Prop := ∃ q, d q = r

instance (d : Deal n) (r : Role) : Decidable (d.has r) :=
  inferInstanceAs (Decidable (∃ q, d q = r))

/-- How many seats have role `r`. -/
def count (d : Deal n) (r : Role) : Nat := (List.finRange n).countP (fun q => d q == r)

/-- How many seats are Evil. -/
def evils (d : Deal n) : Nat := (List.finRange n).countP (fun q => (d q).team == .evil)

/-- Exchange the roles of seats `a` and `b`. -/
def swap (d : Deal n) (a b : Fin n) : Deal n :=
  fun q => if q = a then d b else if q = b then d a else d q

end Deal

namespace Deal
variable {n : Nat} (d : Deal n)

/-- Named roles are dealt at most once. -/
def Unique : Prop := ∀ a b, a ≠ b → d a = d b → (d a).generic

/-- Every role plays at this player count. -/
def Allowed : Prop := ∀ q, (d q).minPlayers ≤ n

/-- Lonely roles, from 7 players. A transformation is judged on the roles as
dealt: Merlin without Percival → Nilrem; Percival without Merlin and
Morgana → Galahad; a Lover without the other → Uther; at any count,
Guinevere without Lancelot, Arthur and Maelegant → Ygraine. -/
def Lonely : Prop :=
  (d.has .merlin → 7 ≤ n → d.has .percival) ∧
  (d.has .nilrem → ¬d.has .percival ∧ ¬d.has .galahad) ∧
  (d.has .percival → 7 ≤ n → d.has .merlin ∨ d.has .morgana) ∧
  (d.has .galahad → ¬d.has .merlin ∧ ¬d.has .nilrem ∧ ¬d.has .morgana) ∧
  (d.has .tristan → 7 ≤ n → d.has .iseult) ∧
  (d.has .iseult → 7 ≤ n → d.has .tristan) ∧
  (d.has .uther → ¬d.has .tristan ∧ ¬d.has .iseult) ∧
  (d.has .guinevere → d.has .lancelot ∨ d.has .arthur ∨ d.has .maelegant) ∧
  (d.has .ygraine → ¬d.has .lancelot ∧ ¬d.has .arthur ∧ ¬d.has .maelegant)

instance : Decidable d.Unique := by unfold Unique; infer_instance
instance : Decidable d.Allowed := by unfold Allowed; infer_instance
instance : Decidable d.Lonely := by unfold Lonely; infer_instance

end Deal

/-- The deal could come out of dealing under the default rules. -/
def WellFormed {n : Nat} (d : Deal n) : Prop :=
  (5 ≤ n ∧ n ≤ 10) ∧ d.Unique ∧ d.evils = numEvils n ∧ d.Allowed ∧ d.Lonely

instance {n : Nat} (d : Deal n) : Decidable (WellFormed d) := by
  unfold WellFormed; infer_instance

end Avalon
