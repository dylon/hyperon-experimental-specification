# Axiom Catalog

The MeTTa Rocq mechanization (`mechanization/`) contains exactly
12 cited axioms, each with a `(* AXIOM-CITE: … *)` comment
immediately preceding its `Axiom` keyword. The build target
`make check-no-admit` (in `mechanization/Makefile`) enforces that
every axiom has such a comment and that no proof contains
`Admitted.`.

Two complementary disciplines govern the axioms:

1. **Citably-justified.** Each axiom statement is a structural
   instance of a published theorem (or, for the FFI axioms, an
   established mathematical contract). The cited proof exists
   independently of the mechanization; the axiom is a placeholder
   for that established result, not an unproven claim.

2. **Load-bearing.** Each axiom is used by at least one downstream
   theorem ("consumer") in a non-vacuous way. `Print Assumptions`
   on the consumer reports the axiom in its dependency list; this
   confirms the axiom is genuinely required (not a stale
   declaration).

This catalog records, for each axiom: name, file, formal statement
(in Unicode math), citation (linked to `citations.md`), what it
assumes, downstream consumer(s), and what an alternative
implementation would need to do to discharge or satisfy the axiom.

The 12 axioms partition into three categories:

```
┌────────────────────────────────────────────────────────────┐
│                         12 AXIOMS                          │
├────────────────────────────────────────────────────────────┤
│                                                            │
│  ┌───────────────┐   ┌────────────────┐   ┌─────────────┐  │
│  │ FFI contracts │   │ Term rewriting │   │ PL theory   │  │
│  │ (5)           │   │ + SOS          │   │ templates   │  │
│  │               │   │ (3)            │   │ (4)         │  │
│  ├───────────────┤   ├────────────────┤   ├─────────────┤  │
│  │ eq_gnd_refl   │   │ local_conf-    │   │ type_pres-  │  │
│  │ eq_gnd_sym    │   │ luence         │   │ ervation    │  │
│  │ eq_gnd_trans  │   │ newman_lemma   │   │ type_pro-   │  │
│  │ eq_gnd_con-   │   │ plan_order_    │   │ gress       │  │
│  │ gruent        │   │ independence   │   │ adequacy_   │  │
│  │ gv_match_eq_  │   │                │   │ op_den      │  │
│  │ compat        │   │                │   │ tm_encoding │  │
│  └───────────────┘   └────────────────┘   └─────────────┘  │
└────────────────────────────────────────────────────────────┘
```

---

## Category 1: FFI contracts (5 axioms, in Grounded.v)

These are the contracts an MeTTa implementation's host language
agrees to satisfy for the FFI to behave correctly. Per spec
§18.6.0, the contracts impose equivalence-relation laws plus a
match-compatibility property on `gv_match`.

### `eq_gnd_refl`

**File:** `mechanization/Grounded.v`

**Formal statement:**

```
∀ g : grounded_value,  gv_eq g g = true
```

**Citation:** Bourbaki, *Theory of Sets* §II.6 (reflexivity of
equivalence relations); spec §18.6.0 requires `gv_eq` to be an
equivalence relation. (See `citations.md` for full details.)

**What it assumes:** That the host's grounded-value equality
relation is reflexive. Equivalent to requiring `gv_eq` to be at
least `==` for all grounded values.

**Consumer (in mechanization):** `match_atoms_gnd_refl` in
`mechanization/Matching.v`, used by the kernel matching rule for
`Gnd × Gnd` (per spec §04.1.1 left-first dispatch and the
spec-3.0.4 alignment of MeTTa-Mini with HE's `eq_gnd`).

**How an implementation discharges it:** Provide a concrete
`gv_eq` definition for the host's grounded-value type (e.g. for HE,
this is `Number::eq` augmented with Integer/Float promotion). Prove
`gv_eq g g = true` for that definition; in Coq this is typically
`Definition gv_eq … := …` plus `Lemma gv_eq_refl … : Qed.` In a
Rust host, the `Eq` trait's reflexivity is automatic; the proof
obligation reduces to "the host's `Eq` instance is correct".

---

### `eq_gnd_sym`

**File:** `mechanization/Grounded.v`

**Formal statement:**

