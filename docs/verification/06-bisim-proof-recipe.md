# 06 — Bisimilarity Proof Recipe

This document is a phase-by-phase walkthrough of producing a
bisimilarity proof for your alternative MeTTa implementation
against HE. It assumes you have read `04-r1-r4-framework.md`
(the obligations) and `05-worked-example.md` (the template).

The recipe is organised into **five phases**, designed so that
you can stop at any phase and have a partial result you can
build on:

```
   Phase 1: Model your step relation (step_I)
   Phase 2: Define R
   Phase 3: Prove R.1, R.3, R.4 (the easy obligations)
   Phase 4: Prove R.2 (the substantive work)
   Phase 5: Discharge FFI axioms + verify with Print Assumptions
```

---

## Phase 1: Model your implementation's reduction

### Goal

Produce a Coq inductive `step_I : config → config → Prop` whose
constructors are in 1-to-1 correspondence with your runtime's
reduction rules. "1-to-1 correspondence" means: each Coq
constructor accurately reflects one rule your runtime executes,
including premises (the rule's preconditions) and conclusion
shape (the configuration produced).

### Architectural choice: kernel-level vs target-level

If your runtime reduces MeTTa **directly** (your runtime's
internal step is essentially the kernel SOS), model `step_I` at
the kernel level — it's the easier path.

If your runtime **compiles** MeTTa to another language (e.g. an
intermediate representation, a target like Rholang, or bytecode),
you have two choices:

- **Kernel-level (Option A).** Pretend your runtime reduces
  MeTTa atoms directly. Define `step_I` at the kernel level
  (mirroring HE's rules). The bisimilarity claim becomes "the
  kernel-level abstract semantics of my runtime matches HE",
  not "my compiled target produces the same observable as HE".
  This is the lighter proof; the gap (compilation correctness)
  is taken on faith.

- **Target-level (Option B).** Define `step_I` as a relation
  between configurations of your *target* language, and add a
  separate compilation-correctness theorem
  `compile_correct : ∀ a, observable_run_target (compile a) =
  observable_run_kernel a`. This is heavier but produces the
  full guarantee.

For a first-cut bisim, start with Option A. Upgrading to Option
B is a follow-on proof.

### Concrete steps

1. **Read your runtime's reduction code** end-to-end. Identify
   every distinct reduction rule. For each, write down (in your
   notebook):
   - The rule's name.
   - Its premises (preconditions on the configuration before
     reduction).
   - Its conclusion (the configuration produced).
   - The corresponding HE step rule, if any (most of yours
     correspond to HE's; the cases where there's no
     correspondence are where R.2 will need extra lemmas).

2. **Translate each rule** to a Coq inductive constructor. The
   shape is:

   ```coq
   | Step_I_<RuleName> :
       forall <free vars>,
         <premise_1> ->
         …
         <premise_n> ->
         step_I (Cfg <lhs_plan_pattern> <lhs_finished> <lhs_space>)
                (Cfg <rhs_plan_pattern> <rhs_finished> <rhs_space>)
   ```

   Match HE's constructor shapes wherever possible — this lets
   your R.2-FORWARD case discharge by `apply Step_<RuleName>` on
   the HE side.

3. **Add reflexive-transitive closure** if needed. Most of the
   time `step_I` is sufficient (R.2 uses `step_star` on the HE
   side automatically). Define `step_I_star` analogously to HE's
   `step_star` if you need it for your R.2 proofs.

### Common pitfalls

- **Modelling at too coarse granularity.** If you collapse
  multiple internal moves into one constructor, you may lose
  invariants HE preserves (e.g. plan-length monotonicity).
  Model rule-by-rule; you can collapse later if needed.
- **Forgetting premises.** Coq accepts an under-specified
  inductive happily, but your bisim proof will then admit
  invalid I-side reductions. Cross-check every premise against
  your runtime source.
- **Modelling rules your runtime doesn't actually have.** If
  your runtime doesn't implement, say, `superpose-bind`, omit
  the corresponding constructor. Your bisim then says nothing
  about programs using `superpose-bind`; that's correct — you
  haven't claimed conformance there.

### Output of Phase 1

A new file, e.g. `mechanization/Examples/MyBisim.v`, containing
just `step_I` and the imports. It should compile (`make` is
green) but no theorems are proven yet.

---

## Phase 2: Define R

### Goal

Produce `Definition R_I : config → config → Prop`, the simulation
relation between your I-side configurations and HE's. It must:

- Be reflexive (you'll need `R_I_refl`).
- Compare components observably: spaces equal, plan-length
  equal, finished-length equal, plan elements equal under
  `applied`, finished equal under `applied`.
- Be permissive enough that R.2 can preserve it through every
  step.
- Be strict enough that R.3 (observable equality) is derivable.

### The default R

Start with the same R as the worked example:

```coq
Definition applied (pe : atom * subst_list) : atom :=
  apply_subst (snd pe) (fst pe).

Definition R_I (c_I c_HE : config) : Prop :=
  cfg_space c_I = cfg_space c_HE /\
  List.length (cfg_plan c_I) = List.length (cfg_plan c_HE) /\
  List.length (cfg_finished c_I) = List.length (cfg_finished c_HE) /\
  List.Forall2 (fun pe_I pe_HE => applied pe_I = applied pe_HE)
               (cfg_plan c_I) (cfg_plan c_HE) /\
  List.Forall2 (fun pe_I pe_HE => applied pe_I = applied pe_HE)
               (cfg_finished c_I) (cfg_finished c_HE).
```

Adjust if needed:

- **Side effects observable.** Add a clause comparing your
  side-effect stream to HE's. Under sub-profile ST, this is
  ordered-list equality.
- **Custom-binding representation.** If your runtime uses a
  representation other than `subst_list` (e.g. union-find), you
  need a *conversion* function `to_subst_list_I : your_repr →
  subst_list` so `applied` can be defined uniformly. Then R
  compares the converted form.
- **α-equivalence on plan elements.** If your runtime canonicalises
  variable IDs differently from HE, the equality `applied pe_I =
  applied pe_HE` should be replaced with `alpha_eq (applied pe_I)
  (applied pe_HE)`. The `alpha_eq` predicate is in `Atoms.v`.

### Prove `R_I_refl`

Should follow the worked example's proof structure
(`SmallSubLang.v:211–222`):

```coq
Lemma R_I_refl : forall c, R_I c c.
Proof.
  intros [p f sp]. unfold R_I. simpl.
  split; [reflexivity|].
  …
  - induction p as [|pe rest IH]; constructor; auto.
  - induction f as [|fe rest IH]; constructor; auto.
Qed.
```

If R has additional clauses (side effects, etc.), add their
reflexivity proofs in the same shape.

### Output of Phase 2

`Definition R_I` and `Lemma R_I_refl` in your file, both
compiling.

---

## Phase 3: Prove R.1, R.3, R.4

These are the easy obligations. They typically take a few hours
even for complex bisim setups.

### R.1

Show that the initial I-side and HE-side configurations are
R-related:

```coq
Theorem simulation_R1_init :
  forall (a : atom) (sp : space),
    R_I (init_cfg_I a sp) (init_cfg_HE a sp).
Proof.
  …
Qed.
```

If your `init_cfg_I` is identical to HE's `init_cfg`, this is just
`apply R_I_refl`. If your initial configuration includes some
runner-specific data, you need to prove R holds despite the
difference (e.g. if HE has empty pragma table and yours does too,
their pragma tables agree, so R is satisfied).

### R.4

Termination preservation. Follow the worked example's pattern:

```coq
Theorem simulation_R4_terminate :
  forall c_I c_HE, R_I c_I c_HE ->
    (is_final c_I <-> is_final c_HE).
Proof.
  intros c_I c_HE Hrel.
  destruct Hrel as [_ [Hplen _]].
  unfold is_final. split; intros H.
  - destruct (cfg_plan c_HE).
    + reflexivity.
    + rewrite H in Hplen. simpl in Hplen. discriminate.
  - destruct (cfg_plan c_I).
    + reflexivity.
    + rewrite H in Hplen. simpl in Hplen. discriminate.
Qed.
```

### R.3

Observation compatibility. The proof is induction over the
finished-list `Forall2` clause of R:

```coq
Definition observable (c : config) : list atom :=
  List.map applied (cfg_finished c).

Theorem simulation_R3_observe :
  forall c_I c_HE, R_I c_I c_HE ->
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

If R has side-effect-stream comparison, augment `observable` and
the induction accordingly.

### Output of Phase 3

Three Qed theorems: `simulation_R1_init`,
`simulation_R3_observe`, `simulation_R4_terminate`. All compile.

---

## Phase 4: Prove R.2 (the substantive work)

This is where the bulk of your bisim effort goes. The structure is:

```coq
Theorem simulation_R2_step_match_forward :
  forall c_I c_I',
    step_I c_I c_I' ->
    exists c_HE', step c_I c_HE' /\ R_I c_I' c_HE'.
Proof.
  intros c_I c_I' Hstep.
  inversion Hstep; subst.
  - (* Case 1 *) eexists. split. (* construct HE step. *) …
  - (* Case 2 *) eexists. split. (* construct HE step. *) …
  …
Qed.
```

`inversion` produces one subgoal per `step_I` constructor. Within
each subgoal, you either:

- **Trivial case:** Apply the *same-shape* HE step rule, conclude
  `R_I_refl`. This works whenever your `step_I` rule produces a
  configuration identical to what HE's rule would produce on the
  same input (just with possibly different binding internals).

- **Substantive case:** Construct a non-trivial HE step (or
  multi-step), then prove R is preserved through some
  intermediate lemma. This typically uses
  `Bindings.v:apply_subst_extend_merge_eq` or one of the FFI
  consumer lemmas in `Matching.v`.

### Tactical idiom

The repetitive case structure is:

```coq
- (* Step_I_<RuleName> case *)
  eexists. split.
  + apply Step_<RuleName>; [hypothesis_from_Step_I | …].
  + apply R_I_refl.
```

When your rule premise list matches HE's premise list verbatim
(common case), `assumption` or `eassumption` discharges each
premise. When your rule has *extra* premises that aren't required
by HE, those are silently consumed by your case-analysis context.

### When R isn't preserved by reflexivity

If your `step_I` rule produces a different `(atom, subst)` than
HE's rule does, `R_I_refl` won't work. You must prove

```
applied <I_side_result> = applied <HE_side_result>
```

via some intermediate lemma. The worked example's
Step_I_Chain_Cont uses
`Bindings.v:apply_subst_extend_merge_eq` to bridge the merge-
extend versus extend gap. Your rule's bridge lemma will depend on
exactly what's different about your rule.

### R.2-BACKWARD

Symmetric. Invert on `step c_HE c_HE'`, construct the matching
`step_I c_I c_I'`. May need a freshness hypothesis (or stronger
invariant — see `08-edge-cases.md` for `deep_clean_config` and
related).

### When to make R.2-BACKWARD conditional

If your `step_I` is *strictly more restrictive* than HE's `step`
(your rules have more premises, e.g. freshness or absence of
NotReducible), the backward direction may not be unconditional —
HE could take a step your `step_I` can't match because the extra
premise is violated.

Two options:

- **Conditional backward.** State `simulation_R2_step_match_
  backward` with extra hypotheses (like `wf_config c_HE`) and
  document the precondition. Follow the worked example pattern.

- **Augment `step_I`.** Add additional cases that *do* match HE's
  edge cases, even if your runtime never produces them. This
  makes backward unconditional but extends `step_I` beyond your
  runtime's actual behaviour, which may not be honest.

The worked example uses the conditional approach with
`wf_config` as the invariant. For most vendors, the equivalent is
to define a `wf_config_<vendor>` predicate capturing whatever
invariants your runtime's frontend (parser, type-checker)
enforces, and prove that initial configurations satisfy it.

### Output of Phase 4

Two theorems: `simulation_R2_step_match_forward` (Qed,
unconditional) and `simulation_R2_step_match_backward[_<cond>]`
(Qed, conditional or unconditional as appropriate). All compile.

---

## Phase 5: FFI axioms + Print Assumptions

### Discharge or accept FFI axioms

The five FFI axioms in `Grounded.v` are the *only* axioms a
vendor must own (the seven HE-side axioms are inherited via the
bisim relation). For each:

- **Accept.** Treat each as your host's contract; provide
  documentation in your release notes that your host satisfies
  the contract. Your `Print Assumptions` will report the axioms
  by name.
- **Discharge.** Provide concrete `Definition`s for `gv_eq`,
  `gv_match`, etc., for your host's grounded-value type, and
  prove the five axioms become Qed lemmas. Your `Print
  Assumptions` then drops them.

The hybrid path is most common: accept the four equivalence-
relation axioms (host's `Eq` instance is sound by construction)
and discharge `gv_match_eq_compat` if your `gv_match` doesn't
already respect `gv_eq`.

See `07-ffi-axioms-discharge.md` for the host-specific patterns.

### Combine into the final bisim theorem

```coq
Theorem bisim_I_HE :
  (∀ c c', step_I c c' →
           ∃ c_HE', step c c_HE' ∧ R_I c' c_HE') ∧
  (∀ c c', wf_config_I c → step c c' →
           ∃ c_I', step_I c c_I' ∧ R_I c_I' c').
Proof.
  split.
  - apply simulation_R2_step_match_forward.
  - apply simulation_R2_step_match_backward_<cond>.
Qed.
```

### Run `Print Assumptions`

```coq
Print Assumptions bisim_I_HE.
```

You should see:

```
Atoms.grounded_value : Type
Atoms.grounded_value_eq_dec : …
Grounded.gv_type : …
Grounded.gv_eq : …
Grounded.gv_match : …
Grounded.gv_has_custom_match : …
Grounded.execute : …
Kernel.native_fn : …
[possibly: eq_gnd_refl, eq_gnd_sym, eq_gnd_trans, eq_gnd_congruent, gv_match_eq_compat]
```

Plus, if your bisim's R.2 transitively depends on HE's
meta-theorems (rare in practice — most R.2 cases are independent
of HE's determinism, etc.), the seven HE-side axioms.

**Anything else** is a defect:

- An axiom from `Coq.Logic.*` (e.g. classical-logic) means you
  pulled in a non-constructive lemma; usually fixable by
  rewriting the proof constructively.
- An `Admitted` shows up as `Axiom <name>`. Build verification
  via `make check-no-admit` should catch this.

### Verify with `make check-no-admit`

```
cd mechanization
make check-no-admit
```

Should report:

```
Checking no Admitted in any .v file...
OK: no Admitted
Checking each Axiom has a citation...
OK: every Axiom has a citation
```

If `OK: every Axiom has a citation` fails, you have a fresh
axiom (perhaps your discharge of an FFI axiom resulted in an
`Axiom` rather than a `Lemma`), or a typo in an `AXIOM-CITE`
comment.

### Output of Phase 5

A complete bisim proof in `Examples/MyBisim.v`. The build is
green, `make check-no-admit` passes, and `Print Assumptions
bisim_I_HE` reports only the expected axioms and parameters.

---

## Recap

```
   Phase 1: step_I                       (1–4 weeks)
   Phase 2: R_I + R_I_refl               (1 day)
   Phase 3: R.1, R.3, R.4                (1 day)
   Phase 4: R.2 (forward + backward)     (2–8 weeks)
   Phase 5: FFI discharge + Print        (1 day)
```

The substantial cost is Phases 1 and 4. Phase 1 is mostly
mechanical translation; Phase 4 is the case-analysis-heavy
proof.

The next document, `07-ffi-axioms-discharge.md`, walks through
the FFI axioms in detail and shows how to discharge them in
common host languages.
