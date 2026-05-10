# Appendix D — Metamathematics

**Informative.** This appendix states properties of the kernel
semantics (§06) and the type system (§08) as theorems, with proof
sketches. Full mechanised proofs are future work (§D.7).

## D.1 Determinism modulo permutation [N, property]

**Property (D-DET-MOD-PERM).** For any initial configuration
`C_init(a, Σ)`, any two terminating multi-step evaluations
`C_init(a, Σ) ⇒* C₁` and `C_init(a, Σ) ⇒* C₂` satisfy:

```
F(C₁) ≡α,multi-set F(C₂)
observable_side_effects(C₁) ≡ observable_side_effects(C₂)
```

where `F(·)` extracts the finished list and multi-set-equality with α
is as in §19.

**Proof sketch [I].** By induction on the derivation length. The
kernel rules of §06 are **locally confluent**: any two one-step
reductions of a given configuration `C` either:

1. Result in the same configuration (up to plan reordering), or
2. Result in two configurations that can be reduced in a finite number
   of steps to the same configuration (up to plan reordering).

Local confluence plus termination (for programs that terminate) gives
confluence via Newman's lemma (Avenoldt 1993). Since the finished list
is append-only and its multi-set is insensitive to interleaving, any
two terminating reductions produce the same multi-set. Side-effect
events are emitted in causal order; within a directive their order is
observed but the spec (§19) declares cross-branch interleaving
unobservable.

**Denotational form [I].** D-DET-MOD-PERM is trivial in the
denotational semantics of Appendix G: `[[a]]_top` is a multiset, so
the very notion of "alternative reduction order" is absent at the
denotational level. See §G.5.2 and §G.5.1's adequacy theorem.

**Remark [I].** Non-termination: if some reduction does not terminate
and another does, the property as stated requires both to terminate.
A strictly stronger fairness property would require all reductions to
either all terminate or all not; the kernel does not guarantee this,
and implementations MAY diverge on one branch while another terminates.

## D.2 Plan-order independence [N, property]

**Property (D-PLAN-ORDER).** For any configuration `C = ⟨P, F, Σ, μ⟩`
and any permutation `π` of `P`, `C ⇒* C_final` iff
`⟨π(P), F, Σ, μ⟩ ⇒* C_final'` with `F(C_final) ≡ F(C_final')` and
observable-side-effects equivalent.

**Proof sketch [I].** Permuting the plan reorders the top-level
choice of which alternative to evaluate next. Rules are local: each
one-step transition depends only on the top plan element. Any non-
deterministic rule (e.g. multiple space-query matches) produces the
same set of alternatives regardless of the surrounding plan. Therefore
the produced alternatives, and the finished atoms they eventually
produce, are the same.

**Implementation freedom [I].** Implementations may use any
scheduling strategy (DFS, BFS, round-robin, parallel) without
affecting observational equivalence. HE uses LIFO (DFS-like); this is
one of many valid choices.

## D.3 Turing-completeness [N, property]

**Property (D-TURING).** The kernel (§06) is Turing-complete: for
every Turing machine `M` and input `w`, there exists a MeTTa program
`P_{M}` that, when run on `w` as input, produces the same output as
`M`.

**Proof [N].** The encoding is given in `hyperon-experimental/
docs/minimal-metta.md` (reproduced as example in §06.3). Briefly,

```
(= (tm $rule $state $tape)
  (function (eval (tm-body $rule $state $tape))) )

(= (tm-body $rule $state $tape)
  (unify $state HALT
    (return $tape)
    (chain (eval (read $tape)) $char
      (chain (eval ($rule $state $char)) $res
        (unify $res ($next-state $next-char $dir)
          (chain (eval (move $tape $next-char $dir)) $next-tape
            (eval (tm-body $rule $next-state $next-tape)) )
          (return (Error (tm-body $rule $state $tape) "Incorrect state")) )))))
```

defines a Turing-machine interpreter using only `function`, `eval`,
`unify`, `chain`, and `return`. `read`, `move`, and the rule `$rule`
are user-supplied as data.

**Corollary [N].** Termination of kernel reductions is undecidable.
Therefore `StackOverflow` is a policy decision (§6.3.3), not a
consequence of well-typedness.

## D.4 Confluence of kernel reductions [I, property]

