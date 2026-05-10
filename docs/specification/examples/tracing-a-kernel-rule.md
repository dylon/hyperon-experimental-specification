# Worked Example — Tracing a Kernel Rule

This walkthrough takes one rule from `spec/06-kernel-semantics.md`
— **E-CHAIN-START** (§6.6.1) — and reads it premise-by-premise,
then walks an example reduction. The rule is moderately complex
(several premises, side conditions, a configuration update); it
is representative of the rules in §06.

The conventions used below are defined in
[`../03-spec-conventions.md`](../03-spec-conventions.md).

---

## The rule: `E-CHAIN-START`

The verbatim text from `spec/06-kernel-semantics.md §6.6.1`:

```
current atom = (chain a x t)   x is a Variable
V_curr = current frame's vars set
nested_vars = fv(a)
templ_vars = fv(t)
V_new_for_outer_frame = V_curr ∪ (nested_vars ∩ templ_vars)
outer_frame = ⟦(chain a x t), prev, chain_ret,
              V_new_for_outer_frame, d, finished=false⟧
inner_frame = atom_to_stack(a, Some(outer_frame))
──────────────────────────────────────────────  (E-CHAIN-START)
⟨⟦⟨⟦(chain a x t)⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨inner_frame, θ⟩⟧ :: P, F, Σ⟩
```

The rule is **the** mechanism for **applicative-order
evaluation** in the kernel. It says: when a frame's atom is
`(chain a x t)`, push a new "inner" frame for evaluating `a`,
keeping the outer frame in reserve to substitute the result
into `t` once `a` has reduced.

We will read this in three layers: premises (above the bar);
side conditions; conclusion (below the bar).

---

## Layer 1 — Premises (above the bar)

Each premise sets up a binding for the conclusion.

### Premise 1 — `current atom = (chain a x t)`

The frame at the head of the plan contains the atom
`(chain a x t)`. This is a pattern-binding premise: it
*defines* `a`, `x`, `t` as the chain's three sub-atoms.

In Rocq, this corresponds to the constructor pattern in the
inductive `step` relation (`mechanization/Kernel.v`).

### Premise 2 — `x is a Variable`

The second sub-atom of the chain is a *variable atom*, not a
symbol or expression. This is enforced syntactically; an
implementation that gets `(chain a SomeSym t)` should reject
at parse time or emit `Error … BadType`.

### Premise 3 — `V_curr = current frame's vars set`

`V_curr` is the set of variables (`fv` notation) currently
in scope for the frame being processed. Frames carry a
"vars set" alongside their atom; this is the source.

### Premise 4 — `nested_vars = fv(a)`

`fv` is the free-variables function (`spec/00-preamble.md
§0.5.4`): the set of variable atoms occurring in `a`.

### Premise 5 — `templ_vars = fv(t)`

Same, for the *template* sub-atom `t`.

### Premise 6 — `V_new_for_outer_frame = V_curr ∪ (nested_vars ∩ templ_vars)`

This is the substantive part. The outer frame's "vars set"
gets extended by *only those variables that appear in BOTH
the nested expression `a` and the template `t`*. Why?

- A variable in `a` only — gets bound by reducing `a`, but
  is not used in `t`. No need to track.
- A variable in `t` only — does not depend on `a`'s
  reduction. Already in `V_curr`.
- A variable in *both* — `a`'s reduction will produce a
  binding that needs to be substituted into `t`. We track
  it so that when the outer frame fires its handler, the
  binding is in scope.

This is the kind of subtlety that makes §06 dense.

### Premise 7 — `outer_frame = ⟦(chain a x t), prev, chain_ret, V_new_for_outer_frame, d, finished=false⟧`

The outer frame is a 6-tuple:

- The atom `(chain a x t)` — what this frame is for.
- `prev` — the previous frame in the stack.
- `chain_ret` — the *handler* invoked when the inner frame
  returns. This handler will substitute the inner result
  for `x` in `t`.
- `V_new_for_outer_frame` — the vars set computed above.
- `d` — depth (for stack-overflow detection).
- `finished=false` — bookkeeping flag.

The frame shape is defined in §6.3.

### Premise 8 — `inner_frame = atom_to_stack(a, Some(outer_frame))`

Construct the inner frame by wrapping `a` for evaluation,
with `outer_frame` recorded as the parent. `atom_to_stack`
is a helper defined in §6.3.

---

## Layer 2 — Side conditions

The rule's premises include all side conditions inline; some
rules in §06 split them out via `[…]` annotations after the
rule name. None here.

---

## Layer 3 — Conclusion (below the bar)

