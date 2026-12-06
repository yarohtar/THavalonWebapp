# THavalon in Lean

A second, independent statement of the THavalon rules in Lean 4, to prove
things about them (what each player may learn) and, later, to check the
Python engine against. Nothing here is used by the website.

## Files

| File | What it is |
|---|---|
| `Avalon/Roles.lean` | `Team`, `Role`, `Role.team`, names; `decide` works for "for all roles". |
| `Avalon/Deal.lean` | `Deal n` (seat → role), `has`, `count`, `swap`; `WellFormed` (a deal the default rules can produce). |
| `Avalon/Info.lean` | `Info` (what a player is handed), `Told` (the rules for who is told what), `Possible` and `Knows` (what a player can deduce). |
| `Avalon/Examples.lean` | Three worked examples (knowing, logic of knowing, not knowing), then exercises. |
| `PLAN.md` | Stages after this one. |

Stage 1 uses the default rules and leaves out Gareth, Balin, Pellinore, the
Beast and Gawain.

## The idea in one paragraph

`Told d p i` says that in deal `d`, seat `p` may be handed info `i` (written
from the rules, one part per field of `Info`). A deal is *possible* for `p`
holding `i` if the rules could produce it (`WellFormed`) and it could give
`p` that info. `Knows p i φ` means φ holds in every possible deal: that's
"`p` can prove φ from their info". Proving `Knows` means reasoning about an
arbitrary deal. Proving `¬ Knows` means finding one possible deal where φ
fails, and for a concrete deal `decide` checks that it's possible. "Nobody
learns too much" becomes a list of `¬ Knows` theorems, and "the deductions
page is right" becomes a list of `Knows` theorems.

## Building

```
cd verify
lake build            # checks everything; one warning per `sorry`
```

Lean was installed with `elan` (`~/.elan`, toolchain pinned in
`lean-toolchain`). Open a new shell (or `source ~/.profile`) to get `lake` on
PATH.

## How to work in Lean

Use **VS Code** (or VSCodium) with the **"Lean 4" extension**
(`leanprover.lean4`). Open the `verify/` folder itself, not the repo root,
so the extension finds `lakefile.toml`. Other editors with full support:
Neovim (`lean.nvim`) and Emacs (`lean4-mode`).

- **Infoview** (opens beside the file, or `Ctrl+Shift+Enter`): put the cursor
  inside a proof to see the *goal*, meaning what is left to prove and the
  hypotheses you have. Moving the cursor line by line shows how each tactic
  changes it. This is how you'll spend most of your time.
- **Squiggles**: red is an error (a step fails, or the proof is unfinished at
  the end); yellow is a warning, including `declaration uses 'sorry'`. A
  theorem with no squiggles is proved, and Lean checks it every time the file
  changes.
- **Problems pane** (`Ctrl+Shift+M`): every error and `sorry` in the open
  files. That's your to-do list.
- **`#print axioms foo`**: lists `sorryAx` if `foo` still depends on a
  `sorry` anywhere underneath. Use it to check a theorem is truly done.
- **`#eval`** runs definitions: `#eval seesRole .merlin .oberon`.
  **`#check`** shows a type. **`exact?`** / **`apply?`** search the library for a
  lemma that closes the goal. Hover over any name for its docs, and
  Ctrl-click to jump to its definition.
- Write the statement first with `:= by sorry`, then fill it in. A proof can
  have several `sorry`s while you work on it.

Tactics to know first: `intro`, `exact`, `apply`, `constructor`, `obtain`,
`cases`, `by_cases`, `simp` / `simp only [...]`, `rw [...]`, `decide`, `omega`
(arithmetic on Nat). Learning material: *Theorem Proving in Lean 4* and
*Mathematics in Lean* (both free online), and the Lean Zulip chat for
questions.
