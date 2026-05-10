# 03 — Spec Conventions and Notation

This file is the most important one in this subtree. The
spec's notation is fixed in `spec/00-preamble.md §0.5`, and is
used unaltered throughout the rest of the document. Without
the conventions in mind, the formal sections — particularly
§04 (matching), §06 (kernel SOS), §07 (top-level interpreter),
and §19 (bisimilarity) — are unreadable.

If you skipped reading `spec/00-preamble.md`, you can read this
file instead; it expands every §0.5 convention with worked
examples. After reading this file, the rest of the spec, and
the rest of this subtree, become accessible.

---

## 3.1 Why notation matters

The spec is **mechanically checkable**: the Rocq mechanization
at `../../mechanization/` ingests the inference rules
verbatim. That mechanical checkability requires that every
symbol have a fixed, unambiguous meaning. If you read `≈` as
"approximately" instead of "matches", you lose all of §04.

The notation is borrowed (with adjustments) from standard
programming-language theory:

- **Inference rules** in horizontal-bar SOS form, à la Plotkin
  1981.
- **Judgments** with fixed shapes (e.g. `Σ ⊢ a ⇒ T` for type
  synthesis), à la Pierce 2002.
- **Set / list / multiset** brackets, à la modern denotational
  textbooks (Winskel 1993).
- **Substitution and binding** notation, à la Mitchell 1996.

Where the spec departs from textbook conventions, it is to
match the Rocq mechanization or to keep MeTTa-specific
notation visually distinct (e.g. multiset brackets `⟦ ⟧` versus
set brackets `{ }`). All such departures are flagged below.

---

## 3.2 Unicode math vocabulary

These are the symbols you will encounter throughout the spec.
Each is given with its name, ASCII fallback (where any
real-life MeTTa file might use one), and definition pointer.

| Symbol          | Name                                           | ASCII fallback (in source code) | Defined in (spec)            |
|-----------------|------------------------------------------------|---------------------------------|------------------------------|
| `≈`             | matches                                        | none                            | §04.1                        |
| `⊣`             | "with" (separator in matching judgment)        | none                            | §04.1                        |
| `⊢`             | "yields" (separator in typing judgment)        | none                            | §08.2                        |
| `⟨ ⟩`           | ordered tuple                                  | none                            | §00.5.4                      |
| `⟦ ⟧`           | multiset (bag)                                 | none                            | §00.5.4                      |
| `{ }`           | set                                            | none                            | §00.5.4                      |
| `Σ`             | atomspace (Greek capital sigma)                | none                            | §00.5.1, §05.1               |
| `Γ`             | type context                                   | none                            | §00.5.1, §08                 |
| `θ, σ, ρ`       | bindings (substitutions)                       | none                            | §00.5.1, §04                 |
| `Θ`             | bindings-set (multiset of bindings)            | none                            | §00.5.1, §04.5               |
| `μ`             | module context                                 | none                            | §00.5.1, §09                 |
| `κ`             | continuation / return handler                  | none                            | §00.5.1, §06.3               |
| `φ`             | stack frame                                    | none                            | §00.5.1, §06.3               |
| `★`             | density-marker on a section title              | "(load-bearing)"                | §00.5.5                      |
| `→`             | one-step transition                            | `->`                            | §00.5.3, §06                 |
| `⇒`             | type synthesis arrow                           | `=>`                            | §00.5.3, §08                 |
| `⇐`             | type checking arrow                            | `<=`                            | §00.5.3, §08                 |
| `⇒*`            | reflexive-transitive closure of `→`            | `->>` (informal)                | §00.5.3, §06                 |
| `∈`, `∉`        | element-of, not-element-of                     | none                            | §00.5.4                      |
| `⊕`             | bindings merge (multiset-valued)               | none                            | §04.4.3                      |
| `∅`             | empty set                                      | none                            | §00.5.4                      |
| `≡α`            | α-equivalence                                  | none                            | §03.12, §04.8.2              |
| `≈_obs`         | observational equivalence                      | none                            | §19.1                        |
| `<:`            | subtype                                        | none                            | §08.5                        |
| `:`             | "has type"                                     | `:`                             | §08.2                        |
| `::`            | cons                                           | none                            | §00.5.4                      |
| `++`            | sequence concatenation                         | none                            | §00.5.4                      |
| `·` or `θ · a`  | application of bindings to atom                | none                            | §00.5.4                      |
| `∀`, `∃`        | universal, existential quantifier              | none                            | (standard)                   |
| `ε`             | empty bindings / empty sequence (context-dep.) | none                            | §00.5.4                      |
| `𝓛`, `𝓟`        | display-only bold-script for list / plan       | n/a                             | §00.5.1, §00.5.4             |