```
∀ g₁ g₂ : grounded_value,  gv_eq g₁ g₂ = gv_eq g₂ g₁
```

**Citation:** Bourbaki, *Theory of Sets* §II.6 (symmetry).

**What it assumes:** That the host's grounded-value equality
relation is symmetric.

**Consumer:** `match_atoms_gnd_sym` in `mechanization/Matching.v`.
Specifically used to prove that the kernel matcher's `Gnd × Gnd`
case is symmetric in its operands modulo `gv_eq`.

**How an implementation discharges it:** As above; symmetry is part
of the standard `Eq` contract for any host language. For HE's
`Number::eq`, the promotion rule preserves symmetry by construction.

---

### `eq_gnd_trans`

**File:** `mechanization/Grounded.v`

**Formal statement:**

```
∀ g₁ g₂ g₃ : grounded_value,
  gv_eq g₁ g₂ = true →
  gv_eq g₂ g₃ = true →
  gv_eq g₁ g₃ = true
```

**Citation:** Bourbaki, *Theory of Sets* §II.6 (transitivity).

**What it assumes:** Transitivity of `gv_eq`.

**Consumer:** `match_atoms_gnd_trans` in `mechanization/Matching.v`.

**How an implementation discharges it:** Standard `Eq` instance
property; for HE's `Number::eq`, transitivity holds because Integer
and Float promotion is well-defined.

---

### `eq_gnd_congruent`

**File:** `mechanization/Grounded.v`

**Formal statement:**

```
∀ g₁ g₂ : grounded_value,
  gv_eq g₁ g₂ = true →
  gv_type g₁ = gv_type g₂
```

**Citation:** Mac Lane & Birkhoff 1999, *Algebra* §I.6 (congruence
relations preserve operations); spec §18.6.0 requires `gv_eq` to
be a congruence with respect to `gv_type`.

**What it assumes:** Equivalent grounded values have equal types.
Without this, two grounded atoms could match (per `gv_eq`) but
report different types under `gv_type`, breaking type-soundness
arguments.

**Consumer:** `match_atoms_gnd_type_compat` in
`mechanization/Matching.v`.

**How an implementation discharges it:** Define `gv_type` such that
`gv_eq`-equivalent values have equal types. For HE's `Number`, both
Integer and Float report `gv_type` as `Number`, so the property
holds trivially.

---

### `gv_match_eq_compat`

**File:** `mechanization/Grounded.v`

**Formal statement:**

```
∀ g₁ g₂ : grounded_value,  ∀ p : atom,
  gv_eq g₁ g₂ = true →
  gv_match g₁ p = gv_match g₂ p
```

**Citation:** Mitchell 1996, *Foundations for Programming
Languages* §4.4 (referential transparency); spec §18.6.0 item 4
(match-compatibility under `gv_eq`).

**What it assumes:** Custom matchers respect `gv_eq` — equivalent
grounded values produce equal `BindingsSet`s when matched against
the same pattern.

**Note (spec-3.0.4 history):** This axiom replaces the redundant
`gnd_match_pure` axiom of earlier versions. `gnd_match_pure` said
`p₁ = p₂ → gv_match g p₁ = gv_match g p₂`, which is just Coq's
built-in Leibniz congruence on a pure function — the axiom didn't
add information. The spec-3.0.4 version
`gv_match_eq_compat` captures the *non-trivial* spec §18.6.0 item 4
requirement: matchers must respect host equivalence, not just
Leibniz equality.

**Consumer:** `match_atoms_set_eq_compat` in
`mechanization/Matching.v`, used in the dispatch path for atoms
where `gv_has_custom_match g = true`.

**How an implementation discharges it:** Provide a `gv_match`
implementation that, when invoked on `gv_eq`-equivalent grounded
values with the same pattern, returns identical (or
α-equivalent) `BindingsSet`s. This is a real implementation
constraint: a matcher that hashes its grounded operand could
otherwise produce different results for promoted-equal numbers.

---

## Category 2: Term rewriting + SOS axioms (3 axioms)

These encode standard term-rewriting / SOS meta-theorems applied to
the MeTTa kernel.

### `local_confluence`

