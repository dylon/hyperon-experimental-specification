# 08 — Edge Cases

This document collects situations that lie outside the
straightforward bisim path of `06-bisim-proof-recipe.md`. Each
section explains the issue, gives the technique for handling it,
and shows where the worked example or other artefacts already
treat it.

Topics:

1. **Side-effect streams** under sub-profile ST (§19.1.3).
2. **Concurrency** (§21) — currently aspirational.
3. **Custom matchers** beyond the Gnd × Gnd case.
4. **Multi-result reductions** (`superpose-bind`,
   `collapse-bind`).
5. **Performance non-equivalence**.
6. **Partial conformance** — when your runtime intentionally
   refuses to handle some programs.
7. **Compilation correctness** — for runtimes that target
   another language.
8. **Ad-hoc invariants** stronger than `wf_config`.

---

## 8.1 Side-effect streams

### What's at stake

The MeTTa observable per spec `(§19.1)` is a 4-tuple:

```
observe(I, P) = ⟨ result_directives, error_multiset,
                  side_effect_stream, terminates? ⟩
```

The side-effect stream is the ordered sequence of `println!`,
`trace!`, and other observably-side-effecting operations. Under
sub-profile ST (the default), order matters; under sub-profile
MT-Shared, only the per-thread order is observable (§21).

The current `R_mini` in `Examples/SmallSubLang.v` does NOT
include a side-effect-stream component. BISIM-MINI's worked
example is over the kernel only, which has no side-effecting
rules. Real implementations have `println!` and `trace!`, so a
real R must compare the streams.

### Technique

Augment your configuration to track side effects:

```coq
(* Add to your config (or separate parallel value) *)
Definition side_effect_event : Type := …
Definition side_effect_stream : Type := list side_effect_event.

(* Augmented config record *)
Inductive config_with_se : Type :=
  | CfgSE : list plan_elem -> list (atom * subst_list) -> space
                                -> side_effect_stream -> config_with_se.
```

Every step rule that emits a side effect appends to the stream:

```coq
| Step_PrintLn :
    forall args s p f sp se,
      step_se (CfgSE (Expr [Sym "println!" :: args], s) :: p f sp se)
              (CfgSE (unit_atom, s) :: p f sp (se ++ [PrintLnEvent args]))
```

Augment `R` with a clause comparing streams pointwise:

```coq
Definition R_I_se (c_I c_HE : config_with_se) : Prop :=
  R_I (cfgse_to_cfg c_I) (cfgse_to_cfg c_HE) /\
  cfgse_se c_I = cfgse_se c_HE.
```

Augment R.3:

```coq
Theorem simulation_R3_observe_se :
  forall c_I c_HE, R_I_se c_I c_HE ->
    observable_full c_I = observable_full c_HE.
```

For sub-profile ST, the equality is strict ordered-list. For
sub-profile MT-Shared, partial-order equivalence (per-thread
order only).

### How HE handles this

HE 0.2.10 emits side effects as I/O calls during evaluation; the
observable stream is the standard-output stream. The kernel
mechanization currently abstracts this away; for a vendor whose
runtime emits the same standard-output sequence, R.3-with-stream
is straightforward.

### When this becomes non-trivial

- Your runtime buffers side effects and flushes them in batches:
  the per-step granularity differs from HE. Workaround: weaken
  the stream comparison to be insensitive to flush boundaries.
- Your runtime emits events to a different sink (e.g. logger,
  observer): the comparison needs an adapter that maps your sink
  to a normalised event stream.

---

## 8.2 Concurrency (§21)

### Status: aspirational

Spec `(§21)` documents sub-profiles MT-Shared, MT-Snapshot, and
MT-Partitioned for multi-threaded MeTTa. None of these are
mechanised in the current Rocq formalisation, and HE 0.2.10
implements only sub-profile ST (single-threaded).

If your runtime supports concurrent evaluation, the bisim claim
is automatically restricted to sub-profile ST (sequential
program execution).

### What concurrency would require

A full MT-Shared bisim would need:

1. **Schedule-relative bisimilarity** (spec §19.5): for each
   schedule σ (a permutation of concurrent atomic operations),
   the I-side and HE-side observe equally.
2. **Linearisability** of space mutations: per `(§21.3)`, every
   space operation has a linearisation point. The bisim must
   align linearisation points.
3. **Happens-before agreement**: causal ordering of side-effect
   events.

The current mechanization has no infrastructure for any of this.
Implementing it is a separate workstream.

### Workaround for ST-only bisims

If your runtime *can* be configured to run single-threaded, your
bisim claim should explicitly state sub-profile ST. Document this
in your release notes:

> Bisimilarity claim: under sub-profile ST (the default
> `pragma! sub-profile ST` setting), `<your_runtime>` produces
> observably-equivalent results to MeTTa HE for every MeTTa
> program. MT sub-profiles are not yet covered by this proof.

---

## 8.3 Custom matchers beyond `Gnd × Gnd`

### What's covered

The mechanization's `match_atoms_set_eq_compat` lemma
(`Matching.v`) covers custom matchers when the matched-against
atom is `Gnd g` with `gv_has_custom_match g = true`. This handles
most "grounded operation as matcher" cases.

### What's not covered

If your runtime supports custom matchers on:

- **Symbols** (e.g. a custom matcher for `Sym "regex"` against
  string atoms) — this is not how spec §4.1.1 is structured. The
  spec only allows custom matchers on grounded operands (§4.1.1
  left-first dispatch dispatches on Gnd presence, not arbitrary
  atom shapes).
- **Expressions with custom-matcher heads** (e.g. `(my-matcher
  $x)` where `my-matcher` is a Sym registered as a matcher) —
  this is non-standard; verify your runtime actually does this.

If your custom matchers genuinely operate on non-Gnd shapes, your
`step_I` rules will need additional cases that don't correspond
to anything in HE's `step`. R.2 then can't simply mirror HE; you
need to translate your matcher firings into equivalent HE
sequences (e.g. desugaring your matcher into a `unify` chain).

This is a substantial deviation; consider whether your runtime
genuinely needs this feature or whether it can be reframed as
custom grounded operations.

---

## 8.4 Multi-result reductions

### What's at stake

Several kernel rules produce multiple plan elements
(non-determinism):

- `Step_Eval_Query` spawns one plan element per matching equation.
- `Step_SuperposeBind` spawns one plan element per child of the
  argument expression.
- `Step_Eval_Gnd` spawns one plan element per result returned by
  `execute`.

In HE, these are **deterministic in their multi-set**: the same
equations / children / results produce the same multi-set of
plan elements (modulo iteration order, which spec-3.0.4 made
implementation-defined per `(§5.10)`).

If your runtime spawns these plan elements in a different order
or with different multiplicities, R.2's R-preservation will fail.
The fix is one of:

- **Match the order.** If you can configure your runtime to use
  HE's iteration order (insertion-order on spaces, source-code
  order on superpose arguments), the bisim is straightforward.
- **Multi-set R.** Augment R to compare multi-sets rather than
  ordered lists. The `Forall2 applied` clause in `R_mini`
  becomes `Permutation_Forall2` or similar. This is slightly
  more involved but standard.
- **Plan reordering via `plan_order_independence`.** The cited
  axiom in `PlanOrder.v` says permuting the plan doesn't change
  the finished multiset. Use it to absorb iteration-order
  differences into a single bisim step.

### How HE handles this

HE produces results in the order that `query_space` returns them
(internal trie iteration order; insertion-order for shallow atom
shapes per spec-3.0.4 `(§5.10)`). Two HE installations with the
same space content produce the same iteration order
deterministically.

Your runtime's iteration order need not match HE's at the
*sequence* level; only at the *multi-set* level (per
`plan_order_independence`).

---

## 8.5 Performance non-equivalence

The bisim says nothing about performance. One implementation can
be exponentially slower than the other and still bisimulate.

This is a feature, not a bug: bisimilarity is purely behavioural.
Performance equivalence (O(...) bounds, latency, memory) is a
*separate* property, typically called *complexity bisimulation*
or *resource-aware bisimulation*. The MeTTa mechanization makes
no claim about it.

For users, this means: a vendor's bisim proof certifies
correctness, not speed. If your runtime is slower than HE on some
class of programs, that's not a bisim failure — it's a separate
engineering consideration.

---

## 8.6 Partial conformance

### What's allowed

Your runtime might not implement *every* MeTTa rule. For
example:

- No `superpose-bind` (your runtime's lack of non-determinism).
- No `metta` nested invocation (your runtime's lack of
  meta-evaluation).
- No `(pragma! …)` (your runtime is pragma-agnostic).

The bisim claim is then **scoped** to the subset of programs your
runtime handles. Two ways to express this:

- **Subset of constructors.** Your `step_I` has fewer
  constructors than HE's `step`. R.2-FORWARD has fewer cases
  (only the ones your runtime supports); R.2-BACKWARD has *more*
  cases (every HE rule, even ones your runtime doesn't have) —
  for the cases your runtime doesn't handle, you need to either:
  - Show that those HE rules don't occur in well-formed programs
    (with explicit hypothesis on the input).
  - Conditionally restrict the bisim to "input atoms not
    requiring rule X" via a precondition on R.

- **Conditional bisim.** State the bisim as conditional on a
  predicate `supports_program` on the input atom. The bisim is
  unconditional within `supports_program`'s scope.

### Worked-example precedent

The `simulation_R2_step_match_backward_fresh` lemma in
`SmallSubLang.v` is conditional on a freshness predicate. The
final theorem `bisim_I_mini_HE_mini_unconditional` makes the
condition unconditional via `wf_config`. Your bisim can follow
this pattern: define a predicate capturing your runtime's
support scope, prove it's preserved by initial configurations,
and make the bisim conditional on it.

---

## 8.7 Compilation correctness

### When this matters

If your runtime is a MeTTa-to-X compiler (where X is another
language: Rholang, JVM bytecode, WASM, etc.), the bisim has two
levels:

1. **MeTTa-level bisim.** Your runtime's *abstract* MeTTa
   semantics matches HE. Modelled by `step_I` at the MeTTa-atom
   level.
2. **Compilation correctness.** The X-language code your
   compiler emits, when run, produces the same observable as
   running the MeTTa semantics.

The MeTTa-level bisim is what `06-bisim-proof-recipe.md`
addresses. Compilation correctness is a separate proof:

```coq
Theorem compile_correct :
  forall a Σ,
    observable_run_X (compile a) =multi-set
    observable_run_kernel a Σ.
```

Where `observable_run_X` is the X-language's run function applied
to the compiled program, and `observable_run_kernel` is what the
kernel's `step_star` produces.

This is heavier but produces the strongest possible guarantee.
Many vendors start with the MeTTa-level bisim and defer
compilation correctness to a follow-on proof.

### Mechanizing compilation correctness

You'd need to:

1. Mechanize the X-language's reduction relation in Coq.
2. Define `compile : atom → X-program`.
3. Prove the bisim between MeTTa-kernel-on-original and
   X-on-compiled.

For Rholang specifically, prior work on Rholang's reduction
semantics (rho-calculus) provides the starting point. For other
targets, the proof depth depends on the target's complexity.

---

## 8.8 Ad-hoc invariants stronger than `wf_config`

The worked example uses `wf_config` to capture chain-variable
freshness. Some vendors may need stronger invariants:

- **`deep_clean_config`** (already in `Examples/SmallSubLang.v`):
  no chain-ret marker shape *anywhere* in the recursive structure
  of plan-element atoms. Useful when your runtime's matcher might
  produce chain-ret-shaped atoms incidentally.
- **Type-soundness invariant**: every plan element is well-typed
  under the current space. Useful if your runtime relies on
  type-soundness for correctness (e.g. avoiding runtime type
  errors).
- **Module-context invariant**: the runner's pragma table is
  consistent with the imports' pragma tables. Useful for
  multi-module runtimes.

Each invariant follows the `wf_config` pattern:

1. Define the predicate.
2. Prove `wf_init` (initial configurations satisfy it).
3. Prove `wf_step_preservation` (if the precondition held before,
   it still holds after a step).
4. State the bisim conditional on the predicate; show via the
   preservation that the predicate holds at all reachable
   configurations.

The mechanization's `deep_clean_config` (in
`Examples/SmallSubLang.v`) is fully proven for `wf_init`; the
`wf_step_preservation` for it is left as a follow-on (the
worked example doesn't need it because the BISIM-MINI proof's
backward direction is *already* conditional on `wf_config` of
the *current* configuration, which the user supplies).

---

## 8.9 Recap

The "easy bisim" path is:

```
   Phase 1–5 of 06-bisim-proof-recipe.md
   No side effects (or simple stream comparison)
   No concurrency (sub-profile ST)
   No custom non-Gnd matchers
   Multi-result rules: HE iteration order
   No compilation correctness needed
   Implementation handles every kernel rule
```

The "hard bisim" path adds:

```
   + Side-effect streams (R augmented with se clause)
   + Concurrency (separate proof for each MT sub-profile)
   + Non-Gnd custom matchers (additional R.2 cases)
   + Multi-set R (Permutation_Forall2)
   + Partial conformance (conditional R)
   + Compilation correctness (separate theorem)
   + Stronger invariants (wf_config_<vendor>)
```

If your runtime fits the easy path, the bisim is achievable in
weeks; if it fits the hard path, the proof can take months. Plan
accordingly.

The next document, `09-verification-and-release.md`, walks
through the build / verification pipeline and explains how to
present your bisim as a public claim.