**Notes.**

- The spec is encoded in UTF-8; these symbols are taken from
  the Rocq stdlib's set of admitted Unicode characters.
- The Greek lowercase letters used for substitutions (`θ σ ρ`)
  are interchangeable choices; the spec uses `θ` as the
  primary metavariable, `σ` and `ρ` as alternates when two or
  three different bindings appear in the same rule.
- `⊣` (the matching-judgment "with") is the U+22A3 LEFT
  TACK character, *not* the U+22A2 RIGHT TACK `⊢` used in
  typing. The two look similar at small sizes; double-check
  if a rule confuses you.

---

## 3.3 Metavariable conventions

The metavariable conventions are listed in
`spec/00-preamble.md §0.5.1`. The reproduction below adds a
short pedagogical note for each entry.

| Metavariable    | Ranges over                                                | Pedagogical note                                                                                  |
|-----------------|------------------------------------------------------------|---------------------------------------------------------------------------------------------------|
| `a, b, c, t, u` | atoms                                                      | The most generic metavariables. Default for "some atom".                                          |
| `s`             | symbol atoms                                               | Used when *only* a symbol can appear (e.g., function head).                                       |
| `x, y, z`       | variable atoms                                             | The standard λ-calculus convention; do not confuse with the kernel-config plan `P`.               |
| `e`             | expression atoms                                           | An expression is `(a₁ a₂ … aₙ)`.                                                                  |
| `g`             | grounded atoms                                             | Distinct because grounded atoms may have host-side custom semantics.                              |
| `P`             | programs OR kernel plan                                    | Context disambiguates. The display-only bold script `𝓟` is sometimes used for the plan to avoid clash. |
| `D`             | top-level directives                                       | A directive is either an `add-atom` or an `eval` (`!`-prefixed) directive.                        |
| `T, U, V`       | types                                                      | Types are themselves atoms (this is unusual and is a key MeTTa design choice).                    |
| `Γ`             | type context                                               | A space restricted to typing atoms.                                                               |
| `Σ`             | space (atomspace)                                          | The active atomspace; *not* a sigma-algebra in the probabilistic sense.                           |
| `θ, σ, ρ`       | bindings                                                   | Finite partial maps from variables to atoms, plus variable–variable equalities (a *union-find*).  |
| `Θ`             | bindings-set                                               | A multiset of `θ`s; bindings-sets arise from custom matchers and from merges.                     |
| `μ`             | module context                                             | Tracks the current module and pragmas; **runner-level**, not kernel-level (per spec-3.0.4).       |
| `C`             | configuration of the kernel interpreter                    | The kernel's state. See §3.7 below for shape.                                                     |
| `φ`             | stack frame                                                | One element of the kernel's plan stack.                                                           |
| `κ`             | continuation / return handler                              | The handler invoked when a `function`-frame returns.                                              |

**Habit to develop.** Whenever you see a metavariable in a
rule, mentally substitute its convention. A premise written
`Σ ⊢ a ⇒ T` should immediately decode as "in space `Σ`, atom
`a` synthesises type `T`". You will not pause for translation
once the conventions are second nature.

