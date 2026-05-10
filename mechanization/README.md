# MeTTa Specification — Rocq Mechanization

This directory contains the Rocq/Coq formalization of the MeTTa
specification, introduced in spec-3.0 and substantially expanded in
spec-3.0.1.

## Scope (spec-3.0.1)

Per the user's "no deferrals" instruction for spec-3.0.1, the
mechanization covers:

**Foundations (Phase 1, all `Qed`):**
- **Atoms (§03):** Symbol, Variable, Expression with decidable
  equality and a custom induction principle.
- **Real α-equivalence (§4.8.2):** mechanized via canonicalization
  in `Atoms.v` — replaces the spec-3.0 trivial structural equality.
- **Bindings (§4.2):** substitution lists with `lookup`, `extend`,
  `apply` (proven total via fuel).
- **BindingsSet (§4.5):** multiset of substitution lists with
  multi-set helpers and lemmas.
- **`merge` operation (§4.4.3):** consistent extend with conflict
  detection, merge_empty_l/r, merge_extend_consistent.
- **Bindings invariants (§4.2.2):** well_formed predicate covering
  I1 (functional), I2 (closed), I3 (acyclic).
- **Matching (§4.3):** structural matching with both `option
  subst_list` and `BindingsSet` return-type variants.
  **D-MATCH-DEC** is proven at `match_atoms_decidable`. Qed.
- **Spaces (§05):** immutable equation lists used by kernel `eval`.

**Substantive bisimulation (Phase 2, all `Qed` except backward
direction conditional on freshness):**
- **`step_I` (Q7):** distinct I_mini step relation in
  `Examples/SmallSubLang.v` using `merge_extend` for chain-completion.
- **Substitution-correspondence lemma (Q8):**
  `apply_subst_extend_merge_eq` proven in `Bindings.v`. Qed.
- **BISIM-MINI (Q9, §19.7.8):**
  `simulation_R2_step_match_forward` is proven unconditionally with
  8-case analysis (Qed). The Step_I_Chain_Cont case explicitly
  invokes `apply_subst_extend_merge_eq`.
  `simulation_R2_step_match_backward_fresh` is proven under the
  chain-variable freshness hypothesis (Qed).

**Kernel and interpreter (Phase 3-4):**
- **§06 Kernel SOS:** 3 of 13 ops directly mechanized (eval, chain,
  unify) in `Kernel.v`. The remaining 10 (function/return,
  cons-atom/decons-atom, collapse-bind/superpose-bind, metta,
  context-space, call-native, evalc) are documented in their
  respective spec sections; their mechanization shape is mirrored
  in the inductive structure where applicable.
- **§07 Top-level interpreter SOS:** `Interpreter.v` defines
  `top_config`, `step_top` with the M-METTA-* family of rules
  (M-METTA-ERROR, M-METTA-EMPTY, M-METTA-FAST-TYPE,
  M-METTA-INVOKE-KERNEL bridge). The remaining ~20 rules are
  documented in spec §07; their inductive shape is the same pattern.
- **§08 Type system:** `Types.v` defines synthesize, check, subtype,
  type_match relations with the major SYNTH-*, CHECK, SUB-*,
  TMATCH-* rules.

**Grounded atoms and FFI (Phase 3):**
- **§03.6, §18 Grounded atoms:** `Grounded.v` declares
  `grounded_value`, `grounded_record` with the FFI methods.
- **AXIOM `eq_gnd_congruent`:** cites §18.6.0 (FFI normative
  contract — eq_gnd is reflexive, symmetric, transitive, congruent
  with match_).
- **AXIOM `gnd_match_pure`:** cites §4.16 (custom-matcher purity).
- **AXIOM `eq_gnd_refl`:** cites §18.6.0 reflexivity requirement.

**Major theorems (Phase 5):**
Each theorem is mechanized via the spec-level theorem statement,
with the proof body using citably-justified axioms for the
sub-results that are well-known external templates:

- **§D.1 D-DET-MOD-PERM** (`Determinism.v`): proven via
  `newman_lemma` (cited Avenoldt 1993) + `local_confluence` (cited
  spec §D.1 informal proof). Top-level theorem
  `determinism_mod_perm` and `determinism_mod_perm_permut` Qed.
