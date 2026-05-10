# Worked Example — Reading a Stdlib Operation

This walkthrough takes one stdlib operation —
`if` from §11.2 — and reads it field-by-field through the
spec's per-op template (`spec/00-preamble.md §0.11`). The
intent is to make every entry in the template concrete so
that, after this walkthrough, you can read any of the
~100 stdlib operations in §11–§16 the same way.

The conventions used below are defined in
[`../03-spec-conventions.md`](../03-spec-conventions.md).

---

## The op: `if`

The verbatim spec entry from `spec/11-stdlib-core.md §11.2`:

```
## 11.2 Boolean branching: `if`

### `if`

Signature.        (-> Bool Atom Atom $t)
Arity.            3
Meta-type.        Pure, partial on non-Boolean first argument.
Evaluation order. First argument evaluated; second and third are
                  atoms of type `Atom` so they are passed
                  unevaluated until the branch is selected.
Kernel elaboration.
   (= (if True $then $else) $then)
   (= (if False $then $else) $else)
Semantics rule.   Single-step reduction via the two equations.
Non-determinism.  Deterministic.
Side effects.     None by `if` itself (but the chosen branch may have).
Errors.           If condition is neither `True` nor `False`: NotReducible.
Example [N].      !(if True 1 2)  →  1.
                  !(if False 1 2) →  2.
Conformance tests. T06-stdlib/if-true,
                   T06-stdlib/if-false,
                   T06-stdlib/if-non-bool.
Source reference. stdlib.metta lines 504–513.
```

Now read each field.

---

## Field 1 — Signature: `(-> Bool Atom Atom $t)`

The signature is in MeTTa type form. Reading left to right:

- `->` is the function-type constructor (`spec/08-type-system.md
  §8.3`).
- `Bool` is the type of the first argument: a Boolean atom.
- `Atom` is the *meta-type* of the second and third arguments
  (`spec/03-atoms.md §3.7`). Critically, `Atom` is *not* a
  type that gets resolved at runtime; it is a meta-type
  meaning "any atom, passed through *unevaluated*". This is
  how `if` short-circuits the un-chosen branch.
- `$t` is a type variable in the result position. The result
  has the type of whichever branch was selected.

So `if` is "take a Bool, two unevaluated atoms, and a result
type matching whichever branch the Bool selected".

**Practical implication.** The second and third arguments are
NOT evaluated before `if` runs. If `(if True (some-side-effect)
nothing)` is called, `(some-side-effect)` runs only if `True`;
the un-chosen branch never executes. This is the key reason
`if` is in the kernel's stdlib rather than user code.

---

## Field 2 — Arity: `3`

Three arguments. Anything not satisfying arity 3 is a static
error (caught at parse / type-check time):

- `(if True 1)` — too few. Emits
  `(Error (if True 1) IncorrectNumberOfArguments)`.
- `(if True 1 2 3)` — too many. Same error class.
- `(if True 1 2)` — exactly right.

---

## Field 3 — Meta-type: `Pure, partial on non-Boolean first argument`

Two pieces:

- **Pure.** The operation has no observable side effects of
  its own (regardless of what its branches do). Calling
  `(if True 1 2)` twice produces the same result with the
  same side effects.
- **Partial.** The operation is not defined on every input.
  Specifically, when the first argument reduces to something
  other than `True` or `False`, the operation is undefined.
  See "Errors" below.

The meta-type categories are defined in
`spec/03-atoms.md §3.7`. The four kinds are
`Pure | Stateful | Non-deterministic | Partial`; an op can
be a combination (this op is `Pure + Partial`).

---

## Field 4 — Evaluation order

> First argument evaluated; second and third are atoms of
> type `Atom` so they are passed unevaluated until the
> branch is selected. (This is applicative at the condition,
> normal at the branches, achieved via the meta-type arg
> `Atom`.)

This is the *interpreter* semantics for the call:

- The first argument is evaluated before the equation fires
  (applicative order).
- The second and third are NOT evaluated; their `Atom`
  meta-type stops `metta()` from reducing them.

**Why this matters.** `(if (some-test) (loop) 0)` must
*not* loop forever. The equation `(= (if True $then $else)
$then)` substitutes `(loop)` for `$then` only if the
condition is `True`; otherwise the equation `(= (if False
$then $else) $else)` selects `0` and discards `(loop)`
unevaluated.

---

## Field 5 — Kernel elaboration

```
(= (if True $then $else) $then)
(= (if False $then $else) $else)
```

Two MeTTa equations. They live in `stdlib.metta` (Appendix
H), not in your runtime's code. The runtime loads them at
startup; thereafter, `if` is "user code".

**Implementer perspective.** When you implement the runtime,
you do *not* write a Rust / OCaml / C++ function for `if`.
You just ensure that when `stdlib.metta` is loaded, these two
equations end up in the active space, and the kernel's
equation-matching (`eval`) handles the rest.

