# 04 — The R.1–R.4 Framework

The bisimulation between an alternative MeTTa implementation `I`
and the reference HE is exhibited as a binary relation
`R ⊆ Conf_I × Conf_HE` together with four discharge obligations:

| Obligation | Name                      | What it ensures                                          |
|------------|---------------------------|----------------------------------------------------------|
| R.1        | Initial agreement         | The starting configurations of `I` and HE are R-related. |
| R.2        | Step matching             | R is preserved by single steps in **both directions**.   |
| R.3        | Observation compatibility | R-related configurations have equal observables.         |
| R.4        | Termination preservation  | R-related configurations terminate together.             |

This document presents each obligation: the intuition, the formal
statement in Unicode math, the corresponding mechanization
artefact, and notes on how the obligation is discharged.

The diagram in `diagrams/r1-r4-flow.txt` provides a graphical
overview of how R.1–R.4 fit together.

The framework is a particular instantiation of the standard
bisimulation template (Park 1981, Milner 1989) — see
`02-theoretical-foundations.md` and `citations.md`.

---

## 4.1 R.1 — Initial agreement

### Intuition

Whatever your implementation does for a brand-new program, HE does
the same. There are no implementation-specific "warmup" steps that
could put the two systems in different starting states.

### Formal statement

```
R.1   ∀ a Σ.  R  (init_cfg_I a Σ)  (init_cfg_HE a Σ)
```

For every input atom `a` and starting space `Σ`, the relation R
holds between `I`'s initial configuration and HE's initial
configuration on the same input.

### Mechanization

In `mechanization/Examples/SmallSubLang.v` the worked example
discharges this as:

```coq
Theorem simulation_R1_init :
  forall (a : atom) (sp : space),
    R_mini (init_cfg a sp) (init_cfg a sp).
Proof.
  intros a sp. apply R_mini_refl.
Qed.
```

