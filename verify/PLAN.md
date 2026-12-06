# Plan

Each stage is usable on its own. The rule throughout: write the Lean spec
**from the rules pages, not from the Python**, otherwise both share the same
mistakes.

## Stage 1: role info and knowledge, default rules (here now)

- [x] Roles, deals, `WellFormed`, `Info`, `Told`, `Possible`, `Knows`.
- [ ] Exercises in `Examples.lean`.
- [ ] Basic `Deal` lemmas: `has`/`count` after `swap`, and "swapping two
  seats keeps a deal `WellFormed`" (under conditions). Most `¬ Knows`
  proofs about *every* game need these.
- [ ] What each role knows, one theorem per line of its rules text
  ("Merlin knows everyone they see is Evil or Lancelot", "the Lovers know
  each other are Good").
- [ ] What each role can't know ("Merlin can't know who Mordred is",
  "Galahad can't know who any Evil player is", "Evil can't know who
  Oberon is"). If a `¬ Knows` turns out false, someone learns more than
  the rules intend: that's what this project is for.
- [ ] Deductions that combine info with the rules, e.g. what an Evil
  player at 5 players can conclude, or what Percival concludes when seeing
  only one player.

## Stage 2: check the Python against the spec

- `verify/export_deals.py`: deal many random games with `AvalonBuilder`
  (random role selections and player counts, fixed seeds) and write JSON
  lines: the role at each seat, and each player's `get_info` dict with
  player names replaced by seat numbers. `Info`'s fields mirror that dict.
- A `lean_exe` reading that JSON (`Lean.Json`) into `Deal` and `Info`, and
  evaluating `decide (WellFormed d)` and `decide (Told d p i)`, reporting
  which part (`SeenOk`, `EvilsOk`, …) failed. All of it is `Decidable`
  already, so this needs no proofs.
- Make sure it catches bugs: an exporter flag that plants one (adds Mordred
  to Merlin's list, fills a field that role shouldn't get) must make the
  checker fail.

Afterwards: the theorems hold for every `Told`-correct info, and the Python
is tested to give `Told`-correct infos.

## Stage 3: more of the rules

- Gawain, Pellinore and the Beast (Gawain's "three players, at least one
  Good" is another random choice, like Uther's).
- Gareth and Balin. Gareth's info depends on the Knight and Rival, which
  are part of the deal: extend `Deal` with them.
- `RuleSet`: a structure `Rules` of the settings that change info, passed to
  `WellFormed` and `Told`. Then prove the stage 1 theorems for every
  `Rules`, or find which settings break them. Some host settings really do
  let players know more.

## Stage 4: the deductions page

`web/rules/deductions.py` tells players what their info implies. That's
exactly `Knows`: each statement it shows should be a `Knows` theorem
(soundness), and anything it leaves out it should be unable to prove
(completeness, via `¬ Knows`).

## Stage 5: the game

The phases (proposals, votes, quests, cards, abilities, Assassination) as a
step relation. Knowledge then grows during play: a possible world is a deal
*plus a history* that matches everything the player has seen (public
results, their own cards and actions). `Knows` keeps the same shape with a
bigger `Possible`.

- Secrecy: the next phase and the available actions must depend only on
  what's public. The Agravaine pause is an example: skipping it must not
  let anyone know more.
- Check the Python by replaying the games in `tests/golden_engine.py`
  against the step relation, like stage 2.

This is the largest stage, likely bigger than 1–4 put together.

## Tooling notes

- Mathlib isn't used yet. Add it when counting proofs get painful
  (`Finset`, `Fintype`, `Equiv.swap`, better `decide`/`omega`). It's a large
  download (a few GB, via `lake exe cache get`).
- CI later: a GitHub Actions job running `lake build` in `verify/` (with
  `leanprover/lean-action`), separate from the deploy workflow.