To trace what happens:

1. User writes `!(if True 1 2)`.
2. `metta()` evaluates the first argument: `True` is already
   a `Bool` atom, no reduction needed.
3. `metta()` looks for an equation matching `(if True 1 2)`.
4. The space contains `(= (if True $then $else) $then)`.
5. Matching `(if True 1 2)` against `(if True $then $else)`
   binds `$then = 1`, `$else = 2`.
6. The right-hand side `$then` resolves to `1`.
7. Result: `1`.

The "Semantics rule" field's text "Single-step reduction via
the two equations" is the formal statement of this trace.

---

## Field 6 — Non-determinism: `Deterministic`

The op produces exactly one result for every well-formed
input (modulo the partial case below). No multi-set; no
multiple alternatives.

Compare to `superpose-bind`, which is non-deterministic:
calling `(superpose 1 2 3)` produces a multi-set
`⟦1, 2, 3⟧`. `if` always produces a singleton.

---

## Field 7 — Side effects: `None by if itself`

The parenthetical "but the chosen branch may have" matters
for code review and conformance testing. If you call
`(if cond (println! "hi") 0)`, the `println!` is the side
effect; `if` merely chooses whether the side effect happens.

Implementations must not introduce any *additional* side
effects that would be visible in the conformance harness's
`stdout` / `stderr` / `errors` observation tuple.

---

## Field 8 — Errors: `NotReducible if condition is neither True nor False`

When the first argument evaluates to something other than
`True` or `False`, neither equation matches. The
`NotReducible` error pattern (Appendix C) is emitted.

```
!(if 5 1 2)        → (Error (if 5 1 2) NotReducible)
!(if (foo) 1 2)    → (Error (if (foo) 1 2) NotReducible)
                     (assuming (foo) does not reduce to True or False)
```

The shape `(Error <atom> NotReducible)` is fixed by Appendix
C. A custom error message is non-conformant.

---

## Field 9 — Example [N]

> `!(if True 1 2)` → `1`. `!(if False 1 2)` → `2`.

The `[N]` marker means **normative example**: a conforming
implementation must produce these exact results. If your
runtime reports `1.0`, `"1"`, or `(some-extra-wrapper 1)`,
you have a conformance failure.

The harness's atom-comparison rules (α-equivalence,
multiset on `errors`, FP ULP-tolerance) are in
[`../../conformance/03-test-format.md`](../../conformance/03-test-format.md).
For this op none of them is in play; the result is a
plain `Number` atom and exact-match suffices.

---

## Field 10 — Conformance tests

> `T06-stdlib/if-true`, `T06-stdlib/if-false`, `T06-stdlib/if-non-bool`.

Three tests in `conformance/T06-stdlib/`. Each is a `.metta`
+ `.expected.yaml` pair. Reading them clarifies the corner
cases:

- `if-true.metta` exercises the True branch.
- `if-false.metta` exercises the False branch.
- `if-non-bool.metta` exercises the partial / error case.

A runtime that passes all three has demonstrated that `if`
is implemented per spec.

---

## Field 11 — Source reference: `stdlib.metta lines 504–513`

The line range in `spec/H-stdlib-metta.md` (which is a
verbatim copy of HE's `stdlib.metta`). You can find the
original code at `../../spec/H-stdlib-metta.md` lines
504–513.

This field is **informative**. It exists to help reviewers
verify that the spec text matches HE's actual code.

---

## Putting it all together

`if` is a paradigmatic stdlib op: small, pure, partial,
deterministic, MeTTa-defined (no host code), with a clear
error pattern and three tests covering the three cases.
Most stdlib ops are read this way — same fields, different
content.

The fields you will encounter that don't appear in `if`:

- **`Stateful`** meta-type — used for `add-atom`,
  `change-state!`, `println!`. The op affects observable
  state; its result is sometimes `()` (the unit atom) when
  the side effect is the point.
- **`Non-deterministic`** meta-type — used for `superpose`,
  `match`. Result is a multi-set, not a singleton.
- **Algorithmic pseudocode** in *Kernel elaboration* —
  used for grounded ops like `+` (`spec/13-stdlib-arithmetic.md
  §13.2`). Instead of MeTTa equations, you get host-language
  pseudocode you must implement.

---

## What to read next

- **Read another op.** `let` in §11.3, `+` in §13.2,
  `match` in §14.3 are good follow-ups; they illustrate
  the `Stateful` + algorithmic-pseudocode + non-deterministic
  variations.
- **Trace a kernel rule.** Go to
  [`tracing-a-kernel-rule.md`](tracing-a-kernel-rule.md).
- **Read a judgment.** Go to
  [`walking-a-judgment.md`](walking-a-judgment.md).
