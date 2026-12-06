/-!
# Roles and teams

Stage 1 covers the default rules and every role except Gareth, Balin,
Pellinore, the Questing Beast and Gawain (see `PLAN.md`).

This is written from the rules, not translated from `thavalon/roles.py`:
the point is to have a second, independent statement of the rules.
-/

namespace Avalon

inductive Team where
  | good | evil
  deriving DecidableEq, Repr

inductive Role where
  | merlin | nilrem | percival | galahad | tristan | iseult | uther | arthur
  | lancelot | guinevere | ygraine | servant
  | mordred | morgana | maelegant | agravaine | colgrevance | oberon | minion
  deriving DecidableEq, Repr, Inhabited

namespace Role

def all : List Role :=
  [merlin, nilrem, percival, galahad, tristan, iseult, uther, arthur, lancelot, guinevere,
   ygraine, servant, mordred, morgana, maelegant, agravaine, colgrevance, oberon, minion]

theorem mem_all (r : Role) : r ∈ all := by cases r <;> simp [all]

/-- `∀ r : Role, P r` can be decided by trying every role. This is what lets
`by decide` prove statements about all roles. -/
instance decForall (P : Role → Prop) [DecidablePred P] : Decidable (∀ r, P r) :=
  decidable_of_iff (∀ r ∈ all, P r) ⟨fun h r => h r (mem_all r), fun h r _ => h r⟩

instance decExists (P : Role → Prop) [DecidablePred P] : Decidable (∃ r, P r) :=
  decidable_of_iff (∃ r ∈ all, P r)
    ⟨fun ⟨r, _, h⟩ => ⟨r, h⟩, fun ⟨r, h⟩ => ⟨r, mem_all r, h⟩⟩

def team : Role → Team
  | mordred | morgana | maelegant | agravaine | colgrevance | oberon | minion => .evil
  | _ => .good

/-- Servants and Minions: several players may have them. -/
def generic : Role → Bool
  | servant | minion => true
  | _ => false

/-- The smallest game this role can be in (default rules). Nilrem, Galahad,
Uther and Ygraine only arise from lonely roles, which happens from 7 players
(Ygraine: Guinevere is lonely at any count, but only plays from 7). -/
def minPlayers : Role → Nat
  | nilrem | galahad | uther | guinevere | ygraine | agravaine => 7
  | colgrevance => 10
  | _ => 5

/-- The role's name in the Python code (`str(role)`). -/
def name : Role → String
  | merlin => "Merlin" | nilrem => "Nilrem" | percival => "Percival"
  | galahad => "Galahad" | tristan => "Tristan" | iseult => "Iseult"
  | uther => "Uther" | arthur => "Arthur" | lancelot => "Lancelot"
  | guinevere => "Guinevere" | ygraine => "Ygraine" | servant => "Servant of Camelot"
  | mordred => "Mordred" | morgana => "Morgana" | maelegant => "Maelegant"
  | agravaine => "Agravaine" | colgrevance => "Colgrevance" | oberon => "Oberon"
  | minion => "Minion of Mordred"

def ofName? (s : String) : Option Role := all.find? (·.name == s)

end Role
end Avalon