---

## 3.4 Inference-rule format (horizontal-bar SOS)

The spec uses **structural operational semantics** (Plotkin
1981) in the standard horizontal-bar inference-rule format:

```
       premise₁     premise₂     …     premiseₙ
      ────────────────────────────────────────── (RULE-NAME)  [side condition]
                       conclusion
```

- **Premises** above the bar. All must hold for the rule to
  fire.
- **Conclusion** below the bar. The judgment that holds when
  the premises do.
- **Rule name** in parentheses to the right. Names are unique
  across the spec and are used in proofs, the Rocq
  mechanization, conformance test references, and discussion.
  Convention: `SMALL-CAPS-WITH-HYPHENS`.
- **Side conditions** in square brackets after the rule name.
  Auxiliary statements that must hold but that are not
  themselves judgments (e.g., `[s ≠ s']`).

### 3.4.1 Worked example: `M-SYM-SYM-EQ`

From `spec/04-matching.md §4.3.1`:

```
   ───────────────────────────────────────────  (M-SYM-SYM-EQ)
         Symbol(s) ≈ Symbol(s') ⊣ empty
              [s = s' as strings]
```

Read left-to-right, top-to-bottom:

1. The **bar** has nothing above it: no premises.
2. The **conclusion** is `Symbol(s) ≈ Symbol(s') ⊣ empty`,
   a matching judgment. It claims that the symbol atom
   `Symbol(s)` matches the symbol atom `Symbol(s')` with
   empty bindings.
3. The **rule name** is `M-SYM-SYM-EQ`: "matching of symbol
   against symbol, equality case".
4. The **side condition** is `[s = s' as strings]`: the
   conclusion only fires when the underlying string names of
   the two symbols are equal.

In English: "two symbols match (with empty bindings) when their
names are equal as strings".

### 3.4.2 Worked example: `M-EXPR-EXPR`

From `spec/04-matching.md §4.3.1`:

```
            n = arity(e₁) = arity(e₂)
            ∀i ∈ {1..n}.   eᵢ⁽¹⁾ ≈ eᵢ⁽²⁾ ⊣ θᵢ
            θ_result ∈ θ₁ ⊕ θ₂ ⊕ … ⊕ θₙ
   ──────────────────────────────────────────────────  (M-EXPR-EXPR)
            Expression(e₁) ≈ Expression(e₂) ⊣ θ_result
```

Three premises:

1. `n = arity(e₁) = arity(e₂)` — both expressions have the
   same arity (else `M-EXPR-EXPR-LEN-DIFF` applies, see below).
2. `∀i ∈ {1..n}. eᵢ⁽¹⁾ ≈ eᵢ⁽²⁾ ⊣ θᵢ` — every component pair
   matches with some bindings `θᵢ`.
3. `θ_result ∈ θ₁ ⊕ θ₂ ⊕ … ⊕ θₙ` — the result is some
   bindings produced by merging all the component bindings.
   The `∈` is essential: `⊕` is **multiset-valued** (it can
   produce more than one merged result), so `θ_result` is *any*
   element of the merge-result.

The conclusion: `Expression(e₁) ≈ Expression(e₂) ⊣ θ_result`.

**Why the multi-valued merge?** Custom matchers (§4.3.3) can
make `θᵢ` itself a multiset, so `⊕` cannot collapse to a
single value without losing the alternatives. The
multi-valued merge is the entire reason matching produces a
*BindingsSet* rather than a single `θ`.

### 3.4.3 Failure rules — the `[failure]` annotation

Some rules denote the **absence** of a derivation. The
convention (`spec/00-preamble.md §0.5.3`) is to mark such rules
with `[failure]` immediately after the rule name. Example:

```
              s ≠ s' (as strings)
   ───────────────────────────────────────────  (M-SYM-SYM-NEQ) [failure]
      no θ exists such that Symbol(s) ≈ Symbol(s') ⊣ θ
```

