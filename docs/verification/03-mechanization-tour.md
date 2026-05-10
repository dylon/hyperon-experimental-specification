# 03 — Mechanization Tour

This document is a guided tour of the 16 Coq files in
`metta-specification/mechanization/`. Each entry below explains
what the file provides, why it exists, the most important
definitions, and pedagogically-useful excerpts with line anchors.

The files are presented in build order (per `_CoqProject`). Each
layer depends only on layers above; see
`diagrams/architecture.txt` for a visual.

```
   Atoms → Bindings → Grounded → Matching → Spaces → Modules
        → Kernel → Bisimilarity → Interpreter → Types
        → Determinism → PlanOrder → Turing → TypeSoundness
        → Adequacy → Examples/SmallSubLang
```

If you only want to write a bisim proof, the files you'll *touch*
are `Examples/SmallSubLang.v` (your template) and a new file
`Examples/MyBisim.v` (where you'll instantiate it). The other
files are reference material — your proof imports their
definitions but does not modify them.

---

## 3.1 `Atoms.v` — atom syntax and α-equivalence

**What it provides.** The `atom` inductive type with four
constructors (`Sym`, `Var`, `Expr`, `Gnd`); custom strong-induction
principles for atoms (Coq's auto-generated induction is too weak
because it doesn't recurse properly through `Expr`'s list of
children); decidable atom equality; and the `canonicalize_atom`
function that realises α-equivalence by renaming variables to a
canonical positional form.

**Why it exists.** All other files import `atom`. The strong-
induction principles are needed by `apply_subst_fuel_closed` (in
`Bindings.v`) and the type-system proofs (`Types.v`) — without
them, those proofs would be unable to recurse over `Expr`'s
children. Canonicalisation is what makes `R.3` (observation
compatibility) decidable: comparing two finished lists modulo
α-equivalence reduces to comparing their canonicalised forms.

**Key types/functions.**

```coq
Definition symbol_name   := string.
Definition variable_name := string.
Definition variable_id   := nat.

Parameter grounded_value : Type.
Parameter grounded_value_eq_dec :
  forall (g1 g2 : grounded_value), {g1 = g2} + {g1 <> g2}.

Inductive atom : Type :=
  | Sym  : symbol_name -> atom
  | Var  : variable_name -> variable_id -> atom
  | Expr : list atom -> atom
  | Gnd  : grounded_value -> atom.
```

(`Atoms.v:17–51`.) `grounded_value` is a `Parameter`: the host
language's grounded-value type plugs in here. The variable kind
`Var` carries both a name (`variable_name = string`) and an
identifier (`variable_id = nat`); identifiers distinguish
α-renamed variables in canonical form. `symbol_name` and
`variable_name` are both type aliases for `string`.

```coq
Section AtomInduction.
  Variable P : atom -> Prop.
  Hypothesis HSym  : forall s, P (Sym s).
  Hypothesis HVar  : forall n i, P (Var n i).
  Hypothesis HExpr : forall es, Forall P es -> P (Expr es).
  Hypothesis HGnd  : forall g, P (Gnd g).

  Fixpoint atom_strong_ind (a : atom) : P a := …
End AtomInduction.
```

(`Atoms.v:94+`.) The strong-induction principle: when proving a
property of `Expr es`, the IH gives `Forall P es` (a property of
*every* child), not just `P` of the immediate sub-atoms.

---

## 3.2 `Bindings.v` — substitutions and BindingsSet

**What it provides.** Substitution lists (`subst_list := list
(var_key * atom)`); the operations `lookup`, `extend`,
`apply_subst_fuel` (fuel-bounded substitution), `merge_extend`
(consistent extension with conflict detection); the `BindingsSet`
type for multi-result matching; well-formedness predicates
(`acyclic_subst`); and the substitution-correspondence lemma that
makes the I-side and HE-side bindings interchangeable in the
worked example.

**Why it exists.** Substitutions are the sole mechanism by which
variables get replaced during evaluation. The fuel discipline is
necessary because Coq's structural-termination check cannot prove
`apply_subst` terminates without it (consider `s = [(x, Var x)]`
— `apply_subst s (Var x)` would loop). The
`BindingsSet` type expresses spec §4.5's multi-set semantics for
matching results.

**Key types/functions.**

```coq
Definition var_key := (variable_name * variable_id)%type.

Definition subst_list := list (var_key * atom).

Fixpoint lookup (s : subst_list) (k : var_key) : option atom := …
Definition extend (s : subst_list) (k : var_key) (a : atom)
                                                : subst_list := …
Fixpoint apply_subst_fuel (n : nat) (s : subst_list) (a : atom)
                                                  : atom := …
```

(`Bindings.v:34–74`.) `lookup` finds the leftmost binding for a
key. `extend` prepends a new binding (shadowing semantics).
`apply_subst_fuel` walks the atom structure, recursively replacing
each `Var` with its bound atom; the `n` argument is the fuel
budget.

```coq
Definition merge_extend (s : subst_list) (k : var_key)
                        (v : atom) : option subst_list := …
```

(`Bindings.v:165`.) `merge_extend s k v` returns `Some s'` when
extending is *consistent* (either `k` is fresh in `s`, or the
existing value of `k` in `s` equals `v`); otherwise returns
`None`. This is the I-mini side of the worked example: it models
implementations that detect binding conflicts immediately rather
than shadowing.

```coq
Definition acyclic_subst (s : subst_list) : Prop :=
  forall a n,
    n >= atom_size a + List.length s + 1 ->
    apply_subst_fuel n s a = apply_subst_fuel (S n) s a.
```

(`Bindings.v:517`.) Semantic acyclicity: above a fuel threshold,
adding more fuel doesn't change the result. Cyclic substitutions
violate this (the result oscillates with fuel parity); acyclic
ones satisfy it. This precondition appears in the substitution-
correspondence lemma below.

```coq
Lemma apply_subst_extend_merge_eq :
  forall s k v s' t,
    acyclic_subst s' ->
    merge_extend s k v = Some s' ->
    apply_subst s' t = apply_subst (extend s k v) t.
```

(`Bindings.v:600+`.) The substitution-correspondence lemma. It
says: when `merge_extend` succeeds, applying the merged
substitution `s'` to a target `t` is observationally equivalent to
applying the unconditionally-extended `extend s k v` to the same
`t` (under acyclicity). This is the lemma that lets I-mini's
`merge_extend` and HE's `extend` produce the same applied atom.

---

## 3.3 `Grounded.v` — FFI parameters and axioms

**What it provides.** The five FFI methods (`gv_type`, `gv_eq`,
`gv_match`, `gv_has_custom_match`, `execute`) as Coq Parameters,
plus the five spec-mandated axioms encoding the host-language
contracts (`eq_gnd_refl`, `eq_gnd_sym`, `eq_gnd_trans`,
`eq_gnd_congruent`, `gv_match_eq_compat`).

**Why it exists.** MeTTa's grounded atoms are the bridge between
the language and the host. The mechanization parametrises over the
host-provided type and methods, which means one mechanization
serves all hosts; each host then discharges the five axioms for
its own implementation.

**Key declarations.**

```coq
Parameter gv_type            : grounded_value -> atom.
Parameter gv_eq              : grounded_value -> grounded_value -> bool.
Parameter gv_match           : grounded_value -> atom -> list subst_list.
Parameter gv_has_custom_match: grounded_value -> bool.
Parameter execute : grounded_value -> list atom
                                       -> option (list (atom * subst_list)).
```

(`Grounded.v:28–46`.)

```coq
(* AXIOM-CITE: Bourbaki "Theory of Sets" §II.6 (reflexivity of
   equivalence relations); spec §18.6.0 requires gv_eq to be an
   equivalence relation. *)
Axiom eq_gnd_refl :
  forall g, gv_eq g g = true.

…

(* AXIOM-CITE: Mitchell 1996 "Foundations for Programming
   Languages" §4.4 (referential transparency) + spec §18.6.0
   item 4 (match-compatibility). *)
Axiom gv_match_eq_compat :
  forall g1 g2 p,
    gv_eq g1 g2 = true -> gv_match g1 p = gv_match g2 p.
```

(`Grounded.v:60–89`.) The five FFI axioms, each with the
`(* AXIOM-CITE: … *)` comment that `make check-no-admit`
enforces. See `axiom-catalog.md` for the full statements and
discharge guidance, and `07-ffi-axioms-discharge.md` for the
host-side workflow.

---

## 3.4 `Matching.v` — pattern matching and FFI consumers

**What it provides.** Two matching functions
(`match_atoms : atom → atom → option subst_list` for the kernel,
`match_atoms_set : atom → atom → BindingsSet` for spec §4.3); the
`Gnd × Gnd` case dispatching to `gv_eq` per spec §18.6.0; and the
five FFI consumer lemmas that load-bear the axioms in real
matcher proofs.

**Why it exists.** Matching is the workhorse of the kernel's
`step` rules. The spec-3.0.4 alignment with HE made this file the
**load-bearing site** for the FFI axioms: the kernel consults
`gv_eq` (not Leibniz equality) to decide whether two grounded
atoms match.

**Key code excerpt (the load-bearing `Gnd × Gnd` case).**

```coq
Fixpoint match_atoms_fuel (n : nat) (s : subst_list) (a b : atom)
                                                : option subst_list :=
  …
  | Gnd g1, Gnd g2 =>
      if gv_eq g1 g2 then Some s else None
  …
```

(`Matching.v:56–95`.) Note: this uses `gv_eq`, not
`grounded_value_eq_dec`. That distinction is what makes HE's
intentional Integer/Float promotion (`Number(1)` matching
`Number(1.0)`) representable in Coq; using Leibniz equality would
be stricter than HE.

**Key consumer lemma.**

```coq
Lemma match_atoms_gnd_refl :
  forall g, match_atoms (Gnd g) (Gnd g) = Some [].
Proof.
  intros g.
  unfold match_atoms. simpl. rewrite eq_gnd_refl. …
Qed.
```

(`Matching.v:~225+`.) This Qed proof uses `eq_gnd_refl` non-
trivially — the rewrite is what reduces `gv_eq g g` to `true`.
Without `eq_gnd_refl`, the proof would not go through. `Print
Assumptions match_atoms_gnd_refl` reports `eq_gnd_refl` in its
dependency list; this is what "load-bearing" means.

---

## 3.5 `Spaces.v` — atomspaces

**What it provides.** The `space` type (a list of equations
`(pattern, result)`); the `query_space` function that collects
matches; and the mutation operations `add_atom`, `remove_atom`,
`replace_atom` per spec §05.

**Why it exists.** Spaces are where MeTTa programs store their
"knowledge": equations, type declarations, etc. The kernel's
`Step_Eval_Query` rule (`Kernel.v`) consults a space to find
applicable equations.

**Key declarations.**

```coq
Definition equation := (atom * atom)%type.
Definition space    := list equation.

Fixpoint query_space (sp : space) (query : atom)
                              : list (subst_list * atom) := …
```

(`Spaces.v:24–41`.) The `space` is just a list of equation pairs.
`query_space sp q` walks the list, attempting `match_atoms` on
each equation's pattern against `q`, accumulating the successful
matches.

```coq
Definition add_atom (sp : space) (e : equation) : space := …
Fixpoint remove_atom (sp : space) (e : equation) : space := …
Fixpoint replace_atom (sp : space) (e_old e_new : equation) : space := …
```

(`Spaces.v:82–99`.) The mutation operations are pure-functional
(they return a new space); concurrent mutation semantics are out of
scope for the current mechanization (sub-profile ST per
`(§21)`).

---

## 3.6 `Modules.v` — module context

**What it provides.** The `module_ctx` record carrying
`module_id`, `pragma_table`, and `import_chain`; pragma-table
operations `pragma_lookup` and `pragma_set`.

**Why it exists.** Module context lives at the runner level (per
spec-3.0.4); pragma rules `M_PRAGMA_LOOKUP_HIT/MISS` and
`M_PRAGMA_SET` in `Interpreter.v` consume it. The kernel
configuration `(§6.1.3)` does NOT contain `module_ctx`; the
top-level interpreter configuration does.

**Key declarations.**

```coq
Record module_ctx : Type := mk_module_ctx {
  mu_module_id  : module_id;
  mu_pragmas    : pragma_table;
  mu_imports    : import_chain
}.

Definition empty_module_ctx : module_ctx :=
  {| mu_module_id := "main";
     mu_pragmas    := [];
     mu_imports    := [] |}.
```

(`Modules.v:33–44`.)

---

## 3.7 `Kernel.v` — kernel SOS

**What it provides.** The kernel configuration
`config := Cfg (list plan_elem) finished_list space` (3-tuple per
spec-3.0.4), the `step` relation with one constructor per kernel
SOS rule, and the reflexive-transitive closure `step_star`.

**Why it exists.** This is the §06 spec rendered in Coq. Your
bisim proof's R.2 cases will inversion-analyse this `step`
relation, so you'll spend a lot of time looking at it.

**Key declarations.**

```coq
Definition plan_elem := (atom * subst_list)%type.

Inductive config : Type :=
  | Cfg : list plan_elem -> list (atom * subst_list) -> space
                                                       -> config.

Definition cfg_plan     (c : config) : list plan_elem := …
Definition cfg_finished (c : config) : list (atom * subst_list) := …
Definition cfg_space    (c : config) : space := …
```

(`Kernel.v:54–72`.)

```coq
Inductive step : config -> config -> Prop :=
  | Step_Eval_Query : … (* spec §6.4 *)
  | Step_Eval_NoRed : …
  | Step_Eval_Gnd   : …
  | Step_Chain_Start: …
  | Step_Chain_Cont : …
  | Step_Chain_Cont_NotReducible : …
  | Step_Unify_Match: …
  | Step_Unify_NoMatch: …
  | Step_Finish_Sym : …
  | Step_Finish_Var : …
  | Step_Finish_Gnd : …
  | Step_EvalC      : …
  | Step_ConsAtom   : …
  | Step_DeconsAtom : …
  | Step_Function_Start: …
  | Step_Return     : …
  | Step_CollapseBind: …
  | Step_SuperposeBind: …
  | Step_Metta      : …
  | Step_ContextSpace: …
  | Step_CallNative : …
  | Step_CallNative_NotReducible : …
  …
```

(`Kernel.v:76–~290`.) ~25 constructors total. Each rule's premises
(if any) appear in its constructor's argument list; conclusions
have the form `step (Cfg lhs_plan F sp) (Cfg rhs_plan F' sp)`.

---

## 3.8 `Bisimilarity.v` — bisimulation framework declarations

**What it provides.** Top-level bisim-related declarations shared
by the worked example. Imports `step_star` and provides the
infrastructure for `R_mini` definitions.

**Why it exists.** Keeps `Examples/SmallSubLang.v` focused on the
proof, not the framework boilerplate.

(This file is small — ~107 lines; see directly for content.)

---

## 3.9 `Interpreter.v` — top-level interpreter SOS

**What it provides.** The `top_config` record (5-tuple `⟨a, T, Σ,
μ, R⟩`); the `step_top` inductive relation with ~28 M_*
constructors; the `meta_type` function.

**Why it exists.** This is the §07 spec in Coq. Your bisim proof
typically does NOT need to inversion-analyse `step_top` (most
implementations bisimulate at the kernel level only); the
interpreter-level rules become your problem if you implement
pragma-aware behaviour or §07 short-circuits differently from HE.

**Key declarations.**

```coq
Inductive top_config : Type :=
  | TopCfg : atom -> atom -> space -> module_ctx -> result_set
                                                    -> top_config.

Definition meta_type (a : atom) : atom :=
  match a with
  | Sym  _ => Sym "Symbol"
  | Var  _ _ => Sym "Variable"
  | Expr _ => Sym "Expression"
  | Gnd  _ => Sym "Grounded"
  end.

Inductive step_top : top_config -> top_config -> Prop :=
  | M_METTA_ERROR : …
  | M_METTA_EMPTY : …
  | M_METTA_FAST_TYPE : …
  | M_METTA_INVOKE_KERNEL : …
  | M_PRAGMA_LOOKUP_HIT  : …
  | M_PRAGMA_LOOKUP_MISS : …
  | M_PRAGMA_SET         : …
  …
```

(`Interpreter.v:40–~280`.) `M_METTA_INVOKE_KERNEL` is the bridge
from §07 to §06: it invokes `step_star` on a fresh kernel
configuration constructed from the top-level inputs.

---

## 3.10 `Types.v` — bidirectional type system

**What it provides.** The four typing judgments (`synthesize`,
`check`, `subtype`, `type_match`); the `is_func` predicate
distinguishing function types; the multi-alternative
`synthesize_all` predicate; and the `type_match_quasi_det` lemma.

**Why it exists.** Spec §08 in Coq. Your bisim proof typically
does NOT need to use these directly; they appear in the
`type_preservation` and `type_progress` axioms (`TypeSoundness.v`)
as HE-side properties.

**Key declarations.** See lines 36–82 for `synthesize` and
`is_func`; lines 300+ for `synthesize_all` and
`type_match_quasi_det`.

---

## 3.11 `Determinism.v` — D-DET-MOD-PERM

**What it provides.** The two kernel-rewriting axioms
(`local_confluence`, `newman_lemma`) and the consumer theorem
`determinism_mod_perm` (Qed) which proves that the MeTTa kernel
yields a unique finished list modulo permutation.

**Why it exists.** Foundational kernel-level theorem; the consumer
illustrates the axiom-application pattern.

**Key declarations.**

```coq
(* AXIOM-CITE: Huet 1980 "Confluent Reductions" JACM 27(4)
   Lemma 2.4 + Baader & Nipkow 1998 §2.7. *)
Axiom local_confluence :
  forall (C C1 C2 : config),
    step C C1 ->
    step C C2 ->
    exists C1' C2', step_star C1 C1' /\ step_star C2 C2' /\
                    cfg_finished C1' = cfg_finished C2'.

(* AXIOM-CITE: Newman 1942 "On theories with a combinatorial
   definition of equivalence" Annals of Mathematics 43(2). *)
Axiom newman_lemma :
  (∀ C C1 C2, step C C1 → step C C2 → ∃ C1' C2', …) →
  forall (C C1 C2 : config),
    step_star C C1 -> cfg_plan C1 = [] ->
    step_star C C2 -> cfg_plan C2 = [] ->
    cfg_finished C1 = cfg_finished C2.

Theorem determinism_mod_perm :
  forall a sp C1 C2,
    step_star (init_cfg a sp) C1 -> cfg_plan C1 = [] ->
    step_star (init_cfg a sp) C2 -> cfg_plan C2 = [] ->
    cfg_finished C1 = cfg_finished C2.
Proof.
  intros. apply (newman_lemma local_confluence …).
Qed.
```

(`Determinism.v:35–~85`.) Note the consumer's proof: it
*explicitly* applies `newman_lemma` to `local_confluence`. This is
why `Print Assumptions determinism_mod_perm` reports both axioms.

---

## 3.12 `PlanOrder.v` — D-PLAN-ORDER

**What it provides.** The `plan_order_independence` axiom and the
consumer `plan_order_observable` (Qed). Says: permuting the kernel
plan does not change the finished multiset modulo permutation.

**Why it exists.** Confirms that iteration order over the plan is
unobservable, supporting spec-3.0.4's relaxation of §5.10.

(See `PlanOrder.v` lines 37–69.)

---

## 3.13 `Turing.v` — D-TURING (Turing-completeness)

**What it provides.** An axiom `tm_encoding_correct` stating that
every Turing machine plus input is encodable as a MeTTa program
producing the same output, plus a consumer `turing_complete`.

**Why it exists.** Documents the kernel's Turing-completeness
without requiring the full TM-simulation proof to be mechanised.

(See `Turing.v` lines 24–74.)

---

## 3.14 `TypeSoundness.v` — type preservation and progress

**What it provides.** Two axioms (`type_preservation`,
`type_progress`) following the Pierce TaPL template; consumers
`type_safety` and `type_preservation_multistep`.

**Why it exists.** Standard PL-theory soundness theorem applied
to MeTTa. Most vendors do not need to interact with this file
directly — bisimilarity between the vendor's kernel and HE's
inherits HE's type-soundness via R.

(See `TypeSoundness.v` lines 41–82.)

---

## 3.15 `Adequacy.v` — denotational ↔ operational

**What it provides.** The `adequacy_op_den` axiom (Plotkin 1981 +
Winskel 1993 template) and the consumer
`operational_completeness`.

**Why it exists.** Says the kernel's operational results are
faithfully captured by the denotational semantics of Appendix G
(of the spec) modulo cardinality.

(See `Adequacy.v` lines 46–67.)

---

## 3.16 `Examples/SmallSubLang.v` — the worked example (BISIM-MINI)

**What it provides.** The complete bisim proof for the BISIM-MINI
worked example: I_mini (a deliberately-different implementation
that uses `merge_extend` instead of `extend` for chain-cont) is
shown bisimilar to HE_mini (the kernel `step` relation directly).

**Why it exists.** It is the **template** for vendors. You will
copy this file's structure, replace `step_I` with your
implementation's step relation, and re-prove R.1–R.4. Approximately
700 lines; the substantive content is roughly:

| Lines    | Section                                   | What it does                                                         |
|----------|-------------------------------------------|----------------------------------------------------------------------|
| 47–189   | `step_I` definition                       | 19 constructors mirroring `step` (or differing as your impl differs) |
| 196–208  | `R_mini` definition                       | the simulation relation comparing applied atoms                      |
| 211–222  | `R_mini_refl`                             | reflexivity (most R.2 cases reduce to this)                          |
| 224–229  | `simulation_R1_init`                      | R.1                                                                  |
| 233–245  | `simulation_R4_terminate`                 | R.4                                                                  |
| 252–262  | `simulation_R3_observe`                   | R.3                                                                  |
| 278–~370 | `simulation_R2_step_match_forward`        | R.2-FORWARD by inversion                                             |
| 404–~470 | `simulation_R2_step_match_backward_fresh` | R.2-BACKWARD with freshness                                          |
| 520–~560 | `wf_config`, `wf_init_cfg`                | freshness invariant                                                  |
| 667+     | `bisim_I_mini_HE_mini_unconditional`      | final bisim theorem                                                  |

`05-worked-example.md` walks through this file in detail — pause
on this entry's table when reading that document so you have the
file map handy.

---

## Where the `make check-no-admit` target lives

`mechanization/Makefile` defines the verification targets:

```
make             # build all .v files
make check-no-admit   # verify no Admitted; verify every Axiom
                       # has an AXIOM-CITE comment
```

The target enforces two invariants:

- `grep 'Admitted\.' *.v Examples/*.v` returns no matches.
- For every `Axiom` declaration, the immediately-preceding line
  contains an `(* AXIOM-CITE: … *)` comment.

This is the build-time mechanism that prevents "fake" axioms from
slipping in. See `09-verification-and-release.md` for usage.

---

## Recap

You now know where every artefact lives and roughly what it does.
The next document, `04-r1-r4-framework.md`, presents the four
proof obligations formally — what you must show to claim
bisimilarity. After that, `05-worked-example.md` walks through
`Examples/SmallSubLang.v` to show how the obligations are
discharged in practice.