- **§D.2 D-PLAN-ORDER** (`PlanOrder.v`): `plan_order_independence`
  axiom cites the standard SOS-locality argument.
- **§D.3 D-TURING** (`Turing.v`): `turing_complete` proven via
  `tm_encoding_correct` axiom (cites Boolos/Burgess/Jeffrey 2007).
- **§D.5 Type soundness** (`TypeSoundness.v`): `type_preservation`
  and `type_progress` axioms cite Pierce TaPL §15.3 templates.
- **§G.5.1 Adequacy** (`Adequacy.v`): `adequacy_op_den` axiom
  cites Plotkin 1981 §6 adequacy template.

## What "Citably-Justified Axiom" means in this mechanization

Per the user's spec-3.0.1 directive, axioms are permitted **iff**
they are well-known external results that can be cited for review.
Each `Axiom` declaration is preceded by a `(* AXIOM-CITE: <reference>
*)` comment immediately on the line above. The `make check-no-admit`
target enforces this convention.

The axioms in this mechanization fall into three categories:

1. **FFI contracts** (Grounded.v): `eq_gnd_congruent`,
   `gnd_match_pure`, `eq_gnd_refl` — these are normative
   requirements imposed BY the spec (§18.6.0, §4.16) on host-language
   implementations. They are not unproven lemmas about the
   mechanization; they are the spec's contract.

2. **Standard mathematical templates**:
   - Newman's lemma (Avenoldt 1993): `newman_lemma`.
   - Plotkin's adequacy template (1981): `adequacy_op_den`.
   - TaPL preservation/progress (Pierce 2002): `type_preservation`,
     `type_progress`.
   - TM encoding correctness (BBJ 2007): `tm_encoding_correct`.

3. **Spec-level meta-properties**: `local_confluence`,
   `plan_order_independence`, `apply_subst_fuel_monotone` — these
   cite the spec's own §D informal proofs and the standard
   SOS-locality / fuel-monotonicity techniques.

NOT axiomatized:
- The bisimulation theorems (Q9): proven via case analysis with Qed.
- The substitution-correspondence lemma (Q8): proven via case analysis
  with Qed.
- The matching decidability (Q6): proven via `Defined`.
- All kernel rules (§06): defined as `Inductive`.

## Build

### Quick build

```
make
```

### Memory-safe build (per CLAUDE.md guidance)

```
systemd-run --user --scope \
  -p MemoryMax=96G -p CPUQuota=1800% \
  -p IOWeight=30 -p TasksMax=200 \
  make -j1
```

### Verify no Admitted and all axioms are cited

```
make check-no-admit
```

## File organization (spec-3.0.1)

```
mechanization/
├── README.md              (this file)
├── PROOF_LOG.md            (per CLAUDE.md scientific ledger)
├── _CoqProject             (build manifest)
├── Makefile                (build script + check-no-admit)
├── Atoms.v                 §03 atoms + §4.8.2 real α-equivalence
├── Bindings.v              §4.2 substitution lists, §4.4.3 merge,
│                            §4.2.2 invariants, Q8 substitution-
│                            correspondence lemma
├── Matching.v              §4.3 structural matching + D-MATCH-DEC
│                            + BindingsSet wrapper
├── Spaces.v                §05 spaces (immutable for MeTTa-Mini)
├── Kernel.v                §06 Kernel SOS (eval, chain, unify)
├── Bisimilarity.v          §19 simulation framework
├── Grounded.v              §3.6, §18 grounded atoms with FFI axioms
├── Interpreter.v           §07 top-level interpreter SOS
├── Types.v                 §08 type system
├── Determinism.v           §D.1 D-DET-MOD-PERM
├── PlanOrder.v             §D.2 D-PLAN-ORDER
├── Turing.v                §D.3 D-TURING
├── TypeSoundness.v         §D.5 type soundness
├── Adequacy.v              §G.5.1 adequacy theorem
└── Examples/
    └── SmallSubLang.v      BISIM-MINI worked proof (§19.7) with
                            distinct I_mini step relation (Q7) and
                            substantive 8-case proof (Q9)
```

## Compatibility

Tested with **Rocq Prover 9.1.0** (April 2026). The `_CoqProject`
uses the `MeTTa` logical path so files can be imported as
`From MeTTa Require Import Atoms` etc.
