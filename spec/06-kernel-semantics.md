# §06 — Kernel Semantics (Small-Step SOS)

★ This section specifies the semantics of the **minimal MeTTa** kernel:
12 embedded kernel instructions plus the auxiliary `return` form (13 named
kernel symbols in total; see §6.3.6 for the embedded-op list and §6.10
for `return`'s role as body-terminator of `function`). It is the core
of the specification. Every conformant implementation MUST produce
observably equivalent (§19) behaviour to the transitions defined here.

The semantics are given as a small-step structural operational semantics
(SOS). All inference rules are named and are intended to be mechanisable
as `Inductive` relations in Rocq/Coq.

**See also [I].** Appendix G provides a parallel denotational
semantics whose equations agree with §06 via the adequacy theorem
§G.5.1. §06 remains authoritative; Appendix G is informative and
useful for equational reasoning and mechanisation (cf. §D.7).

## 6.1 Configurations [N]

A **configuration** is a triple

```
C ::= ⟨P, F, Σ⟩
```

where:

- `P` is the **plan**: a sequence of `InterpretedAtom` values (see below).
  Operations push and pop from the **tail** (LIFO). The plan is nonempty
  during active evaluation.
- `F` is the **finished list**: a sequence of atoms that are fully
  reduced. These are the final results delivered to the caller.
- `Σ` is the **space environment**: the DynSpace currently in effect.
  Written implicitly in rules where unchanged.

(spec-3.0.4 revision: the kernel configuration is a 3-tuple, not a
4-tuple. Module context — module identity, tokenizer, pragma table,
import chain — is **runner-level state** (§10), not kernel-level.
This aligns with HE's actual architecture: HE's `interpret_step`
loop in `lib/src/metta/interpreter.rs` carries no module context;
module state lives in `runner/mod.rs`. Earlier spec drafts (≤ spec-3.0)
included `μ` in kernel configs, which over-coupled kernel/runner
concerns. Pragma lookup and module-aware operations are now §07
top-level rules; see §07.X for E-PRAGMA-LOOKUP/E-PRAGMA-SET.)

An `InterpretedAtom` is a pair `⟨φ, θ⟩` where `φ` is a stack frame and
`θ` is a Bindings value.

### 6.1.1 Stack frames [N]

A stack frame `φ` is a record:

```
φ ::= ⟦ atom, prev, ret, vars, depth, finished ⟧
```

- `atom` — the current atom being evaluated at this frame.
- `prev` — optional reference to the parent frame (the caller).
- `ret` — a **return handler** function: applied when a child result
  propagates up to this frame. Return handlers are fixed at frame
  creation and determine how the frame consumes its child's result.
- `vars` — the set of variable atoms in scope for this frame.
- `depth` — the call depth (`prev.depth + 1`, or `1` if `prev` is None).
- `finished` — Boolean: whether this frame's evaluation has completed.

Two equivalent notations are used:

- `⟦a⟧` when only the atom matters; other slots are default.
- Full record `⟦a, p, r, V, d, F⟧` when a rule must reference any slot.

### 6.1.2 Return handlers [N]

There are four distinguished return handlers:

- `no_handler`: panics if ever invoked. Used on leaf frames whose atoms
  do not spawn children.
- `chain_ret`: resumes a pending `chain` frame with the child's result
  substituted into the template. §6.6.
- `function_ret`: consumes a child's result and either completes the
  `function` frame (if the result is `(return r)`), re-enters the
  evaluation (if the result is an embedded op), or raises `NoReturn`
  error.
- `collapse_bind_ret`: accumulates alternatives inside a collapsing
  frame; completes the frame when all alternatives have finished.
- `call_ret`: wraps a grounded-function call for stack-trace purposes;
  forwards the child's result directly to the parent.

The handler is a pure function of (stack frame, child atom, bindings) to
an `Option<(Stack, Bindings)>`. Returning `None` means "I am not ready
to produce a new stack"; returning `Some((s, θ))` means "continue
evaluation with this new stack frame and bindings".

### 6.1.3 Module context [N, spec-3.0.4]

Module context — module identity, tokenizer, pragma table, module-
space reference, and import chain — is **runner-level state**, not
kernel-level. The kernel configuration `⟨P, F, Σ⟩` is independent of
module concerns; pragma read/write rules (§07.X E-PRAGMA-LOOKUP /
E-PRAGMA-SET) and import resolution rules (§09) operate on the
runner's module-state record.

For the formal definition of the runner-level module-state record,
see §10.X. For pragma scoping and lookup semantics, see §9.8.

(Earlier spec drafts ≤ spec-3.0 placed module context in the kernel
configuration. spec-3.0.4 moves it to runner level to align with
HE's actual architecture and to cleanly separate kernel concerns
(plan reduction, space querying) from runner concerns (module
loading, pragma scoping).)

### 6.1.4 Initial and final configurations [N]

The initial configuration for evaluating atom `a` in space `Σ` is:

```
C_init(a, Σ)  =  ⟨⟦ ⟨⟦a⟧, empty⟩ ⟧, ε, Σ⟩
```

One plan element (`a` with empty bindings), no finished atoms, the given
space.

A configuration is **final** (i.e. evaluation has completed) iff `P = ε`.
The result of evaluation is then `F` (the multi-set of atoms in the
finished list, modulo order, which is not observable).

## 6.2 Special atoms [N]

These atoms have distinguished roles in the kernel semantics.

- `Empty` — an atom that, when it propagates up to a frame (or appears
  in a finished-list context), is **removed** from results. See §6.3.5.
- `NotReducible` — an atom returned when a reduction step cannot proceed
  (e.g., `eval` on an expression with no matching equation). Unlike
  `Empty`, this is returned **as-is**.
- `()` — the unit atom. Appears in finished results as a distinguished
  non-result.
- `(Error a m)` / `(Error a c m)` — an error atom (§C). Error atoms
  propagate upward without further kernel reduction, carrying their
  atom and message/code through the finished list.

### 6.2.1 Special control atoms as data values [N]

`Empty`, `NotReducible`, `()`, and `Error` are **ordinary atoms**
(Symbol or Expression) that also have distinguished behaviours in
specific positions of the step relation. They can be produced,
stored in spaces, pattern-matched, passed as arguments, and bound
to variables just like any other atom.

**Meta-type classification [N].**

| Atom           | Meta-type (§3.7)       |
|----------------|------------------------|
| `Empty`        | Symbol                 |
| `NotReducible` | Symbol                 |
| `()`           | Expression (arity 0)   |
| `(Error …)`    | Expression (arity ≥ 3) |

None has a special meta-type. Their "special" behaviours are
confined to specific positions in specific kernel rules.

**Position-specific behaviours [N].**

| Atom           | Position                                                          | Behaviour                                                                                                                                                                                                                                          |
|----------------|-------------------------------------------------------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `Empty`        | Top-level directive result                                        | Filtered (§10.4 / E-EMPTY-DROP §6.3.5).                                                                                                                                                                                                            |
| `Empty`        | `chain` nested result → outer frame                               | Substituted normally: `(chain Empty x t)` becomes `t[Empty/x]`. Not filtered at chain boundary.                                                                                                                                                    |
| `Empty`        | `collapse-bind` alternative                                       | Pruned (§6.11.4 — the alternative does not appear in the collapsed list).                                                                                                                                                                          |
| `Empty`        | Space query match                                                 | Treated as ordinary symbol; can bind variables and appear in results.                                                                                                                                                                              |
| `Empty`        | Argument to a grounded op                                         | Passed through; the grounded op decides how to handle it.                                                                                                                                                                                          |
| `NotReducible` | `eval` result (E-EVAL-QUERY with empty Θ, or E-EVAL-GND-NOREDUCE) | Finished as-is; the branch terminates without further reduction (§6.4.3, §6.4.4).                                                                                                                                                                  |
| `NotReducible` | `chain` nested result                                             | Substituted normally: `(chain NotReducible x t)` becomes `t[NotReducible/x]` and continues.                                                                                                                                                        |
| `NotReducible` | Argument                                                          | Passed through as data.                                                                                                                                                                                                                            |
| `()`           | Any                                                               | Unaffected by any special rule; ordinary unit expression. Returned by side-effect grounded ops.                                                                                                                                                    |
| `(Error …)`    | `chain` nested result                                             | Substituted normally — i.e., the variable is bound to the error atom and the template continues with that binding; `if-error` (§15.8) can then branch on it. Top-level error atoms are reported to the runner and appear in final results (§10.4). |
| `(Error …)`    | Space query match                                                 | Treated as data; can be matched against the Error pattern with variables for atom/code/message.                                                                                                                                                    |

**Observability [N].** Programs MAY pattern-match on `Empty`,
`NotReducible`, `()`, and `(Error …)` atoms directly:

```
; Valid MeTTa programs
!(add-atom &space Empty)
!(match &space Empty $x)        ; returns: Empty
!(case (eval (foo)) ((NotReducible reduce-failed) (_ ok)))
```

This observability is REQUIRED by conformance (see T04-kernel/082
and similar tests).

## 6.3 The step relation `C → C'` [N]

One step of interpretation transforms a configuration:

```
⟨ ⟦⟨φ, θ⟩⟧ :: P, F, Σ ⟩  →  C'
```

where `⟦·⟧ :: P` denotes taking the topmost plan element `⟨φ, θ⟩` and
examining its stack frame `φ`'s atom. The resulting configuration `C'`
depends on which kernel rule applies.

### 6.3.1 Fresh variable renaming [N]

At well-defined points — specifically in `E-EVAL-QUERY` (§6.4.4) when
matching the space, and in `E-CHAIN-START` (§6.6.1) when entering a
chain's nested computation — variables may be **refreshed** to avoid
name collisions with variables in other scopes. Formally:

```
fresh(a, V) = a with every free variable x renamed to Variable(name(x), fresh_id())
              where fresh_id is a fresh unused integer ID
              but with variables already in V left unchanged
```

The `V` parameter is the set of variables the caller wants preserved
(typically the caller's `vars` set).

**Scope of freshening in HE [N].** HE's `E-EVAL-QUERY` freshens
ONLY the fresh query result variable `X` created by the query step —
variables already present in the `to_eval` atom are NOT refreshed.
Variable scope across frames is instead maintained by the `vars`
set mechanism (§6.1.1) and `apply_bindings_to_atom_and_retain`
(§4.7a). A conforming alternative that freshens all variables of
the evaluated atom on every query step is also permitted (and
strictly more capture-avoiding); the narrower behaviour matches HE
and is sufficient given the `vars`-set discipline.

### 6.3.2 Finished-frame unwinding [N]

When a frame's `finished` flag becomes true (i.e., the frame has
produced its result), the result propagates to its parent via the
parent's return handler.

The combined in-place narrow+substitute+rename operation
`apply_bindings_to_atom_and_retain(θ, r, V_outer)` of §4.7a is the
normative mechanism: it returns a prepared `(r', θ')` where `r'` is
`r` with out-of-scope variables substituted or renamed, and `θ'` is
`θ` restricted to `V_outer`.

```
φ = ⟦r, Some(prev), _, V, _, true⟧
V_outer = prev.vars
(r', θ') = apply_bindings_to_atom_and_retain(θ, r, V_outer)      (§4.7a)
(stack', θ'') = prev.ret(prev, r', θ')
──────────────────────────────────────────────────────  (E-FRAME-RET)
⟨⟦⟨φ, θ⟩⟧ :: P, F, Σ⟩  →  ⟨⟦⟨stack', θ''⟩⟧ :: P, F, Σ⟩

φ = ⟦r, None, _, _, _, true⟧
r' = apply_bindings(θ, r)
──────────────────────────────────────────────────────  (E-FRAME-RET-TOP)
⟨⟦⟨φ, θ⟩⟧ :: P, F, Σ⟩  →  ⟨P, r' :: F, Σ⟩
```

**Plan semantics on `None` [N].** If the return handler returns
`None`, NO new plan element is produced: the top plan element (the
finished frame) is removed and nothing is pushed. The child is
absorbed by the parent; the parent will complete later when its own
accumulator fires. See `E-COLLAPSE-BIND-ACCUM` for the primary use
case.

**Why the combined op [N].** Using `narrow_vars` (§4.7) followed by
`apply_bindings` at this point would give observably different
results when the propagated atom `r` references a variable that is
equated (via `x ∼ y` in θ) with an out-of-scope variable whose own
binding must be resolved inline; see §4.7a for the mechanism.

### 6.3.3 Stack-depth limit [N]

**Definition of "frame depth" [N].** Each stack frame `φ` carries a
`depth` field (§6.1.1) equal to `prev.depth + 1` when `prev` is
`Some(parent)`, and `1` when `prev` is `None`. Depth is therefore
the **length of the chain of parent frames reachable from `φ`** (i.e.,
the call-stack depth, not the plan length `|P|` and not the
sub-expression nesting level of the atom). The depth of a child
frame is strictly greater than the depth of its parent; sibling
frames (those pushed by collapse-bind alternatives) have the same
depth as each other.

**Check timing [N].** The stack-overflow check fires **before**
a `metta` invocation would be stepped, i.e., when the step relation
examines a frame whose atom is `(metta …)` and whose depth is
already at or above the configured limit. The check does NOT fire
on every kernel step — only on `metta` boundaries — so the effective
depth counter MAY legitimately exceed `max_stack_depth` by a bounded
number of internal steps between successive `metta` calls.

**Pragma semantics [N].** The value of `max_stack_depth` is read from
the runner's pragma table (§9.8) at the moment of the check. A value
of `0` MUST be treated as "unbounded" (no check fires). Any positive
value enables the check. Negative values produce an
`UnsignedIntegerIsExpected` error at `pragma!` time (§C.7b) and never
reach this step.

```
φ.atom = (metta …)   d ≥ max_stack_depth > 0
────────────────────────────────────────────  (E-STACK-OVERFLOW)
⟨⟦⟨φ, θ⟩⟧ :: P, F, Σ⟩  →  ⟨⟦⟨⟦(Error φ.atom StackOverflow)⟧, θ⟩ finished⟧ :: P, F, Σ⟩
```

The check fires only when the current atom is a `metta` invocation (the
atomic unit of user-visible stack growth) — not on every kernel step —
so the depth counter can legitimately exceed `max_stack_depth` by a
bounded number of internal steps.

**Bound for "bounded number" [N, V6/HE-AUDIT-009].** The number of internal kernel steps between successive `metta` invocations is bounded above by the **kernel-instruction count** of the deepest `metta` continuation chain reachable in one step — empirically ≤ **32** for HE 0.2.10 and any conformant impl that uses ≤32-arity special forms. A conforming impl MUST detect StackOverflow within `max_stack_depth + 32` effective frames. This makes bisim claims tractable: two impls disagreeing on the exact StackOverflow point are conformant iff both fire within `[max_stack_depth, max_stack_depth + 32]`.

**Error atom shape [N].** The `<atom>` slot of the emitted error atom
is the `(metta …)` atom of the frame at which the check fired — i.e.,
the innermost `metta` call that attempted to extend the stack. Inner
`(metta …)` atoms whose nested evaluation would have been pushed
deeper are NOT enumerated in the error.

**Pragma change during evaluation [N].** Changes to
`max_stack_depth` via `pragma!` during evaluation take effect on
the NEXT `metta`-boundary check; frames already on the stack are
not retroactively validated. Setting `max_stack_depth` to 0 during
evaluation disables further checks but does not unwind existing
frames.

### 6.3.4 Unknown atom (data)

If the current atom is **not** an embedded kernel op (see §6.3.6 for
the list), the frame is finished as data:

```
atom_is_not_kernel_op(φ.atom)
──────────────────────────────────────────────  (E-DATA)
⟨⟦⟨φ, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨φ with finished := true, θ⟩⟧ :: P, F, Σ⟩
```

Then `E-FRAME-RET` / `E-FRAME-RET-TOP` applies on the next step to
propagate the finished atom.

### 6.3.5 Empty-result filtering [N]

When a frame's propagated result would be `Empty` at the top level,
the frame is dropped without appending to `F`:

```
φ = ⟦Empty, None, _, _, _, true⟧
──────────────────────────────────────────────  (E-EMPTY-DROP)
⟨⟦⟨φ, θ⟩⟧ :: P, F, Σ⟩  →  ⟨P, F, Σ⟩
```

Empty propagated to a non-top frame is handled by the individual return
handler (e.g. `collapse_bind_ret` skips Empty alternatives; `chain_ret`
substitutes Empty into the template normally).

### 6.3.6 Recognised kernel ops [N]

The set of expression atoms that the kernel treats as "embedded
operations" (i.e., triggering a specific rule below) is:

```
{(eval …), (evalc …), (chain …), (unify …), (cons-atom …),
 (decons-atom …), (function …), (collapse-bind …),
 (superpose-bind …), (metta …), (call-native …), (context-space)}
```

`(return …)` is **not** a standalone embedded op; it is recognised only
as a body-terminator by `function_ret` (§6.10).

Any other atom (symbol, variable, grounded, expression whose head is
none of the above) is treated as data (§6.3.4).

## 6.4 `eval` [N]

**Syntactic form:** `(eval a)`.

### 6.4.1 Evaluation of an executable grounded application

```
current atom = (eval (g args…))
g is a Grounded atom with executable behaviour
apply_bindings(θ, (eval (g args…))) = (eval (g' args'…))
g'.execute(args'…) = Ok( ⟦(aᵢ, bᵢ_opt)⟧ )   (a set of (result, optional extra-bindings) pairs)
For each (aᵢ, bᵢ_opt):
   if bᵢ_opt = Some(b): candidate_bindingsᵢ = b ⊕ θ     (a BindingsSet)
   else:                 candidate_bindingsᵢ = {θ}
For each (aᵢ, θᵢ ∈ candidate_bindingsᵢ):
   if is_function_op(aᵢ):  framᵢ = function_to_stack(aᵢ, …)
   else:                    framᵢ = ⟦aᵢ, prev_of_current, no_handler, V, d+1, finished=true⟧
results = ⟦⟨framᵢ, θᵢ⟩⟧
──────────────────────────────────────────────────────  (E-EVAL-GND-OK)
⟨⟦⟨⟦(eval (g args…))⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨results ++ P, F, Σ⟩             [if results ≠ ε]
⟨⟦⟨⟦(eval (g args…))⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨⟦Empty⟧ finished, θ⟩⟧ :: P, F, Σ⟩   [if results = ε]
```

`execute_bindings` returning an empty list is interpreted as `Empty`
(the calling branch is dropped). This is a legacy behaviour; well-
written grounded functions should return `[(Empty, None)]`, `[(NotReducible, None)]`, or
`[(UNIT_ATOM, None)]` explicitly (§18.3).

**Bindings-merge note [N].** The `Option<Bindings>` component in each
result pair is merged with the caller's current plan `Bindings` via
`Bindings::merge` (§04.4.3). `Some(non-empty)` extends the caller's
bindings; `Some(empty)` and `None` preserve them. Merges that
produce loops (§04.6) drop the affected branch per §06.3.5. The full
contract is specified in §18.4.4.

### 6.4.2 Executable grounded returns `Runtime(msg)` error

```
current atom = (eval (g args…))
g.execute(args) = Err(Runtime(msg))
────────────────────────────────────────  (E-EVAL-GND-ERR-RUNTIME)
⟨⟦⟨φ, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨⟦(Error (eval (g args…)) msg)⟧ finished, θ⟩⟧ :: P, F, Σ⟩
```

### 6.4.3 Executable grounded returns `NoReduce` or `IncorrectArgument`

```
current atom = (eval (g args…))
g.execute(args) ∈ { Err(NoReduce), Err(IncorrectArgument) }
────────────────────────────────────────  (E-EVAL-GND-NOREDUCE)
⟨⟦⟨φ, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨⟦NotReducible⟧ finished, θ⟩⟧ :: P, F, Σ⟩
```

### 6.4.4 Evaluation by space query (non-grounded head or non-executable grounded head)

```
current atom = (eval a)   where a is not a directly executable application
current atom is also not itself an embedded kernel op
a' = apply_bindings(θ, a)
variable X fresh
q = (= a' X)
Θ_raw = query(Σ, q)
Θ = ⟦ θ' | θ'' ∈ Θ_raw, θ' ∈ (θ'' ⊕ θ), ¬ has_loops(θ') ⟧
──────────────────────────────────────────────────────  (E-EVAL-QUERY)

If Θ ≠ ε:
  results = ⟦ ⟨⟦θ'.resolve(X)⟧ finished, θ'⟩ | θ' ∈ Θ ⟧
    (modulo the function-wrapping transform of §6.4.1 for results that are `function`-ops)
  → ⟨results ++ P, F, Σ⟩

If Θ = ε:
  → ⟨⟦⟨⟦NotReducible⟧ finished, θ⟩⟧ :: P, F, Σ⟩
```

### 6.4.5 Evaluation of an embedded kernel op

```
current atom = (eval a)   where a is itself an embedded kernel op
──────────────────────────────────────────────  (E-EVAL-EMBEDDED)
⟨⟦⟨⟦(eval a)⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨⟦a⟧, θ⟩⟧ :: P, F, Σ⟩
```

I.e., `(eval (eval b))` reduces to `(eval b)`; `(eval (chain …))` reduces
to `(chain …)`; etc.

### 6.4.6 Arity errors [N]

```
current atom = (eval) or (eval a₁ a₂ …)   (arity ≠ 2)
────────────────────────────────────────  (E-EVAL-ARITY)
⟨⟦⟨φ, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨⟦(Error φ.atom "expected: (eval <atom>), found: …")⟧ finished, θ⟩⟧ :: P, F, Σ⟩
```

The error message text matches the HE format (see §C for the complete
list of messages).

### 6.4.7 Evaluation order [N]

`eval` performs **normal order** reduction: the argument is passed
*unevaluated* to the matcher (for the query case) or the executable (for
the grounded case). Applicative-order evaluation is introduced by
`chain` (§6.6).

## 6.5 `evalc` [N]

**Syntactic form:** `(evalc a S)` where `S` is a grounded atom wrapping
a `DynSpace`.

Same rules as §6.4, but using `S` in place of the context space `Σ`
**only for the E-EVAL-QUERY space-lookup step**; the ambient context
space `Σ` (the one reified by `(context-space)`, §6.15) is NOT
changed by `evalc`:

```
current atom = (evalc a S)
S is a DynSpace-wrapping grounded atom
──────────────────────────────────────────  (E-EVALC-OK)
⟨⟦⟨⟦(evalc a S)⟧, θ⟩⟧ :: P, F, Σ⟩
  →   [same transitions as (eval a) but with the query-lookup
       space of §6.4.4 replaced by S.inner_space. `Σ` (the
       configuration-level space) is NOT rebound — nested
       `(context-space)` returns the unchanged outer `Σ`.]

current atom = (evalc a S)   but S is not a DynSpace
──────────────────────────────────────────  (E-EVALC-BAD-ARGS)
  → error: "expected: (evalc <atom> <space>), found: …"
```

**Note [N].** An earlier draft of this section (and the parallel
Appendix G equation §G.3.2) used a `with_cur(S)` wrapper that
installed `S` as the ambient context space inside the evaluation. HE
does NOT do this: inside an `(evalc a S)`, `(context-space)` still
returns the enclosing `Σ`. The same rule applies to `(metta a T S)`
(§6.13): the inner evaluation uses `S` for queries and type lookups
but does NOT rebind `(context-space)`.

## 6.6 `chain` [N]

**Syntactic form:** `(chain a x t)` where `x` is a variable atom and
`a`, `t` are any atoms.

`chain` is the key sequencing primitive: it evaluates `a`, binds the
result to `x`, and returns `t[result/x]`. It is the mechanism by which
the kernel permits applicative-order evaluation of sub-expressions.

### 6.6.1 Chain start — push nested frame

```
current atom = (chain a x t)   x is a Variable
V_curr = current frame's vars set
nested_vars = fv(a)
templ_vars = fv(t)
V_new_for_outer_frame = V_curr ∪ (nested_vars ∩ templ_vars)
outer_frame = ⟦(chain a x t), prev, chain_ret, V_new_for_outer_frame, d, finished=false⟧
inner_frame = atom_to_stack(a, Some(outer_frame))
──────────────────────────────────────────────  (E-CHAIN-START)
⟨⟦⟨⟦(chain a x t)⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨inner_frame, θ⟩⟧ :: P, F, Σ⟩
```

The variable set of the outer frame is extended by the variables that
appear in **both** `a` and `t` — i.e. the variables that genuinely carry
bindings across the sequencing boundary. This precisely captures the
scope-preservation property discussed in §04.8.

### 6.6.2 Chain substitution on child completion

When the nested computation yields a value `r`:

```
chain_ret handler invoked with result r and bindings θ:
   new_frame's atom = (chain r x t)
   (i.e., the `a` slot in the chain is replaced by the nested result)
   bindings: θ (unchanged — the nested computation's bindings are already
   merged into θ before this handler runs, by §6.3.2)
   // ALSO: propagate the chain frame's own vars into the parent frame
   prev.vars := prev.vars ∪ self.vars           (§6.6.2a)
──────────────────────────────────────────────  (E-CHAIN-SUBST-RESUME)
(this is effected via the chain_ret handler; the plan then sees
 ⟦⟨frame with atom=(chain r x t)⟩⟧, which on the next step fires:)
```

### 6.6.2a Upward var-set propagation at chain completion [N]

At the instant a chain frame completes (i.e., as `chain_ret` fires),
the parent frame's `vars` set is extended with the completing chain
frame's `vars` set:

```
self.finished = true   self.kind = chain   prev = self.prev
────────────────────────────────────────────  (E-CHAIN-VAR-PROPAGATE)
prev.vars := prev.vars ∪ self.vars
```

**Why this matters.** The chain frame entry rule (§6.6.1) extends the
chain frame's `vars` set with the intersection `fv(a) ∩ fv(t)` —
variables that carry bindings across the sequencing boundary. If these
variables are not also promoted into the parent's `vars` when the
chain completes, the subsequent `apply_bindings_to_atom_and_retain`
(§4.7a) at frame-exit would strip their bindings from the propagated
result. The upward promotion ensures that variables introduced at a
chain boundary remain in scope for arbitrarily deep outer frames that
still reference them in their residual atom.

**Source reference [I].** HE's `chain_ret` in
`lib/src/metta/interpreter.rs` around line 699 performs the
`prev.borrow_mut().vars.insert_all(vars.iter())` update.

### 6.6.3 Chain substitution — value in hand

```
current atom = (chain r x t)   where r is not an embedded kernel op
                               AND r is a direct value (not an intermediate op)
θ' = θ ⊕ {x ↦ r}   (always successful since x is a fresh template variable)
t' = apply_bindings(θ', t)
──────────────────────────────────────────────  (E-CHAIN-SUBST-DONE)
⟨⟦⟨⟦(chain r x t)⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨atom_to_stack(t', prev), θ⟩⟧ :: P, F, Σ⟩
```

Note `r` is substituted for `x` in `t` prior to scheduling `t` as the
new frame's atom, and the outer `chain` frame is popped. The resulting
frame's type is chosen via `atom_to_stack`: if `t` after substitution is
itself a kernel op, the appropriate frame factory is used (§6.4.5 etc.).

### 6.6.4 Chain arity error

```
current atom is (chain …) but the arity or shape is wrong (not exactly 3
arguments, or second argument is not a Variable)
──────────────────────────────────────────────  (E-CHAIN-BAD-SHAPE)
  → error: "expected: (chain <nested> (: <var> Variable) <templ>), found: …"
```

### 6.6.6 Propagation of control atoms through `chain` [N]

When the nested sub-term of a `chain` reduces to one of the
special atoms `Empty`, `NotReducible`, `()`, or `(Error …)`, the
behaviour is:

| Sub-term result | `chain` behaviour                                                                                                                                                                                         |
|-----------------|-----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `Empty`         | `x` is bound to `Empty`; `t[Empty/x]` is scheduled. The branch does NOT drop here. Whether a subsequent step drops the branch depends on whether `t[Empty/x]` reduces to `Empty` itself at the top level. |
| `NotReducible`  | `x` is bound to `NotReducible`; `t[NotReducible/x]` is scheduled. The outer `chain` continues normally.                                                                                                   |
| `()`            | `x` is bound to `()`; `t[()/x]` is scheduled. This is the canonical pattern for sequencing side-effect ops.                                                                                               |
| `(Error …)`     | `x` is bound to the error atom; `t[error/x]` is scheduled. Error atoms are NOT automatically propagated through `chain`; use `if-error` (§15.8) or `return-on-error` to short-circuit when required.      |

This behaviour is a direct consequence of §6.6.3 (value-in-hand
substitution): substitution treats special atoms as ordinary data.
`chain` itself never short-circuits; callers who want short-circuit
semantics must use the explicit stdlib helpers.

Tests that assert these behaviours are valid and must be observable
(see T04-kernel/083 et al.).

### 6.6.5 Evaluation order [N]

`chain` eagerly evaluates its first argument, then does a substitution.
This is **applicative-order** at the sequence boundary, even though the
kernel's default `eval` is normal-order. Programmers use `chain` to
force evaluation of subexpressions.

## 6.7 `unify` [N]

**Syntactic form:** `(unify a p t e)` — match `a` against `p`; on
success yield `t`; on failure yield `e`.

### 6.7.1 Matching and branching

**Bisim equivalence note (V6/HE-AUDIT-010):** the `apply_bindings(θ, a)` step is permitted but not required. Both choices are conformant. Two conformant impls that differ on this choice are bisim-equivalent **modulo bindings closure**: i.e., the result multi-set is identical when `θ` is closed under self-application before `match(a, p)`. Programs whose observation depends on whether `a` was pre-substituted are exercising implementation freedom, not divergence — bisim proofs MUST quantify over both `apply_bindings`-yes and -no pairs.

```
current atom = (unify a p t e)
a' = apply_bindings(θ, a)          (currently HE does not apply bindings here;
                                     this spec permits but does not require it)
Θ_match = ⟦ θ' | θ_m ∈ match(a, p), θ' ∈ θ_m ⊕ θ, ¬ has_loops(θ') ⟧
──────────────────────────────────────────────  (E-UNIFY-MATCH)

If Θ_match ≠ ε:
  branches = ⟦ ⟨⟦apply(θ', t)⟧ finished, θ'⟩ | θ' ∈ Θ_match ⟧
  → ⟨branches ++ P, F, Σ⟩

If Θ_match = ε:
  → ⟨⟦⟨⟦e⟧ finished, θ⟩⟧ :: P, F, Σ⟩
```

Note: on failure, the original bindings `θ` are preserved (not any
speculative bindings from a partial match attempt).

### 6.7.2 Arity error

```
current atom = (unify a b …) with arity ≠ 4
────────────────────────────────────────  (E-UNIFY-ARITY)
  → error: "expected: (unify <atom> <pattern> <then> <else>), found: …"
```

### 6.7.3 `unify` vs `match`

`unify` is the **branching** form at the kernel level. `match` (the
stdlib op, §14.3) is a *different* operation: it queries a space for
atoms matching a pattern. They are not interchangeable.

### 6.7.4 Non-determinism

If the matching relation produces multiple Bindings elements (e.g. via
custom grounded matchers, §4.3.1), `unify` produces **multiple** result
branches, one per element. The `then` template is evaluated for each.

## 6.8 `cons-atom` [N]

**Syntactic form:** `(cons-atom h (t₁ t₂ … tₙ))` — prepend head to tail.

### 6.8.1 Rule

```
current atom = (cons-atom h (t₁ … tₙ))   (tail must be an Expression)
result = (h t₁ … tₙ)
────────────────────────────────────────  (E-CONS)
⟨⟦⟨⟦(cons-atom h (t₁ … tₙ))⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨⟦(h t₁ … tₙ)⟧ finished, θ⟩⟧ :: P, F, Σ⟩
```

### 6.8.2 Arity and shape errors

```
current atom = (cons-atom …) with arity ≠ 2 or second arg not an Expression
────────────────────────────────────────  (E-CONS-BAD-SHAPE)
  → error: "expected: (cons-atom <head> (: <tail> Expression)), found: …"
```

### 6.8.3 Edge cases

- `(cons-atom h ())` → `(h)` — prepending to empty tail yields a singleton.
- `(cons-atom h (a b c))` → `(h a b c)`.
- `(cons-atom (x y) (a b))` → `((x y) a b)` — head may be any atom.

## 6.9 `decons-atom` [N]

**Syntactic form:** `(decons-atom (h t₁ t₂ … tₙ))` — split into head
and tail; requires a **non-empty** expression argument.

### 6.9.1 Rule

```
current atom = (decons-atom (h t₁ … tₙ))   (n ≥ 0, i.e. the argument is non-empty)
result = (h (t₁ … tₙ))
────────────────────────────────────────  (E-DECONS)
⟨⟦⟨⟦(decons-atom (h t₁ … tₙ))⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨⟦(h (t₁ … tₙ))⟧ finished, θ⟩⟧ :: P, F, Σ⟩
```

Note the result is a 2-element expression: head, then a tail-wrapper
expression. Even when `n = 0` (single-element input), the tail wrapper
is the unit atom `()`.

### 6.9.2 Empty-argument error

```
current atom = (decons-atom ())   (arg is empty expression)
────────────────────────────────────────  (E-DECONS-EMPTY)
  → error: "expected: (decons-atom (: <expr> Expression)) with non-empty expr, found: …"
```

### 6.9.3 Shape error

```
current atom = (decons-atom x)   where x is not an Expression
────────────────────────────────────────  (E-DECONS-BAD-SHAPE)
  → error: "expected: (decons-atom (: <expr> Expression)), found: …"
```

### 6.9.4 Relationship with cons-atom [N]

For any non-empty expression `E = (h t₁ … tₙ)`:

```
(cons-atom h (t₁ … tₙ)) = E
(decons-atom E) = (h (t₁ … tₙ))
```

For arbitrary atoms `h` and any expression `T`:

```
(decons-atom (cons-atom h T)) = (h T)
```

## 6.10 `function` and `return` [N]

**Syntactic form:** `(function e)` where `e` is an Expression. Creates
a scope that evaluates `e` in a loop until `(return r)` is reached,
then returns `r` as the overall result.

### 6.10.1 Function start

```
current atom = (function body)   (body is an Expression)
outer_frame = ⟦(function body), prev, function_ret, V (copied from prev), d, false⟧
inner_frame = atom_to_stack(body, Some(outer_frame))
────────────────────────────────────────  (E-FUNCTION-START)
⟨⟦⟨⟦(function body)⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨inner_frame, θ⟩⟧ :: P, F, Σ⟩
```

### 6.10.2 Return to function

When the body's evaluation produces an atom `r`:

```
function_ret handler called with r and bindings θ:
  case r = (return result):
     complete the function frame with `result`
  case r is an embedded kernel op:
     re-enter evaluation: push atom_to_stack(r, Some(self)) onto the plan
  else:
     produce Error with code NoReturn
────────────────────────────────────────  (E-FUNCTION-RETURN / E-FUNCTION-LOOP / E-FUNCTION-NO-RETURN)
```

Precise rules:

```
r = (return result)
──────────────────────────────────────────────  (E-FUNCTION-RETURN)
function_ret(self, r, θ)  =  Some( ⟦result⟧ finished, θ )

is_embedded_op(r)
──────────────────────────────────────────────  (E-FUNCTION-LOOP)
function_ret(self, r, θ)  =  Some( atom_to_stack(r, Some(self)), θ )

¬(r = (return …))   ∧   ¬ is_embedded_op(r)
ancestor_atom = self.prev.atom (or r if self.prev is None)
──────────────────────────────────────────────  (E-FUNCTION-NO-RETURN)
function_ret(self, r, θ)  =  Some( ⟦(Error ancestor_atom NoReturn)⟧ finished, θ )
```

### 6.10.3 `(return r)` outside a `function`

If `(return r)` appears in a context where no enclosing `function` is
present, it is treated as data (§6.3.4): returned as-is. Use of `return`
outside `function` is strongly discouraged.

### 6.10.4 Shape error

```
current atom = (function non-expr)   where arg is not Expression
────────────────────────────────────────  (E-FUNCTION-BAD-SHAPE)
  → error: "expected: (function (: <body> Expression)), found: …"
```

## 6.11 `collapse-bind` [N]

**Syntactic form:** `(collapse-bind a)` — collect **all** alternative
evaluations of `a` into a single result expression, where each
alternative is represented as a pair `(result bindings)`.

### 6.11.1 Collapse start

```
current atom = (collapse-bind a)
outer_frame = ⟦(collapse-bind <finished-list> <bindings>), prev, collapse_bind_ret, V, d, false⟧
  (the outer frame's atom is a three-element expression:
   head = collapse-bind, second = mutable list of accumulated pairs,
   third = the bindings at collapse-bind entry, stored as a grounded atom)
inner_frame = atom_to_stack(a, Some(outer_frame))
dummy_end_frame = ⟦Empty, Some(outer_frame), no_handler, ∅, d+1, true⟧
  (a sentinel that signals "all alternatives done" to the collapse_bind_ret)
────────────────────────────────────────  (E-COLLAPSE-START)
⟨⟦⟨⟦(collapse-bind a)⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨dummy_end_frame, θ⟩; ⟨inner_frame, θ⟩⟧ :: P, F, Σ⟩
```

Both frames share the same outer frame (by reference). The dummy_end is
scheduled **first** (evaluated last in LIFO order); `inner_frame` is
scheduled next (evaluated immediately).

### 6.11.2 Alternative collection

When any alternative of the nested evaluation finishes with result `r`
and bindings `θ_r`:

```
collapse_bind_ret handler called with r and θ_r:
  if r = Empty:
    do nothing (this alternative is discarded)
    return None  (no new plan element from this child)
  else:
    append (r, θ_r) to the outer frame's accumulated list
    return None
────────────────────────────────────────  (E-COLLAPSE-ACCUM)
```

### 6.11.3 Collapse completion

The dummy_end_frame (the sentinel) is the final child to propagate. When
it completes:

```
collapse_bind_ret handler called with Empty (the sentinel):
  - All other alternatives have been accumulated.
  - Take ownership of the outer frame (it is reference-counted; this is the
    last reference after the sentinel runs).
  - Construct result = Expression([(a₁, θ_resolve(θ₁, var_x) for each alt)…])
  - Return completed frame with that result and the ORIGINAL pre-collapse
    bindings.
────────────────────────────────────────  (E-COLLAPSE-DONE)
  → the outer (collapse-bind) frame completes with:
    result = (alt₁ alt₂ … altₙ)
    where altᵢ = ((resultᵢ) (θᵢ as grounded bindings atom))
    bindings = original θ (pre-collapse)
```

### 6.11.4 Non-observable ordering inside the collapse result

The order of alternatives inside the collapsed result expression is
**implementation-defined**. Conformance tests that compare
collapse-bind results MUST sort the output or declare it
order-insensitive (`order_significant: false`).

### 6.11.5 Arity and shape errors

```
current atom = (collapse-bind)   or  (collapse-bind a₁ a₂ …)
────────────────────────────────────────  (E-COLLAPSE-BAD-SHAPE)
  → error: "expected: (collapse-bind <atom>), found: …"
```

### 6.11.6 Relationship to stdlib `collapse` [N]

The stdlib `collapse` (§11.9) wraps `collapse-bind` with a step that
strips the bindings:

```
(collapse a) ≅ (chain (collapse-bind a) $pairs
                 (chain (map-atom $pairs $p (car-atom $p)) $results
                   $results))
```

The exact elaboration is given in §11.9.

## 6.12 `superpose-bind` [N]

**Syntactic form:** `(superpose-bind E)` where `E` is an Expression of
the form produced by `collapse-bind`: `((r₁ b₁) (r₂ b₂) …)`.

### 6.12.1 Rule

```
current atom = (superpose-bind ((r₁ b₁) (r₂ b₂) … (rₙ bₙ)))
For each i in 1..n:
   θᵢ = (bᵢ as Bindings) ⊕ θ, filtering has_loops
   produce alternative: ⟦rᵢ⟧ finished, θᵢ
────────────────────────────────────────  (E-SUPERPOSE-BIND)
⟨⟦⟨⟦(superpose-bind E)⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨⟦r₁⟧ finished, θ₁⟩; …; ⟨⟦rₙ⟧ finished, θₙ⟩⟧ :: P, F, Σ⟩
```

Where each `bᵢ` MUST be a grounded atom wrapping a Bindings value (the
form produced by collapse-bind).

### 6.12.2 Shape error

```
current atom = (superpose-bind E)
E is not an expression OR some child is not a 2-element (atom bindings) pair
────────────────────────────────────────  (E-SUPERPOSE-BIND-BAD-SHAPE)
  → error: "expected: (superpose-bind (: <collapsed> Expression)), found: …"
      or panic on malformed pair (ideally, graceful error)
```

### 6.12.3 Composition with collapse-bind [N]

For any atom `a`:

```
(superpose-bind (collapse-bind a))  ≅  a
```

in the sense that the superposition of collapse yields the same multi-set
of observable outcomes as direct evaluation of `a`.

## 6.13 `metta` [N]

**Syntactic form:** `(metta a T S)` — evaluate `a` (with expected type
`T`) in space `S` using the full (type-driven) MeTTa interpreter.

This instruction is the kernel-level handle to the top-level interpreter
(§07). It is distinct from `eval` because it performs type-driven
dispatch, argument evaluation, and error-preferring resolution — details
specified in §07.

### 6.13.1 Rule

```
current atom = (metta a T S)   where S is a DynSpace-wrapping grounded atom
────────────────────────────────────────  (E-METTA)
⟨⟦⟨⟦(metta a T S)⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨atom_to_stack(call_native_atom(metta_impl, "metta_impl", (a T S)), prev), θ⟩⟧ :: P, F, Σ⟩
```

`metta_impl` is a distinguished native function (in HE, a Rust function)
implementing the top-level interpreter (see §07). Its observable
behaviour is fixed by §07.

**Implementation note — CPS split [I].** HE's `metta_impl` is
internally split into `metta_call` and `metta_call_return` linked by
a `CHAIN_SYMBOL` continuation (`lib/src/metta/interpreter.rs:1440`).
The kernel sees two transitions per user-visible `(metta …)` call:
first the `chain` that schedules the `eval`-based evaluation, then
the `call_native`-wrapped continuation that processes the result. The
two-step split is not semantically observable but affects stack-depth
accounting — the `(metta …)` depth is unchanged across the split.
Conforming implementations may use either a single-step
implementation or the CPS split; stack-overflow behaviour (§6.3.3)
MUST agree regardless.

### 6.13.2 Shape error

```
current atom = (metta …) with arity ≠ 3 or S is not a DynSpace
────────────────────────────────────────  (E-METTA-BAD-SHAPE)
  → error: "expected: (metta atom type space), found: …"
```

### 6.13.3 Stack overflow check fires here [N]

The `(metta …)` instruction is the primary place where the stack-overflow
check (§6.3.3) triggers: each user-visible MeTTa call corresponds to one
`(metta …)` instruction, so the stack depth at `(metta …)` is a reliable
proxy for user-visible recursion depth.

## 6.14 `call-native` [N]

**Syntactic form:** `(call-native NAME F ARGS)` — invoke the Rust function
`F` (a grounded atom wrapping a function pointer) with arguments `ARGS`
and function name `NAME` (for stack-trace annotation). The result is a
sequence of `(result, bindings)` pairs.

### 6.14.1 Rule

```
current atom = (call-native NAME F ARGS)   where F is a function-pointer grounded atom
results = F(ARGS, θ)    -- a (potentially empty) sequence of (atom, bindings) pairs
for each (rᵢ, θᵢ) in results:
  frameᵢ = atom_to_stack(rᵢ, call_stack(NAME, ARGS, vars, prev))
────────────────────────────────────────  (E-CALL-NATIVE)
⟨⟦⟨⟦(call-native NAME F ARGS)⟧, θ⟩⟧ :: P, F', Σ⟩
  → ⟨⟦⟨frame₁, θ₁⟩; …; ⟨frameₙ, θₙ⟩⟧ :: P, F', Σ⟩
```

### 6.14.2 Shape error

```
current atom = (call-native …) with wrong arity or F not a function-pointer
────────────────────────────────────────  (E-CALL-NATIVE-BAD-SHAPE)
  → error: "expected: (call-native func args), found: …"
```

### 6.14.3 Availability [N]

`call-native` is **not callable from MeTTa source code** (because it
requires a grounded function-pointer atom that MeTTa source cannot
construct). It exists only to allow grounded operations to return
further work to the kernel scheduler. Practical use is limited to
stdlib internals.

## 6.15 `context-space` [N]

**Syntactic form:** `(context-space)` — nullary; reifies the current
interpretation context's space.

### 6.15.1 Rule

```
current atom = (context-space)
S_current = Σ (the space in the current configuration)
────────────────────────────────────────  (E-CONTEXT-SPACE)
⟨⟦⟨⟦(context-space)⟧, θ⟩⟧ :: P, F, Σ⟩
  → ⟨⟦⟨⟦(Atom::gnd Σ)⟧ finished, θ⟩⟧ :: P, F, Σ⟩
```

### 6.15.2 Arity error

```
current atom = (context-space a …)   (any argument)
────────────────────────────────────────  (E-CONTEXT-SPACE-ARITY)
  → error: "expected: (context-space), found: …"
```

## 6.16 Multi-step transition `⇒*` [N]

The multi-step transition `⇒*` is the reflexive-transitive closure of
`→`:

```
C ⇒* C'   iff   C = C'   or   ∃ C''.  C → C''  ∧  C'' ⇒* C'
```

Evaluation of an atom `a` in space `Σ` **terminates** iff
`C_init(a, Σ) ⇒* C_final` for some `C_final` with empty plan.

The observable result is then the multi-set `F` of the final
configuration.

If no such `C_final` exists, evaluation does not terminate. This can
happen even for well-typed programs (MeTTa is Turing-complete, §D.3).

## 6.17 Determinism modulo permutation [N]

Although the plan `P` is presented as a sequence (for implementation
purposes), the **observable** multi-set of finished atoms `F` at any
terminal configuration is determined only by the initial configuration,
up to rule choices in genuinely non-deterministic rules (multiple query
matches, multiple custom-grounded alternatives).

Two sound schedulers of the plan MUST produce the same multi-set of
finished atoms for the same initial configuration. This is the
**determinism-modulo-permutation** property formalised in §D.1.

## 6.18 Turing completeness [N]

The kernel is Turing-complete via the 12 embedded instructions (§6.3.6)
plus `return` (§6.10). A direct encoding of a universal Turing machine
using the kernel is given in §D.3. Consequently:

- Termination is undecidable.
- `StackOverflow` errors are a **policy** (limit) decision, not a
  semantic consequence.

## 6.19 Source reference [I]

- `lib/src/metta/interpreter.rs` — entire kernel implementation.
  - `Stack` structure at lines 55–121.
  - `interpret_step` at lines 269–277.
  - `interpret_stack` dispatcher at lines 374–460.
  - `eval`, `eval_impl` at lines 492–557.
  - `chain`, `chain_to_stack`, `chain_ret` at lines 657–702.
  - `function_to_stack`, `function_ret` at lines 704–744.
  - `collapse_bind`, `collapse_bind_ret` at lines 746–792.
  - `superpose_bind` at lines 893–918.
  - `decons_atom`, `cons_atom` at lines 843–870.
  - `unify`, `unify_to_stack` at lines 798–841.
  - `metta_sym` at lines 940–952.
  - `context_space` at lines 954–965.
  - `call_native_symbol` at lines 922–938.

- `docs/minimal-metta.md` — informal precursor spec, superseded.

## 6.20 Conformance tests [N]

`conformance/T04-kernel/` contains the normative test suite for this
section. Test categories:

- `001-020` `eval` (grounded, query, embedded, errors, non-determinism).
- `021-040` `chain` (substitution, variable scope, nested chains).
- `041-055` `function`/`return` (normal return, NoReturn error, nested).
- `056-075` `unify` (match/fail branching, custom-grounded matchers).
- `076-085` `cons-atom`/`decons-atom` (edge cases, empty expressions).
- `086-095` `collapse-bind`/`superpose-bind` (round-trip, alternative
  accumulation, ordering).
- `096-100` `metta`, `evalc`, `context-space`, `call-native`.