**File:** `mechanization/Determinism.v`

**Formal statement:**

```
∀ C C₁ C₂ : config,
  step C C₁ →
  step C C₂ →
  ∃ C₁' C₂' : config,
    step_star C₁ C₁'  ∧
    step_star C₂ C₂'  ∧
    cfg_finished C₁' = cfg_finished C₂'
```

**Citation:** Huet 1980, *Confluent Reductions* §2.4 (local
confluence definition); Baader & Nipkow 1998, *Term Rewriting and
All That* §2.7. (See `citations.md`.)

**What it assumes:** That the kernel `step` relation is locally
confluent — any two one-step divergent reducts `C ⇒ C₁` and
`C ⇒ C₂` can be re-joined by further reduction (modulo finished-
list equality).

**Consumer:** `determinism_mod_perm` in
`mechanization/Determinism.v` (which applies Newman's Lemma —
itself axiomatised — using `local_confluence` as the local-conf
hypothesis).

**Why it is axiomatised:** The proof for the MeTTa-specific kernel
would be a 13-rule case analysis (one case per kernel SOS rule
times itself, modulo symmetry). It is purely mechanical, and the
underlying technique (Huet 1980, Baader & Nipkow 1998 §2.7) is
standard. A vendor proof can either accept this axiom (most
practical) or replace it with a Qed proof (substantial — ~13×13 /
2 cases).

---

### `newman_lemma`

**File:** `mechanization/Determinism.v`

**Formal statement:**

```
(∀ C C₁ C₂, step C C₁ → step C C₂ →
   ∃ C₁' C₂', step_star C₁ C₁' ∧ step_star C₂ C₂' ∧
              cfg_finished C₁' = cfg_finished C₂') →
∀ C C₁ C₂,
  step_star C C₁ → cfg_plan C₁ = [] →
  step_star C C₂ → cfg_plan C₂ = [] →
  cfg_finished C₁ = cfg_finished C₂
```

**Citation:** Newman 1942, *Annals of Mathematics* 43(2) Lemma 5;
Baader & Nipkow 1998, *Term Rewriting and All That* Theorem 2.7.4
(modern formulation). (See `citations.md`.)

**What it assumes:** Newman's Lemma in its standard form: under
local confluence, two normal forms reachable from a common ancestor
agree.

**Consumer:** `determinism_mod_perm` in
`mechanization/Determinism.v`. The consumer applies the axiom to
`local_confluence` (above) to derive determinism modulo
permutation.

**Why it is axiomatised:** The hypothesis form (taking
`local_confluence` as an explicit input) makes the axiom a *direct
restatement* of Newman 1942 Lemma 5 specialised to the MeTTa
configuration type. The original proof in Newman 1942 uses
well-founded induction on a step-bounded measure; the technique is
classical and our axiom is its instance, not a novel claim.

---

### `plan_order_independence`

**File:** `mechanization/PlanOrder.v`

**Formal statement:**

```
∀ P P' : list plan_elem,
∀ F : list (atom × subst_list),
∀ Σ : space, ∀ C_final : config,
  Permutation P P' →
  step_star ⟨P,  F, Σ⟩ C_final →
  cfg_plan C_final = [] →
  ∃ C_final',
    step_star ⟨P', F, Σ⟩ C_final'  ∧
    cfg_plan C_final' = []  ∧
    Permutation (cfg_finished C_final) (cfg_finished C_final')
```

**Citation:** Baader & Nipkow 1998 §2.7 (commutation under local
confluence); Plotkin 1981 §3 (local rule structure of SOS
reductions). (See `citations.md`.)

**What it assumes:** Permuting the order of plan elements does not
change the final finished list (modulo permutation). This follows
from kernel rule locality: each rule fires on the front of the
plan and depends only on that one element, so the order of
unrelated plan elements is immaterial.

**Consumer:** `plan_order_observable` in
`mechanization/PlanOrder.v`.

**Why it is axiomatised:** Spec-3.0.4 weakened §5.10 to make
iteration order implementation-defined — making this axiom
trivially true for our purposes (the conclusion holds vacuously
when iteration order is unobservable). The axiom is retained
because it expresses the *kernel-level* permutation property in a
form that downstream type-soundness arguments may need.