(`SmallSubLang.v:224–229`.) Trivial in BISIM-MINI because both
sides start with the *same* `init_cfg` (the I-mini and HE-mini
share the kernel's `init_cfg` definition). For your bisim, if your
implementation defines its own `init_cfg_I`, you must show R.1
between `init_cfg_I a sp` and `init_cfg_HE a sp`. This is usually
trivial too: they should produce the same plan, finished list, and
space modulo binding-representation differences.

### Common pitfalls

- **You define `init_cfg_I` to include extra metadata** (e.g.
  pre-loaded standard library, runner state). If that metadata
  isn't observable, R.1 still holds — R should not require
  pointwise equality on non-observable metadata. If it *is*
  observable (e.g. it changes the result), HE must have the same
  metadata, or R.1 fails (and rightly so).
- **You initialise variable IDs differently.** R should compare
  applied atoms via canonicalisation (`Atoms.v:canonicalize_atom`),
  not via raw variable IDs. The `applied` projection in
  `Examples/SmallSubLang.v:196–198` already handles this.

---

## 4.2 R.2 — Step matching

### Intuition

The two systems take "matching" steps. Whenever your
implementation moves from one state to another, HE has a
corresponding sequence of moves that lands on a state related to
yours; symmetrically, every HE step has a matching sequence of
your steps.

This is the substantive proof obligation. The other three are
typically easy; R.2 is where most of the work happens.

### Formal statement

R.2 has two halves: forward (every I-step is matched) and backward
(every HE-step is matched).

```
R.2-FORWARD
            R c_I c_HE       step_I c_I c_I'
   ─────────────────────────────────────────────
       ∃ c_HE'.  step_star c_HE c_HE'  ∧
                R c_I' c_HE'

R.2-BACKWARD
            R c_I c_HE       step_HE c_HE c_HE'
   ──────────────────────────────────────────────
       ∃ c_I'.   step_star_I c_I c_I'  ∧
                R c_I' c_HE'
```

(In Coq, `step_star` is `Kernel.v`'s reflexive-transitive closure
of `step`. Allowing `step_star` rather than a single `step` lets
your implementation take multiple internal steps to match a single
HE step, e.g. when a single HE rule is implemented by several
intermediate moves on your side.)

### Mechanization

In the worked example:

```coq
Theorem simulation_R2_step_match_forward :
  forall c_I c_I',
    step_I c_I c_I' ->
    exists c_HE', step c_I c_HE' /\ R_mini c_I' c_HE'.
Proof.
  intros c_I c_I' Hstep.
  inversion Hstep; subst.
  - (* Case 1: Step_I_Eval_Query (E-EVAL-QUERY) *)
    eexists. split.
    + apply Step_Eval_Query with (results := query_space sp a);
        [reflexivity | assumption].
    + apply R_mini_refl.
  - (* Case 2: Step_I_Eval_NoRed (E-EVAL-NORED) *)
    …
  …
Qed.
```

(`SmallSubLang.v:278+`.) The proof structure is:

1. Introduce the hypothesis `step_I c_I c_I'`.
2. `inversion` to do case analysis on which constructor of
   `step_I` fired.
3. Per case, **construct the HE step** (`step c_I c_HE'`) and
   **prove R is preserved** (`R_mini c_I' c_HE'`).

Most cases are trivial — your `step_I` constructor mirrors HE's
`step` constructor exactly, so the HE step you construct is the
"same rule on the same input", and R is preserved by reflexivity
(`R_mini_refl`).

Substantive cases occur where your step rule **differs** from HE's:
e.g. the BISIM-MINI's `Step_I_Chain_Cont` uses `merge_extend`
instead of `extend`, but produces the same applied atom under
freshness — that case requires `apply_subst_extend_merge_eq`
(`Bindings.v:600+`) to show R-preservation.

### Why both directions?

Forward alone is "I is no fancier than HE": every I-step has an
HE counterpart. Backward is "I is no slower than HE": every HE
step is matched. Together, they say: the two systems "step in
lockstep" modulo R.

If you only prove forward, you've shown a *simulation* but not a
*bisimulation*. Simulation lets HE compute results that I doesn't,
which would mean `I` is incomplete vs. HE.

### Subtleties

- **`step_star` rather than `step`.** Lets you absorb multiple
  internal moves on your side into a single HE step. Useful when
  your implementation is more granular than HE (e.g. you compile
  to a target language whose individual reductions don't
  correspond 1-to-1 with kernel rules).
- **Conditional R.2.** If your step rules diverge from HE in ways
  that require additional invariants (e.g. variable freshness),
  R.2 may need a precondition. The worked example's
  `simulation_R2_step_match_backward_fresh` is conditional on a
  freshness predicate; the spec scope normatively excludes
  programs where the precondition fails. See
  `08-edge-cases.md` for the partial-conformance pattern.
- **Inversion produces all your cases at once.** `inversion Hstep`
  generates one Coq subgoal per `step_I` constructor. If you have
  19 constructors, you'll have 19 subgoals to dispatch.

---

## 4.3 R.3 — Observation compatibility

### Intuition

Whatever the user observes from your implementation matches what
they would observe from HE on the same program. "Observable" is
defined per spec `(§19.1)` as a tuple of (results-multi-set,
errors-multi-set, side-effect-stream, terminates).

### Formal statement

```
R.3   ∀ c_I c_HE.   R c_I c_HE  →
                    observable c_I  ≡  observable c_HE
```

The relation `≡` here is multi-set equality on the result and
error components, modulo α-equivalence on atoms (`Atoms.v:
canonicalize_atom`). For sub-profile ST, the side-effect stream is
ordered-list equality. The termination component is strict
Boolean equality (covered by R.4).

### Mechanization

In the worked example, the observable is the multi-set of finished
atoms (after `applied` projection):

```coq
Definition observable (c : config) : list atom :=
  List.map applied (cfg_finished c).

Theorem simulation_R3_observe :
  forall c_I c_HE, R_mini c_I c_HE ->
    observable c_I = observable c_HE.
Proof.
  intros c_I c_HE Hrel.
  destruct Hrel as [_ [_ [_ [_ Hfin]]]].
  unfold observable.
  induction Hfin as [|x y l l' Hxy Hrest IH]; simpl.
  - reflexivity.
  - rewrite Hxy. rewrite IH. reflexivity.
Qed.
```

(`SmallSubLang.v:252–262`.) The proof unpacks the `Forall2 …
applied …` clause from `R_mini` and walks the finished-list pair
inductively.

### What the proof actually says

`R_mini` requires the two finished lists to be pointwise equal on
their `applied` atoms (the multi-set semantics is achieved by
matching position-by-position, since R.2 produces matching steps
in lockstep). The proof induction therefore reduces to the
hypothesis pair list, lifting equality through the list
structure.

For richer observables (side-effect streams, error multi-sets),
R should be augmented with corresponding clauses comparing those
components, and R.3 with corresponding induction.

### Common extensions

- **Side-effect stream.** If your implementation issues
  `println!` / `trace!` calls, R.3 must compare the streams in
  order (under sub-profile ST). Add a `cfg_side_effects` field to
  configs (or piggyback on the existing `finished` slot, treating
  side-effect events as special atoms).
- **Error multi-set.** Errors are part of the observable (spec
  `(§19.1)`); R must require their pointwise equality.

See `08-edge-cases.md` for the side-effect extension pattern.

---

## 4.4 R.4 — Termination preservation

### Intuition

Your implementation halts on a program iff HE halts. There is no
program that one of you can reduce to completion that the other
cannot.

### Formal statement

```
R.4   ∀ c_I c_HE.  R c_I c_HE  →
                  ( is_final c_I  ↔  is_final c_HE )

where  is_final c  ⟺  cfg_plan c = []
```

Two configurations are R-related and one is final ⟺ the other is
final. Equivalently, if your computation hangs, HE's computation
on the same program also hangs; if your computation succeeds, HE's
succeeds.

### Mechanization

```coq
Theorem simulation_R4_terminate :
  forall c_I c_HE, R_mini c_I c_HE ->
    (is_final c_I <-> is_final c_HE).
Proof.
  intros c_I c_HE [_ [Hplen _]].
  unfold is_final. split; intros H.
  - destruct (cfg_plan c_HE).
    + reflexivity.
    + rewrite H in Hplen. simpl in Hplen. discriminate.
  - destruct (cfg_plan c_I).
    + reflexivity.
    + rewrite H in Hplen. simpl in Hplen. discriminate.
Qed.
```

(`SmallSubLang.v:233–245`.) The proof unpacks the plan-length
equality from `R_mini` (one of its components) and uses it to
relate `cfg_plan c_I = []` and `cfg_plan c_HE = []`.

### What R.4 doesn't say

It does NOT say that finite-time termination is preserved. Two
implementations can both hang on the same program, and that's
fine: R.4 says they hang *together*, not that they don't hang.

It does NOT say that termination is decidable. The Halting Problem
applies; you're proving a *relational* property between two
non-decidable execution semantics.

### Why R.4 is usually trivial

In practice, R should always entail plan-length equality at every
step (because R.2 produces matching steps). Once R contains a
clause `length (cfg_plan c_I) = length (cfg_plan c_HE)`, R.4
follows by destructing on whether either list is empty.

If your R has a more elaborate plan structure (e.g. you bundle
multiple plan elements into one), R.4's proof gets slightly more
involved but remains routine.

---

## 4.5 The final bisim theorem

Once R.1–R.4 are discharged, the bisim theorem combines them:

```
bisim_I_HE :
  (∀ c c'. step_I c c' →
           ∃ c_HE'. step c c_HE' ∧ R c' c_HE')   ←── R.2-fwd
  ∧ (∀ c c'. wf_config c → step c c' →
             ∃ c_I'. step_I c c_I' ∧ R c_I' c')   ←── R.2-bkwd
                                              (under wf_config)
```

In the worked example:

```coq
Theorem bisim_I_mini_HE_mini_unconditional :
  (forall c c', step_I c c' ->
                exists c_HE', step c c_HE' /\ R_mini c' c_HE') /\
  (forall c c',
      wf_config c ->
      step c c' ->
      exists c_I', step_I c c_I' /\ R_mini c_I' c').
Proof.
  split.
  - apply simulation_R2_step_match_forward.
  - intros c c' Hwf Hstep.
    apply simulation_R2_step_match_backward_fresh; [assumption|].
    intros result name id t s p f sp Heq.
    apply (wf_config_implies_freshness c result name id t s p f sp);
      assumption.
Qed.
```

(`SmallSubLang.v:667+`.) The theorem packages R.2-forward and
R.2-backward (the latter conditional on `wf_config`) into one
statement; R.1, R.3, R.4 are corollaries.

For your bisim, your final theorem will follow the same pattern.
Its `Print Assumptions` output should report only:

- The five FFI axioms.
- The seven HE-side meta-theorems (transitively, via the imports).
- The host-provided Parameters.

Anything else is a defect.

---

## 4.6 Summary

Each of the four obligations:

```
   R.1: a single line,
        showing initial configs are R-related
   ──── This is usually trivial: same `init_cfg` on both sides.

   R.2: ~ 25 cases (one per kernel step rule),
        showing each I-step has a matching HE-step (and vice versa)
   ──── This is where most proof effort goes. Most cases trivially
        invoke `R_mini_refl`; substantive cases involve
        substitution-correspondence or other lemmas you import
        from `Bindings.v`.

   R.3: a few-line induction,
        showing observables are equal
   ──── Trivial once R compares applied atoms pointwise.

   R.4: a few-line case split,
        showing termination iff plan empty
   ──── Trivial once R compares plan lengths.
```

The next document, `05-worked-example.md`, walks through
`Examples/SmallSubLang.v` to show how each obligation is
discharged in concrete code.
