# 05 — Worked Example: BISIM-MINI

This document walks through `mechanization/Examples/SmallSubLang.v`
— the complete bisim proof for a *deliberately-different*
implementation called I-mini (or "MeTTa-Mini") versus the kernel
HE-mini. The point is not the specific differences I-mini has from
HE-mini, but the **proof structure**: a vendor's bisim proof for
a real alternative implementation will follow the same shape.

The file is ~700 lines. We focus on the load-bearing fragments,
quoting Coq verbatim with line anchors. Section 05.6 wraps up
with a checklist of "patterns to copy".

---

## 5.1 The setup

I-mini differs from HE-mini in **exactly one rule**: the
chain-continuation rule. HE's `Step_Chain_Cont` extends bindings
unconditionally:

```
   ⟨(result, s) :: (_chain_ret $x t, s) :: P⟩
      → ⟨(apply_subst (extend s $x result) t, extend s $x result) :: P⟩
                                              ──── extend (HE)
```

I-mini's `Step_I_Chain_Cont` extends only when the chain variable
is fresh and the result isn't `NotReducible`:

```
   lookup s $x = None     result ≠ NotReducible
   ────────────────────────────────────────────────────────────  (Step_I_Chain_Cont)
   ⟨(result, s) :: (_chain_ret $x t, s) :: P⟩
      → ⟨(apply_subst (extend s $x result) t, extend s $x result) :: P⟩
```

Why this difference matters: it forces R.2's backward direction to
require a freshness invariant (only configurations satisfying
`wf_config` can be backward-simulated). In a real vendor proof,
analogous "implementation differs in rule X" cases are exactly
where the substantive proof work happens.

The other 18 step rules in I-mini mirror HE's exactly; for those,
R-preservation is trivial.

---

## 5.2 Defining `step_I`

The full `step_I` declaration (~140 lines, `SmallSubLang.v:47–189`)
contains 19 constructors: 19 corresponding `step` rules in HE plus
two NotReducible variants. Excerpt:

```coq
Inductive step_I : config -> config -> Prop :=

  | Step_I_Eval_Query :
      forall a s p f sp results,
        results = query_space sp a ->
        results <> [] ->
        step_I (Cfg ((Expr [eval_sym; a], s) :: p) f sp)
               (Cfg ((List.map (fun (pr : subst_list * atom) =>
                         (apply_subst (fst pr) (snd pr), fst pr)) results) ++ p)
                    f sp)

  | Step_I_Eval_NoRed :
      forall a s p f sp,
        query_space sp a = [] ->
        (forall g args, a <> Expr (Gnd g :: args)) ->
        step_I (Cfg ((Expr [eval_sym; a], s) :: p) f sp)
               (Cfg ((not_reducible_sym, s) :: p) f sp)

  …

  | Step_I_Chain_Cont :
      forall result name id t s p f sp,
        lookup s (name, id) = None ->                  (* freshness *)
        result <> not_reducible_sym ->                 (* control *)
        step_I (Cfg ((result, s)
                     :: (Expr [Sym "_chain_ret"; Var name id; t], s)
                     :: p) f sp)
               (Cfg ((apply_subst (extend s (name, id) result) t,
                      extend s (name, id) result) :: p) f sp)

  …
```

(`SmallSubLang.v:47–105`.) Two observations:

1. The constructor shape is exactly the corresponding shape of HE's
   `step` constructor, *except* at the points of intentional
   difference (Step_I_Chain_Cont's two extra premises).
2. The conclusion's RHS is the same atom-and-substitution structure
   as HE's, so that `R_mini_refl` makes the matched HE-step
   trivially preserve R.

A vendor's `step_<vendor>` will look like this — most constructors
mirror HE exactly; a few constructors will deviate at the points
where the vendor's runtime differs (e.g. variable freshness,
parallel vs. sequential evaluation, custom matcher dispatch).

---

## 5.3 Defining `R_mini`

The simulation relation:

```coq
Definition applied (pe : atom * subst_list) : atom :=
  apply_subst (snd pe) (fst pe).

Definition R_mini (c_I c_HE : config) : Prop :=
  cfg_space c_I = cfg_space c_HE /\
  List.length (cfg_plan c_I) = List.length (cfg_plan c_HE) /\
  List.length (cfg_finished c_I) = List.length (cfg_finished c_HE) /\
  List.Forall2 (fun pe_I pe_HE => applied pe_I = applied pe_HE)
               (cfg_plan c_I) (cfg_plan c_HE) /\
  List.Forall2 (fun pe_I pe_HE => applied pe_I = applied pe_HE)
               (cfg_finished c_I) (cfg_finished c_HE).
```

(`SmallSubLang.v:196–209`.)