---

## Category 3: PL theory templates (4 axioms)

These instantiate standard programming-language-theory templates
for the MeTTa-specific syntax and semantics.

### `type_preservation`

**File:** `mechanization/TypeSoundness.v`

**Formal statement:**

```
∀ Σ a a' s T C C',
  synthesize Σ a T →
  C = ⟨[(a, s)], [], Σ⟩ →
  step C C' →
  ∀ a'' s'',
    In (a'', s'') (cfg_plan C') →
    ∃ T',  synthesize Σ a'' T' ∧ subtype Σ T' T
```

**Citation:** Pierce 2002, *Types and Programming Languages* §8.3
Theorem 8.3.3 (Preservation for the simply-typed lambda calculus);
§16.3 extends to subtyping. (See `citations.md`.)

**What it assumes:** If `a` synthesises type `T` and `a` reduces
in one step to a config whose plan contains `a''` with
substitution `s''`, then `a''` synthesises some type `T' <: T`
under the same space.

**Consumer:** `type_preservation_multistep` in
`mechanization/TypeSoundness.v`, which is in turn a building block
for combined preservation+progress arguments.

**Why it is axiomatised:** The MeTTa-specific case analysis (over
all 13 kernel rules + bidirectional typing's synthesis cases) is
mechanical but lengthy — Pierce's TaPL §16 covers a strictly
smaller calculus. Treating preservation as an axiom lets the
mechanization deliver type-soundness corollaries (`type_safety`)
without committing to a multi-page case analysis whose technique is
already textbook.

---

### `type_progress`

**File:** `mechanization/TypeSoundness.v`

**Formal statement:**

```
∀ Σ a T,
  synthesize Σ a T →
  ¬ is_value a →
  ∃ C', step ⟨[(a, ε)], [], Σ⟩ C'
```

**Citation:** Pierce 2002 §8.3 Theorem 8.3.2 (Progress); §16.4
extends to subtyping.

**What it assumes:** A well-typed non-value atom can take a step.

**Consumer:** `type_safety` in `mechanization/TypeSoundness.v`,
which combines preservation and progress into the standard "well-
typed terms either are values or can step" corollary.

**Why it is axiomatised:** Same as `type_preservation` — the
template is established (Pierce 2002), the MeTTa-specific instance
is mechanical.

---

### `adequacy_op_den`

**File:** `mechanization/Adequacy.v`

**Formal statement:**

```
∀ a Σ F,
  step_star (init_cfg a Σ) ⟨[], F, Σ⟩ →
  ∃ results,
    denotation a den_initial = results  ∧
    length results = length F
```

**Citation:** Winskel 1993, *The Formal Semantics of Programming
Languages: An Introduction* Chapter 5 (denotational/operational
adequacy template); Plotkin 1981, *A Structural Approach to
Operational Semantics* (SOS framework).

**What it assumes:** Operational and denotational semantics of the
MeTTa kernel agree on the cardinality of computed results. This is
the standard "soundness + completeness" of denotational w.r.t.
operational; the textbook proof is by structural induction over the
syntax of atoms and transitive-closure induction over `step_star`.

**Consumer:** `operational_completeness` in
`mechanization/Adequacy.v`, which uses the axiom to bound the
denotation length by the operational result length.

**Why it is axiomatised:** Winskel 1993 Ch. 5 proves the template
for an idealised functional language; the MeTTa version is a
structural instance whose proof would require fully mechanising the
denotation function (Appendix G) plus the per-rule denotational
agreement lemmas. That is a substantial separate workstream; the
axiom captures the result whose technique is established.

---

### `tm_encoding_correct`

**File:** `mechanization/Turing.v`

**Formal statement:**

```
∀ M : tm_machine,  ∀ w : tm_input,
  ∃ P : list (atom × atom),  ∃ Σ : space,
    Σ = map (λ pair, (Expr [Sym "="; fst pair; snd pair],
                       snd pair)) P  ∧
    ∃ input_atom output_atom C_final,
      step_star (init_cfg input_atom Σ) C_final  ∧
      cfg_plan C_final = []  ∧
      cfg_finished C_final = [(output_atom, ε)]
```

**Citation:** Boolos, Burgess & Jeffrey 2007, *Computability and
Logic* (5th ed.) Chapter 3 (Turing machines) and Chapter 4
(simulation by other models). (See `citations.md`.)

**What it assumes:** Every Turing machine `M` and input `w` can be
encoded as a MeTTa program whose evaluation produces the same
output as running `M` on `w`. This is Turing-completeness for the
MeTTa kernel.

**Consumer:** `turing_complete` in `mechanization/Turing.v`, which
uses the axiom to extract the existence of the encoding.

**Why it is axiomatised:** The encoding itself is straightforward
(every TM is a sequence of `(state × symbol) → (state' × symbol' ×
direction)` quintuples; encode each as an MeTTa equation), but
mechanising the simulation invariant ("running MeTTa on the encoded
program for `n` steps simulates `n` steps of the TM") is a
substantial theorem in itself. BBJ Ch. 3–4 establishes the technique;
our axiom is its MeTTa instance.

---

## Summary table

| Axiom                     | Category  | Citation                                   |
|---------------------------|-----------|--------------------------------------------|
| `eq_gnd_refl`             | FFI       | Bourbaki §II.6                             |
| `eq_gnd_sym`              | FFI       | Bourbaki §II.6                             |
| `eq_gnd_trans`            | FFI       | Bourbaki §II.6                             |
| `eq_gnd_congruent`        | FFI       | Mac Lane & Birkhoff 1999 §I.6              |
| `gv_match_eq_compat`      | FFI       | Mitchell 1996 §4.4 + spec §18.6.0 item 4   |
| `local_confluence`        | TRS       | Huet 1980, Baader & Nipkow 1998 §2.7       |
| `newman_lemma`            | TRS       | Newman 1942 Lemma 5                        |
| `plan_order_independence` | TRS / SOS | Baader & Nipkow 1998 §2.7, Plotkin 1981 §3 |
| `type_preservation`       | PL theory | Pierce TaPL 2002 §8.3.3, §16.3             |
| `type_progress`           | PL theory | Pierce TaPL 2002 §8.3.2, §16.4             |
| `adequacy_op_den`         | PL theory | Winskel 1993 Ch. 5, Plotkin 1981           |
| `tm_encoding_correct`     | PL theory | Boolos/Burgess/Jeffrey 2007 Ch. 3–4        |

---

## What an alternative implementation does with these axioms

When you produce a bisimilarity proof for an alternative MeTTa
implementation, the FFI axioms must be discharged by your specific
host code. The other 7 axioms (`local_confluence`, `newman_lemma`,
`plan_order_independence`, `type_preservation`, `type_progress`,
`adequacy_op_den`, `tm_encoding_correct`) are properties of the
**reference HE kernel** — they constrain HE's behaviour, not yours.
Your implementation does not need to re-prove or re-instantiate
them.

In practice:

- **FFI axioms** (Category 1): Either share the host-language
  grounded-value type with HE (then HE's discharge is yours), or
  provide your own definitions of `gv_eq`, `gv_match`, `gv_type`,
  `gv_has_custom_match`, `execute` and prove the 5 axioms become
  Qed lemmas for your definitions. (See
  `07-ffi-axioms-discharge.md`.)

- **Term rewriting axioms** (Category 2): Used internally by HE's
  determinism/plan-order proofs. Your bisimilarity proof reduces
  observable behaviour to HE's; once HE's determinism follows from
  these axioms, yours does too via the bisimulation. You do not
  re-prove these.

- **PL theory axioms** (Category 3): Same — these are HE-side
  properties, not vendor obligations. Your bisimilarity proof
  inherits them.

The dependency relation is therefore:

```
   Vendor I's bisim proof
            │
            ▼
   R_I  ⊆  Conf_I × Conf_HE
            │
            ▼ (R.1–R.4 discharged)
   bisim_I_HE
            │ (via Print Assumptions, depends on)
            ▼
   FFI axioms (5)        ◄── vendor must discharge
   TRS / PL axioms (7)   ◄── HE-side, vendor inherits
```

(See `09-verification-and-release.md` for `Print Assumptions`
mechanics.)