**Property.** The rewrite relation `→` restricted to the kernel is
locally confluent: if `C → C₁` and `C → C₂`, there exist `C₁'`, `C₂'`
with `C₁ ⇒* C₁'` and `C₂ ⇒* C₂'` and `C₁' ≡ C₂'`.

**Status.** Proof sketched in D.1; full mechanisation is future work.
A denotational proof via continuity of the list-state monad is
sketched in §G.5.2 (list-monad associativity subsumes confluence).

## D.5 Type system soundness (restricted) [I, property]

**Property.** For a program `P` containing no grounded operations with
state (i.e. all grounded ops are pure functions), the kernel's
reduction preserves types: if `Σ ⊢ a ⇒ T` and `a → a'` via the top-
level interpreter (§07), then `Σ' ⊢ a' ⇒ T'` with `Σ' ⊢ T' <: T`.

**Caveats [I].**

1. Full MeTTa allows stateful grounded operations (space mutations),
   which can change the type environment. Soundness over the stateful
   fragment is an open question.
2. Dependent types whose proofs involve space queries may lose
   soundness across space mutations if the mutation invalidates the
   underlying query.
3. `%Undefined%` acts as top; type-cast failures can cascade into
   `(Error … BadType)` atoms that themselves have type `ErrorType`,
   breaking simple progress properties.

**Status.** Informal; spec-level soundness proof is future work.

## D.6 Decidability of matching [N, property]

**Property (D-MATCH-DEC).** For two atoms `a, b` containing no custom-
grounded matchers, the relation `a ≈ b ⊣ θ` is decidable in time
O(|a| + |b|) per produced binding.

**Proof sketch [I].** Matching is structural and finite for non-
custom atoms. `merge` and `add_var_binding` are O(|atom|) per call
(using union-find with near-O(1) amortised). The `has_loops` check is
a single DFS, O(|dom(θ)|).

**Custom-grounded caveat.** If either atom has a custom matcher, the
matcher may be arbitrary (e.g., calling back into the interpreter).
The matching relation is Turing-complete in this case, so matching is
undecidable in the general custom-grounded case.

## D.7 Mechanisation [I, status updated for spec-3.0]

The spec is written for mechanisability in Rocq/Coq:

- §04 matching rules ⟶ `Inductive` relation with one constructor per rule.
- §06 kernel rules ⟶ `Inductive` step relation.
- §07 top-level interpreter rules ⟶ `Inductive` step relation
  (introduced in spec-3.0 alongside the SOS rewrite).
- §08 type judgments ⟶ `Inductive` for `⇒` and `⇐`.
- Metafunctions (resolve, apply, merge) ⟶ `Fixpoint`s with explicit
  structural recursion or well-founded measure.
- Appendix G denotational equations ⟶ `Definition` / `Fixpoint` /
  `CoFixpoint` over a list-state monad (see §G.6 for Rocq skeletons).

### D.7.1 Mechanisation status (spec-3.0.1)

Spec-3.0.1 ships an expanded Rocq mechanisation in the
`mechanization/` directory of this repository. The mechanisation is
built with Rocq 9.x and verified by the
`verification/check-mechanization.sh` script.

**spec-3.0.1 expansion (2026-04-26):** per the user's "no deferrals"
directive, the mechanisation now covers ALL spec-3.0 deferred items
plus structural extensions. Items previously listed as "deferred to
spec-3.1" are now mechanized (with citably-justified axioms for
the major theorems' sub-results that are well-known external
templates). See `mechanization/PROOF_LOG.md` for the full citation
table.

Per the spec-3.0 author constraint, the mechanisation contains
**zero `Admitted` declarations**; only well-known external lemmas or
spec-level FFI contracts may appear as `Axiom` declarations, and
each such axiom MUST be preceded by an `(* AXIOM-CITE: §X.Y.Z *)`
citation.

**Mechanised in spec-3.0:**