`R_mini c_I c_HE` requires:

- The spaces are equal.
- The plan lengths are equal.
- The finished-list lengths are equal.
- Plan elements are pointwise equal under `applied` (the
  post-substitution atom).
- Finished elements are pointwise equal under `applied`.

The crucial design choice is `applied`. Comparing plan elements
*as raw atom × subst pairs* would require I-mini and HE-mini to
have *identical* binding representations, which they don't (one
uses merge-extend, the other unconditional extend). By comparing
`applied pe = apply_subst θ a`, R abstracts away the binding
representation: only what the substitution computes when applied
to the atom is observable.

This is the key to letting two implementations differ in their
binding internals while still being bisimilar.

### Reflexivity

`R_mini` is reflexive:

```coq
Lemma R_mini_refl : forall c, R_mini c c.
Proof.
  intros [p f sp]. unfold R_mini. simpl.
  split; [reflexivity|].
  split; [reflexivity|].
  split; [reflexivity|].
  split.
  - induction p as [|pe rest IH]; constructor; auto.
  - induction f as [|fe rest IH]; constructor; auto.
Qed.
```

(`SmallSubLang.v:211–222`.) Most R.2 cases will end with
`apply R_mini_refl` because the `step_I` and `step` rules produce
*identical* configurations (same plan, same finished, same space)
in the trivial cases.

---

## 5.4 Discharging R.1, R.3, R.4

These are short.

### R.1

```coq
Theorem simulation_R1_init :
  forall (a : atom) (sp : space),
    R_mini (init_cfg a sp) (init_cfg a sp).
Proof.
  intros a sp. apply R_mini_refl.
Qed.
```

(`SmallSubLang.v:224–229`.) Both sides start with the same kernel
`init_cfg`; reflexivity discharges R.1.

### R.4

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

(`SmallSubLang.v:233–245`.) Termination iff plan empty; the
plan-length component of `R_mini` ensures the two plans are empty
together.

### R.3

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

(`SmallSubLang.v:247–262`.) Induction over the `Forall2` clause of
`R_mini`'s finished-list comparison. Each step of the induction
uses `Hxy : applied x = applied y` to extend the equality to the
prefix, and `IH` for the suffix.

---

## 5.5 R.2 — the substantive proof

### R.2-FORWARD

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
    eexists. split.
    + apply Step_Eval_NoRed; assumption.
    + apply R_mini_refl.

  …

  - (* Case 4: Step_I_Chain_Cont — restricted to fresh chain vars
     * (G-N spec-3.0.3) and non-NotReducible result (G-D). The HE
     * side's Step_Chain_Cont produces the same configuration, so
     * R_mini holds reflexively. *)
    eexists. split.
    + apply Step_Chain_Cont. assumption.
    + apply R_mini_refl.

  …
Qed.
```

(`SmallSubLang.v:278–~370`.) The proof structure repeats for every
constructor of `step_I`:

1. `inversion Hstep; subst` produces one subgoal per `step_I`
   constructor.
2. Within each subgoal, `eexists. split`. The first conjunct will
   be the HE step we construct; the second will be the
   R-preservation.
3. Construct the HE step with `apply Step_<name>`; discharge any
   premises with `assumption` or `reflexivity`.
4. Conclude `R_mini c_I' c_HE'` with `apply R_mini_refl` (in the
   easy cases).

For Step_I_Chain_Cont, the freshness premise is preserved through
to the HE side (HE's `Step_Chain_Cont` requires
`result <> not_reducible_sym`, which is one of `step_I`'s
premises). The other freshness condition `lookup s (name, id) =
None` ensures `extend s (name, id) result = (name, id, result) ::
s`, matching HE's unconditional extend, so R is preserved by
reflexivity.

### R.2-BACKWARD

```coq
Lemma simulation_R2_step_match_backward_fresh :
  forall c_HE c_HE',
    step c_HE c_HE' ->
    (forall result name id t s p f sp,
       c_HE = Cfg ((result, s)
                   :: (Expr [Sym "_chain_ret"; Var name id; t], s) :: p) f sp ->
       lookup s (name, id) = None) ->
    exists c_I', step_I c_HE c_I' /\ R_mini c_I' c_HE'.
Proof.
  intros c_HE c_HE' Hstep Hfresh.
  inversion Hstep; subst.

  - (* Step_Eval_Query *)
    eexists. split.
    + apply Step_I_Eval_Query with (results := query_space sp a);
        [reflexivity | assumption].
    + apply R_mini_refl.

  - …

  - (* Step_Chain_Cont — uses freshness hypothesis. *)
    specialize (Hfresh result name id t s p f sp eq_refl).
    eexists. split.
    + apply Step_I_Chain_Cont; assumption.
    + apply R_mini_refl.

  …