```
⟨⟦⟨⟦(chain a x t)⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨inner_frame, θ⟩⟧ :: P, F, Σ⟩
```

Read piece by piece:

- `⟨…, F, Σ⟩` is the kernel configuration `C` from §00.5.5.
  `F` is the finished list; `Σ` is the active space.
- `⟦…⟧ :: P` is "this frame, cons'd onto the rest of the plan".
  The plan `P` is a LIFO sequence; `::` is the cons.
- `⟨⟦(chain a x t)⟧, θ⟩` is "a frame whose stack is the
  single atom `(chain a x t)` and whose bindings are `θ`".
- `→` is the one-step transition relation.

So the LHS reads: "a configuration whose plan starts with a
frame containing the atom `(chain a x t)` under bindings
`θ`".

The RHS replaces that frame with `inner_frame` (still under
bindings `θ`). The `outer_frame` is *not* in the plan
explicitly because it is reachable through the inner frame's
parent pointer (`atom_to_stack(a, Some(outer_frame))`). When
the inner frame finishes, its parent's handler fires.

---

## A worked reduction

Apply the rule to a concrete program.

### Setup

```
Input atom:   (chain (+ 1 2) $r ($r $r))
Bindings:     θ = ε (empty)
Space:        Σ contains (= (+ 1 2) 3)
Plan:         P = ⟦⟨⟦(chain (+ 1 2) $r ($r $r))⟧, ε⟩⟧
Finished:     F = ε
```

### Apply E-CHAIN-START

Match the LHS:

```
a = (+ 1 2)
x = $r
t = ($r $r)
```

Compute the premises:

```
V_curr               = ∅       (no prior vars)
nested_vars          = fv(a)   = ∅          (no vars in (+ 1 2))
templ_vars           = fv(t)   = {$r}       (t is ($r $r))
V_new_for_outer      = ∅ ∪ (∅ ∩ {$r}) = ∅   (no shared vars)
outer_frame          = ⟦(chain (+ 1 2) $r ($r $r)),
                         prev=None, chain_ret, ∅,
                         d=0, finished=false⟧
inner_frame          = atom_to_stack((+ 1 2), Some(outer_frame))
                     = ⟦(+ 1 2), Some(outer_frame), ⟨⟩, ∅, d=1, finished=false⟧
```

(Picking a particular shape for `inner_frame`; the actual
algorithm is defined in §6.3.)

Apply the rule:

```
LHS:
   ⟨⟦⟨⟦(chain (+ 1 2) $r ($r $r))⟧, ε⟩⟧ :: ε, ε, Σ⟩

RHS:
   ⟨⟦⟨inner_frame, ε⟩⟧ :: ε, ε, Σ⟩
```

The plan now has one frame whose stack atom is `(+ 1 2)`,
with `outer_frame` reachable as its parent.

### Continue reducing

The next step applies a different rule (likely
`Step_Eval_Match` for `eval`-able expressions), reducing
`(+ 1 2)` to `3`. After several steps, the inner frame
finishes with result `3`, the parent's `chain_ret` handler
fires, substitutes `3` for `$r` in `($r $r)`, yielding `(3 3)`,
and that becomes the new top frame to evaluate. Eventually
the result `(3 3)` reaches the finished list.

The full multi-step trace:

```
Step 1: E-CHAIN-START — push inner frame for (+ 1 2).
Step 2: …             — reduce (+ 1 2) to 3 (via Eval rules).
Step 3: chain_ret     — substitute 3 for $r in ($r $r), get (3 3).
Step 4: …             — finalise; F gains (3 3).
Step 5: P empty       — return.
```

---

## Summary

E-CHAIN-START's job is to **set up applicative-order
evaluation**: it splits one frame into two, evaluates the
nested atom first, and arranges for the result to substitute
into the template once ready. The variable-set bookkeeping
(`V_new_for_outer_frame`) is the subtle part; it ensures only
the variables that genuinely link the two frames are
forwarded.

Most §06 rules are this size or smaller. Once you have read
two or three, the reading skill carries over.

---

## What to read next

- **Read more rules.** `Step_Eval_Match` (§6.4),
  `Step_Unify_Match` (§6.7), `Step_Function_Body` (§6.10) are
  good next stops.
- **Read the matching judgment.** Go to
  [`walking-a-judgment.md`](walking-a-judgment.md).
- **Connect rules to mechanization.** Go to
  [`../../verification/03-mechanization-tour.md`](../../verification/03-mechanization-tour.md)
  to see `mechanization/Kernel.v`'s `Inductive step`
  constructors corresponding to these rule names.