A failure rule states that no such derivation exists; it does
*not* introduce a new constructor for the matching judgment.
In a Rocq mechanization, failure rules correspond to "no
constructor of `match_atoms` applies" — that is, to
*negation-as-absence*.

The annotation is a reader aid; it is informative, not
normative. It tells the reader "do not expect to derive this
judgment".

---

## 3.5 Judgment shapes

The spec uses a small set of judgment shapes with fixed
syntax, listed in `spec/00-preamble.md §0.5.3`:

| Judgment           | Meaning                                                                | Defined in (spec) |
|--------------------|------------------------------------------------------------------------|-------------------|
| `a ≈ b ⊣ θ`        | atom `a` matches atom `b`, producing bindings `θ`                      | §04               |
| `a ≡α b`           | atom `a` is α-equivalent to atom `b`                                   | §03.12, §04.8.2   |
| `θ₁ ⊕ θ₂ ⇒ Θ`      | merging `θ₁` with `θ₂` yields BindingsSet `Θ`                          | §04.4.3           |
| `θ ∈ (θ₁ ⊕ θ₂)`    | `θ` is some element of the merge-result                                | §04.3, §04.4.3    |
| `Σ ⊢ a ⇒ T`        | in space `Σ`, atom `a` synthesises type `T`                            | §08               |
| `Σ ⊢ a ⇐ T`        | in space `Σ`, atom `a` checks against type `T`                         | §08               |
| `Σ ⊢ T₁ <: T₂`     | `T₁` is a subtype of `T₂`                                              | §08.5             |
| `Σ ⊢ T₁ ≈ᵀ T₂ ⊣ θ` | type-matching with bindings                                            | §08               |
| `C → C'`           | one-step kernel transition                                             | §06               |
| `C ⇒* F`           | multi-step kernel transition reaching final config with finished `F`   | §06               |
| `r₁ ≈_obs r₂`      | runs `r₁` and `r₂` are observationally equivalent                      | §19               |

**Practical observation.** Each judgment has a *fixed* shape.
If a rule premise mentions `Σ ⊢ a ⇒ T`, you know — without
re-reading §08 — that what is being claimed is "in space Σ,
atom a synthesises type T". The shape is enough to disambiguate;
the section reference provides the formal definition.

### 3.5.1 Bindings-merge premise associativity

`spec/00-preamble.md §0.5.3` adds an important pragma about the
n-ary merge: when a premise of the form

```
θ_result ∈ θ₁ ⊕ θ₂ ⊕ … ⊕ θₙ
```

appears, the fold is **left-associative**:

```
θ_result ∈ (((θ₁ ⊕ θ₂) ⊕ θ₃) ⊕ … ⊕ θₙ)
```

Implementations MAY use any algorithm whose final BindingsSet
is multiset-equal to the left-associative fold. The spec
constrains the *result*, not the *order of evaluation*.

---

## 3.6 Set, list, and multiset notation

The bracket conventions (`spec/00-preamble.md §0.5.4`) are:

| Notation          | Means                                                       |
|-------------------|-------------------------------------------------------------|
| `{ e₁, …, eₙ }`   | a set (no order, no multiplicity)                           |
| `⟨ e₁, …, eₙ ⟩`   | an ordered tuple or sequence                                |
| `⟦ e₁, …, eₙ ⟧`   | a multiset / bag (no order, multiplicity matters)           |
| `ε`               | empty (set / sequence / multiset depending on context)      |
| `a :: 𝓛`          | cons of `a` onto list `𝓛`                                  |
| `𝓛 ++ 𝓛'`         | concatenation                                               |
| `a ∈ S`, `a ∉ S`  | membership / non-membership                                 |
| `fv(a)`           | the set of free variable atoms in atom `a`                  |
| `a[b/x]`          | capture-avoiding substitution of `b` for `x` in `a`         |
| `θ · a`           | application of bindings `θ` to atom `a`                     |
| `dom(θ)`          | domain of `θ` (the variables it mentions)                   |