Qed.
```

(`SmallSubLang.v:404–~470`.) Symmetric structure: invert on
`step c_HE c_HE'`, construct the matching `step_I c_HE c_I'`.
The freshness hypothesis `Hfresh` is consumed in the
Step_Chain_Cont case to discharge `Step_I_Chain_Cont`'s
freshness premise.

This direction is *conditional*. The hypothesis says: whenever
c_HE has the chain-cont shape, the chain variable is fresh in s.
Programs produced by the spec-conformant parser always satisfy
this (the parser always picks fresh names for chain bindings); the
spec scope normatively excludes programs that don't.

---

## 5.6 The freshness invariant `wf_config`

The conditional R.2-backward becomes unconditional under a
configurational invariant `wf_config`:

```coq
Definition wf_plan_elem (pe : atom * subst_list) : Prop :=
  match chain_ret_var (fst pe) with
  | Some k => lookup (snd pe) k = None
  | None => True
  end.

Definition wf_config (c : config) : Prop :=
  List.Forall wf_plan_elem (cfg_plan c).

Lemma wf_init_cfg :
  forall a sp,
    chain_ret_var a = None ->
    wf_config (init_cfg a sp).
Proof. … Qed.

Lemma wf_config_implies_freshness :
  forall c result name id t s p f sp,
    wf_config c ->
    c = Cfg ((result, s)
            :: (Expr [Sym "_chain_ret"; Var name id; t], s) :: p) f sp ->
    lookup s (name, id) = None.
Proof. … Qed.
```

(`SmallSubLang.v:520–~565`.) `wf_config` says every plan element
that *is* a chain-ret marker has its chain variable fresh in its
own substitution. `wf_init_cfg` shows that any initial
configuration whose top-level atom isn't itself a chain-ret marker
is `wf_config` (a property the parser enforces).
`wf_config_implies_freshness` extracts the per-rule freshness
hypothesis from the `wf_config` predicate.

---

## 5.7 The final theorem

The unconditional bisim theorem combines everything:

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

(`SmallSubLang.v:667+`.) The forward direction is unconditional;
the backward direction is conditional on `wf_config`, but the
`wf_config_implies_freshness` lemma converts that into the
ad-hoc per-rule freshness hypothesis required by
`simulation_R2_step_match_backward_fresh`.

`Print Assumptions bisim_I_mini_HE_mini_unconditional` reports
only the host-provided `Atoms.grounded_value` Parameter and
related Parameters — no Coq axioms (the BISIM-MINI proof is fully
Qed). When you write a vendor proof, your `Print Assumptions`
should report the FFI axioms (because your kernel matcher uses
them) plus your host Parameters.

---

## 5.8 Patterns to copy

When writing your bisim proof, structure your file the same way:

1. **Import the mechanization**:

   ```coq
   From MeTTa Require Import Atoms.
   From MeTTa Require Import Bindings.
   From MeTTa Require Import Grounded.
   From MeTTa Require Import Matching.
   From MeTTa Require Import Spaces.
   From MeTTa Require Import Kernel.
   From MeTTa Require Import Bisimilarity.
   ```

2. **Define `step_<vendor>`** as an inductive relation, one
   constructor per rule of your runtime's reduction. Constructors
   that mirror HE's exactly should have identical conclusion
   shapes.

3. **Define `R_<vendor>`** as a conjunction whose components
   include space equality, plan-length equality, finished-length
   equality, and `Forall2 applied` for plan + finished. Add
   clauses for any extra observable (side effects).

4. **Prove `R_<vendor>_refl`**.

5. **Prove `R.1`** (`simulation_R1_init`).

6. **Prove `R.4`** (`simulation_R4_terminate`).

7. **Prove `R.3`** (`simulation_R3_observe`).

8. **Prove `R.2-FORWARD`** by inversion on `step_<vendor>`. Most
   cases close with `apply R_<vendor>_refl`. Substantive cases
   require lemmas you import from `Bindings.v`, `Matching.v`, etc.

9. **Prove `R.2-BACKWARD`** by inversion on `step` (HE). Either
   make it unconditional, conditional on a `wf_config_<vendor>`
   invariant, or conditional on per-rule freshness like the worked
   example.

10. **Combine** into `bisim_<vendor>_HE`.

11. **Run `Print Assumptions bisim_<vendor>_HE`** and verify the
    dependency list contains only the FFI axioms, the seven HE-
    side meta-theorem axioms, and your host Parameters.

The next document, `06-bisim-proof-recipe.md`, expands these steps
into a phase-by-phase walkthrough you can actually execute against
your implementation.
