import Avalon.Deal

/-!
# Role info, and what players can deduce from it

`Info n` is what a player is handed at the start: their role card plus the
role's info (the fields mirror the dict from `Role.get_info` in Python).

`Told d p i` is the dealer's side: in deal `d`, seat `p` may be handed `i`.
Some info is random (who Uther stalks), so this is a relation, not a function.

`Knows p i φ` is the player's side: φ holds in *every* deal the rules allow
(`WellFormed`) in which seat `p` could have been handed `i`. That is exactly
"seat `p` can prove φ from their info and the rules". It's the standard
possible-worlds definition of knowledge: each such deal is a world the
player can't rule out.
-/

namespace Avalon

/-- What a player is told at the start. Fields a role doesn't get stay empty. -/
structure Info (n : Nat) where
  role : Role                            -- your role card
  seen : List (Fin n) := []              -- Merlin / Percival / Guinevere
  nilrem : Option (Fin n) := none        -- Good players: who Nilrem is
  lover : Option (Fin n) := none         -- Tristan / Iseult (none: unloved)
  stalked : Option (Fin n) := none       -- Uther: a Good player; Ygraine: an Evil one
  evils : List (Fin n) := []             -- Evil: the other Evil players you see
  oberonLurks : Bool := false            -- Evil: "an Oberon is in the game"
  evilRoles : List (Fin n × Role) := []  -- Colgrevance: who has which Evil role
  roleList : List Role := []             -- Galahad: the Evil roles; Arthur: the Good roles
  deriving Repr

/-! ## The rules: who is told what

Each table says, for a viewer's role `v` and another player's role `s`,
whether `v` is told about `s` in that way. -/

open Role

/-- Whether `v`'s `seen` list includes a player with role `s`. -/
def seesRole : Role → Role → Bool
  | merlin, s => (s.team == .evil && s != mordred) || s == lancelot
  | percival, s => s == merlin || s == morgana
  | guinevere, s => s == lancelot || s == arthur || s == maelegant
  | _, _ => false

/-- Whether `v` sees a player with role `s` as a fellow Evil player. Nobody
sees Oberon, but Oberon sees everyone. -/
def seesEvil (v s : Role) : Bool :=
  v.team == .evil && s.team == .evil && (s != oberon || v == oberon)

/-- The role of `v`'s Lover, if `v` is one of the Lovers. -/
def loverOf : Role → Option Role
  | tristan => some iseult
  | iseult => some tristan
  | _ => none

/-- Whether `v` may be told a player with role `s` as their stalked player. -/
def stalks : Role → Role → Bool
  | uther, s => s.team == .good && s != nilrem
  | ygraine, s => s.team == .evil && s != mordred
  | _, _ => false

/-- Whether `v`'s `roleList` counts role `s`. -/
def listsRole : Role → Role → Bool
  | galahad, s => s.team == .evil
  | arthur, s => s.team == .good
  | _, _ => false

section
variable {n : Nat} (d : Deal n) (p : Fin n) (i : Info n)

def SeenOk : Prop := ∀ q, q ∈ i.seen ↔ q ≠ p ∧ seesRole (d p) (d q)

/-- Good players (except Nilrem) are told who Nilrem is. -/
def NilremOk : Prop :=
  ∀ q, i.nilrem = some q ↔ (d p).team = .good ∧ d p ≠ nilrem ∧ q ≠ p ∧ d q = nilrem

def LoverOk : Prop := ∀ q, i.lover = some q ↔ q ≠ p ∧ loverOf (d p) = some (d q)

/-- One stalked player if there's anyone to stalk, else none. -/
def StalkedOk : Prop :=
  (∀ q, i.stalked = some q → q ≠ p ∧ stalks (d p) (d q)) ∧
  (i.stalked = none → ∀ q, q ≠ p → stalks (d p) (d q) = false)

def EvilsOk : Prop := ∀ q, q ∈ i.evils ↔ q ≠ p ∧ seesEvil (d p) (d q)

/-- Evil players other than Oberon are told whether an Oberon is in the game. -/
def OberonOk : Prop :=
  i.oberonLurks = ((d p).team == .evil && d p != oberon && decide (d.has oberon))

/-- Colgrevance sees every other Evil player's role. -/
def EvilRolesOk : Prop :=
  ∀ q r, (q, r) ∈ i.evilRoles ↔ d p = colgrevance ∧ q ≠ p ∧ (d q).team = .evil ∧ d q = r

/-- The listed roles, each as many times as it is dealt. -/
def RoleListOk : Prop := ∀ s, i.roleList.count s = if listsRole (d p) s then d.count s else 0

/-- In deal `d`, seat `p` may be handed info `i`. -/
def Told : Prop :=
  i.role = d p ∧ SeenOk d p i ∧ NilremOk d p i ∧ LoverOk d p i ∧ StalkedOk d p i ∧
  EvilsOk d p i ∧ OberonOk d p i ∧ EvilRolesOk d p i ∧ RoleListOk d p i

end

/-! ## Knowledge -/

section
variable {n : Nat}

/-- A deal that seat `p`, holding info `i`, can't rule out. -/
def Possible (p : Fin n) (i : Info n) (d : Deal n) : Prop := WellFormed d ∧ Told d p i

/-- Seat `p`, holding info `i`, can prove `φ`: it holds in every deal they
can't rule out. -/
def Knows (p : Fin n) (i : Info n) (φ : Deal n → Prop) : Prop :=
  ∀ d, Possible p i d → φ d

end

/-! ## Decidability (so `decide` and a Python checker can evaluate these) -/

section
variable {n : Nat} (d : Deal n) (p : Fin n) (i : Info n)
instance : Decidable (SeenOk d p i) := by unfold SeenOk; infer_instance
instance : Decidable (NilremOk d p i) := by unfold NilremOk; infer_instance
instance : Decidable (LoverOk d p i) := by unfold LoverOk; infer_instance
instance : Decidable (StalkedOk d p i) := by unfold StalkedOk; infer_instance
instance : Decidable (EvilsOk d p i) := by unfold EvilsOk; infer_instance
instance : Decidable (OberonOk d p i) := by unfold OberonOk; infer_instance
instance : Decidable (EvilRolesOk d p i) := by unfold EvilRolesOk; infer_instance
instance : Decidable (RoleListOk d p i) := by unfold RoleListOk; infer_instance
instance : Decidable (Told d p i) := by unfold Told; infer_instance
instance : Decidable (Possible p i d) := by unfold Possible; infer_instance
end

end Avalon