**Multiset bracket pitfall.** The brackets `⟦ ⟧` are
visually similar to `[ ]` and `⟨ ⟩` but mean *multiset*. A
common reader error is to interpret `⟦ θ₁, θ₂ ⟧` as an
*ordered list* of bindings — but the spec specifically uses
multiset semantics for matching results, BindingsSets, and
finished-list comparison.

---

## 3.7 Configuration shapes

The kernel's runtime state is denoted by a fixed-shape tuple.
The shape is defined in `spec/06-kernel-semantics.md §6.1` and
mentioned in `spec/00-preamble.md §0.5.5`:

```
C  ≡  ⟨P, F, Σ⟩
```

(spec-3.0.4 dropped the module-context `μ` from kernel
configurations and moved it to the runner level. Older drafts
showed the kernel config as a 4-tuple `⟨P, F, Σ, μ⟩`; current
spec uses the 3-tuple shown above.)

- `P` is the **plan**: an LIFO sequence of `(stack, bindings)`
  pairs, processed front-first.
- `F` is the **finished list**: the sequence of atoms produced
  by reductions that have completed.
- `Σ` is the active **atomspace**.

A **stack frame** has its own bracket form:

```
φ  ≡  ⟦atom | bindings | handler⟧
```

(`spec/00-preamble.md §0.5.5`). The frame contains an atom
under evaluation, the bindings active for it, and a handler
that decides what to do when the frame's atom reduces.

The **top-level interpreter configuration** (used by §07's
`metta()` SOS) is a 5-tuple:

```
top_config  ≡  ⟨a, T, Σ, μ, R⟩
```

- `a` — input atom under evaluation.
- `T` — expected type.
- `Σ` — space.
- `μ` — module context (runner-level state).
- `R` — result accumulator.

(See `spec/07-interpreter.md §7.1` for the full definition.)

---

## 3.8 Cross-reference grammar

The spec uses several styles of cross-reference. Recognising
each at sight saves time:

| Form                                | Meaning                                                                  |
|-------------------------------------|--------------------------------------------------------------------------|
| `§NN`                               | numbered chapter (e.g. `§04` is `spec/04-matching.md`)                   |
| `§NN.M`                             | subsection                                                               |
| `§NN.M.K`                           | sub-subsection                                                           |
| `(§19)`                             | parenthetical pointer; same as the bare `§19`                            |
| `Appendix X`                        | one of the lettered appendices (A–H)                                     |
| `T0N-topic/NNN-test-name`           | conformance test reference (e.g. `T03-matching/032-occurs-check.metta`)  |
| `<rule-name>`                       | inference-rule reference (e.g. `M-SYM-SYM-EQ`)                           |
| absolute path + line range          | reference into HE source code; *informative* only                        |

Within this docs subtree, additional conventions:

| Form                                | Meaning                                                                  |
|-------------------------------------|--------------------------------------------------------------------------|
| `(spec §X.Y)`                       | cross-reference into normative spec, made explicit                       |
| `mechanization/<File>.v:<line>`     | Rocq line anchor                                                         |
| `[text]<paren>file.md<paren>`       | markdown link, sibling-file relative (replace `<paren>` with `(` and `)`)|

---

## 3.9 Pseudocode conventions

`spec/00-preamble.md §0.5.6` admits two pseudocode styles:
Rust-like and Python-like. The choice is made for readability
on a per-fragment basis. Pseudocode is **informative by
default**, *with one exception*: pseudocode inside §11–§16
per-op semantics is **normative**, and serves as the
algorithmic specification for grounded operations.

Practical implication: when reading §11 (control-flow stdlib),
treat pseudocode bodies as you would treat inference rules — as
binding statements about implementation behaviour. Elsewhere
(e.g. illustrative code in `spec/19-bisimilarity.md`), treat
pseudocode as illustrative.

---