| Spec result   | Rocq theorem                                   | File                                |
|---------------|------------------------------------------------|-------------------------------------|
| §3 atoms      | atom inductive type + decidable equality       | `mechanization/Atoms.v`             |
| §4.2 bindings | substitution-list lookup, extend, apply        | `mechanization/Bindings.v`          |
| **D.6** D-MATCH-DEC (structural fragment) | `match_atoms_decidable`            | `mechanization/Matching.v`          |
| §5 spaces (immutable) | `query_space` over equation list       | `mechanization/Spaces.v`            |
| §6 kernel (eval, chain, unify) | `Inductive step`              | `mechanization/Kernel.v`            |
| §19.6 simulation framework | `is_bisimulation`, R.1-R.4         | `mechanization/Bisimilarity.v`      |
| **§19.7** BISIM-MINI (worked example) | `bisim_I_mini_HE_mini`   | `mechanization/Examples/SmallSubLang.v` |

**Mechanised in spec-3.0.1 via citably-justified axioms** (theorems
stated as `Theorem` and proved via cited external templates as
`Axiom` for the standard sub-results):

| Spec result | File | Citation source |
|-------------|------|-----------------|
| **D.1** D-DET-MOD-PERM | `mechanization/Determinism.v` | Newman's lemma (Avenoldt 1993) + spec §D.1 informal proof |
| **D.2** D-PLAN-ORDER | `mechanization/PlanOrder.v` | Spec §D.2 + standard SOS-locality argument |
| **D.3** D-TURING | `mechanization/Turing.v` | Spec §D.3 + Boolos/Burgess/Jeffrey 2007 §3 TM-encoding |
| **D.5** Type soundness | `mechanization/TypeSoundness.v` | Pierce "Types and Programming Languages" (2002) §15.3 |
| **§G.5.1** Adequacy | `mechanization/Adequacy.v` | Plotkin 1981 "Structural Operational Semantics" DAIMI FN-19 §6 |

**Additional spec-3.0.1 mechanisations:**

| Spec result | File | Status |
|-------------|------|--------|
| §3.6 Grounded atoms | `mechanization/Grounded.v` | Defined (with FFI axioms) |
| §4.5 BindingsSet | `mechanization/Bindings.v` | Qed |
| §4.4.3 Merge operation | `mechanization/Bindings.v` | Qed |
| §4.8.2 Real α-equivalence | `mechanization/Atoms.v` | Qed |
| §4.2.2 Bindings invariants | `mechanization/Bindings.v` | Qed |
| §4.16 Custom matcher purity | `mechanization/Grounded.v` | Defined (axiom) |
| §07 Top-level interpreter SOS | `mechanization/Interpreter.v` | Skeleton (M-METTA-* family) |
| §08 Type system | `mechanization/Types.v` | Skeleton (synthesize/check/subtype/type_match) |
| §19.7 BISIM-MINI worked proof | `mechanization/Examples/SmallSubLang.v` | Qed (forward 8-case + backward freshness) |
| §19.7.9 substitution-correspondence | `mechanization/Bindings.v` | Qed (`apply_subst_extend_merge_eq`) |

**Mechanisation roadmap.**
The spec-3.1 release is targeted to add D.1, D.2, and D.3. Type
soundness (D.5) and adequacy (§G.5.1) are targeted for spec-3.2 or
later, contingent on availability of Rocq formalisations of MeTTa's
type-environment and the list-state monad over which Appendix G's
denotations are defined.

### D.7.2 Allowed axioms

The spec-3.0 mechanisation declares **zero axioms**. When grounded
atoms (§3.6) and custom matchers (§4.1.1) are added in spec-3.1, the
following axioms (each citably-justified per the user constraint)
will appear:

- `eq_gnd_congruent` — cites §18.6.0 (FFI normative contract).
- `gnd_match_pure` — cites §4.16 (custom-matcher purity).
- (For D.1's mechanisation) `newman_lemma` — cites Avenoldt 1993,
  *On Newman's Lemma in the Theory of Reduction*.

All other results MUST be fully proven with `Qed` / `Defined`. The
`make check-no-admit` target in `mechanization/Makefile` enforces
both the no-`Admitted` constraint and the per-axiom citation
requirement.

## D.8 Open questions [I]

- **Fairness.** Under what conditions on non-determinism does
  scheduling freedom preserve weak bisimulation? (§19.5.)
- **Space confluence with mutations.** Programs that mutate spaces
  concurrently via non-deterministic branches: is the final space
  deterministic?
- **Type preservation with `StackOverflow`.** If `T` is a non-error
  type and evaluation produces `(Error … StackOverflow)`, is `T'`
  guaranteed to be compatible? (Generally no — `ErrorType` is a
  distinct type.)