## 3.10 The `★` density marker

A `★` in a section title means the section is **dense**. The
spec uses it sparingly to flag chapters that are load-bearing
(other chapters depend on them) or unusually formal. The
following sections carry the `★` marker:

- §04 Matching (deep formal core)
- §06 Kernel SOS (the actual semantics)
- §07 Top-level interpreter (binds §06 + §08)
- §19 Bisimilarity (the conformance criterion)

Practical implication: budget extra reading time for `★`
sections. They are not skip-able for the relevant audiences.

---

## 3.11 Per-operation template (for §11–§16)

Each stdlib operation in §11–§16 follows the fixed template
defined in `spec/00-preamble.md §0.11`. The template fields
are:

```
Operation name
  Signature.        (-> ArgT₁ … ArgTₙ ResultT)
  Arity.            n
  Meta-type.        Pure | Stateful | Non-deterministic | Partial
  Evaluation order. Applicative | Normal | Mixed
  Kernel elaboration.
                    (verbatim stdlib.metta if MeTTa-defined,
                     else algorithmic pseudocode if Rust-grounded)
  Semantics rule(s).
                    (formal SOS rules for grounded ops, or pointer
                     into kernel rules for MeTTa-defined ops)
  Non-determinism.  (which multiset of outputs per input class)
  Side effects.     (list, or "None")
  Errors.           (list every Error atom pattern; cross-ref Appendix C)
  Example.          (Normative example: input → output, side effects)
  Conformance tests. T0N-topic/NNN-test-name, …
  Source reference. /abs/path/to/he/source.rs §function_name (informative)
```

The worked example
[`examples/reading-a-stdlib-op.md`](examples/reading-a-stdlib-op.md)
walks through one operation in this template top-to-bottom.

---

## 3.12 How spec conventions differ from textbook PL

A side-bar for readers coming from mainstream PL textbooks
(Pierce *Types and Programming Languages*, Mitchell
*Foundations for Programming Languages*, Winskel *The Formal
Semantics of Programming Languages*).

- **Multiset judgment results.** Standard SOS judgments are
  *deterministic*: `Γ ⊢ e ⇒ T` either holds for one `T` or
  none. MeTTa matching is multivalued: `a ≈ b ⊣ θ` admits
  multiple `θ`s when custom matchers produce alternatives.
  This is captured by the convention that `θ` ranges over a
  *BindingsSet* (multiset). See §04.5.
- **Atoms-as-types.** `T` ranges over types, and types are
  themselves atoms. So `Σ ⊢ a ⇒ T` has `T : atom`, unlike PL
  textbooks where types are a separate syntactic category.
- **Plans, not stacks.** Other interpreters describe their
  inner loop as a stack of expressions; MeTTa's kernel is
  documented in terms of a **plan** — a LIFO sequence of
  `(stack, bindings)` pairs. Practical effect: the
  outer-most LIFO scheduling is part of the spec, not an
  implementation detail.
- **`⊣` versus `⊢`.** The spec uses `⊣` (left tack, U+22A3)
  for matching (`a ≈ b ⊣ θ`) and `⊢` (right tack, U+22A2) for
  typing (`Σ ⊢ a ⇒ T`). Some textbooks use `⊢` for both;
  here, the two are deliberately distinct.

These are the most common adjustments readers make when
arriving from elsewhere.

---

## 3.13 What to read next

- **You want to know what each chapter contains.** Go to
  [`04-chapter-map-01-21.md`](04-chapter-map-01-21.md).

- **You want to know what each appendix contains.** Go to
  [`05-appendix-map-A-H.md`](05-appendix-map-A-H.md).

- **You want a worked walkthrough of one inference rule.** Go
  to [`examples/tracing-a-kernel-rule.md`](examples/tracing-a-kernel-rule.md).

- **You want a worked walkthrough of one judgment.** Go to
  [`examples/walking-a-judgment.md`](examples/walking-a-judgment.md).
