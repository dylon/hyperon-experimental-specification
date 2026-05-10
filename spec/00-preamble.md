# §00 — Preamble

**Spec version:** MeTTa-spec-3.0 (released 2026-04-26).
**Reference implementation:** hyperon-experimental at commit `3f76dc46`
(MeTTa HE release `0.2.10`).

## 0.1 Scope and audience [I]

This document specifies the MeTTa programming language as implemented by the
hyperon-experimental reference implementation ("MeTTa HE"), pinned at commit
`3f76dc46` corresponding to MeTTa HE release `0.2.10`.

The three intended audiences are language theorists (for whom the kernel SOS
and bidirectional typing judgments are the primary content), bisimilarity-
checker implementors (for whom §06 kernel semantics, §19 observational
equivalence, and §20 conformance are central), and MeTTa-implementation
engineers (for whom the stdlib catalogue §11–§16 and the FFI contract §18 are
central).

## 0.2 Normative vs informative [N]

Each paragraph, figure, rule, and table in this document carries an implicit
or explicit label:

- **[N] Normative** — a conforming implementation must exhibit the specified
  behaviour.
- **[I] Informative** — provided for understanding, rationale, historical
  context, or cross-reference. Not binding on implementations.

Unlabelled text in **semantic content sections** (§01–§21, Appendix A–C) is
normative by default; unlabelled text in **rationale/appendix sections**
(Appendix D, E, F, G) is informative by default.

Examples, unless explicitly labelled "Normative example", are informative.

## 0.3 Conformance classes [N]

Three profiles are defined.

- **Kernel.** An implementation that supports the complete parser,
  atom model, matching, spaces, kernel semantics, type system, runner, and
  module system. Required sections: §01–§10, Appendix A, B, C. Required
  conformance tests: T01–T04.

- **Core.** Kernel plus the complete standard library (§11–§16).
  Required conformance tests: Kernel's + T05, T06.

- **Full.** Core plus builtin modules (§17), foreign-atom FFI (§18),
  bisimilarity-conformance reporting (§19, §20). Required conformance
  tests: Core's + T07, and all builtin-module tests applicable to the
  implementation's host environment.

An implementation MUST declare its profile. It SHALL NOT claim conformance to
a profile it does not fully support.

**Concurrency sub-profile.** Orthogonal to Kernel/Core/Full, an
implementation declares a concurrency sub-profile per §21.2: **ST**
(single-threaded, default), **MT-Shared** (concurrent threads with
shared spaces under per-space linearization), **MT-Snapshot**
(MT-Shared with conjunctive-query atomicity per §21.4 MT-SNAPSHOT
rule), or **MT-Partitioned** (concurrent threads with
one-thread-owns-one-space discipline). ST-only implementations
satisfy §21 trivially and need not implement the §21.13 primitives
or pass `T08-concurrency` tests.

**Feature gates (distinct from sub-profiles).** Some Full-profile
operations are gated on **optional features** that an implementation
MAY or MAY NOT provide. Feature gates are orthogonal to both the
profile (Kernel/Core/Full) and the concurrency sub-profile
(ST/MT-*). The currently-defined feature gates are:

- **`das`** — Distributed Atom Space module (§17.4). Provides
  `new-das!`, `das-barrier!` (§21.13.5), and related ops. Requires
  MT-Shared or stronger sub-profile to provide non-trivial
  `das-barrier!` semantics.
- **`fileio`** — File I/O module (§17.2). Available on hosts with
  filesystem access.
- **`random`** — RNG module (§17.1). Generally always available.
- **`json`** — JSON encode/decode module (§17.3). Generally always
  available.

Feature gates are declared in the conformance manifest's `features:`
block (§20.4 extension). Conformance tests targeting a gated feature
are skipped on implementations that omit it. "Sub-profile DAS" or
similar phrasing in earlier prose drafts SHOULD be read as the
conjunction of (sub-profile MT-Shared or stronger) AND (feature
gate `das` enabled).

## 0.4 Versioning [N]

- The spec version is independent of any MeTTa HE version.
- The spec is **pinned** to a specific HE commit; breaking changes to HE after
  that commit do not automatically change the spec.
- Semantic versioning applies: `MAJOR.MINOR.PATCH`.
  - `MAJOR` bump: any change that could cause a previously-conforming
    implementation to no longer conform.
  - `MINOR` bump: strictly additive changes (new stdlib op specs, new tests,
    new profiles).
  - `PATCH` bump: clarifications, typo fixes, notation adjustments that do
    not change the set of conforming implementations.

## 0.5 Notation conventions

### 0.5.1 Metavariables [N]

The following metavariable conventions are used throughout the document
unless explicitly overridden locally:

| Metavariable    | Ranges over                                                                 |
|-----------------|-----------------------------------------------------------------------------|
| `a, b, c, t, u` | atoms                                                                       |
| `s, s₁, s₂`     | symbol atoms                                                                |
| `x, y, z`       | variable atoms                                                              |
| `e`             | expression atoms                                                            |
| `g`             | grounded atoms                                                              |
| `P`             | programs (sequences of top-level directives)                                |
| `D`             | top-level directives                                                        |
| `T, U, V`       | types (which are themselves atoms)                                          |
| `Γ`             | type context (a space restricted to typing atoms)                           |
| `Σ`             | space (atomspace), a.k.a. "Σ-environment" of the running program            |
| `θ, σ, ρ`       | bindings (finite partial maps from variables to atoms + var-var equalities) |
| `Θ`             | bindings-set (multiset of bindings)                                         |
| `P` (config)    | plan: LIFO sequence of (Stack, Bindings) pairs                              |
| `F` (config)    | finished list: sequence of finished atoms                                   |
| `μ`             | module context (current module, pragmas)                                    |
| `C`             | configuration: `⟨P, F, Σ, μ⟩`                                               |
| `φ`             | stack frames                                                                |
| `κ`             | continuation / return handler                                               |

The variable atom metavariables (`x, y, z`) are distinct from the SOS
configuration's plan metavariable `P`; context disambiguates. Where ambiguity
is possible, the plan metavariable is written `𝓟` (display-only notation).

### 0.5.2 Inference rules [N]

Inference rules take the standard horizontal-bar form:

```
       premise₁     premise₂     …     premiseₙ
      ────────────────────────────────────────── (RULE-NAME)  [side condition]
                       conclusion
```

All rules are named in `SMALL-CAPS-WITH-HYPHENS`. Rule names are unique across
the entire spec and are used in proofs, Rocq mechanisations, and conformance
test references.

### 0.5.3 Judgments [N]

Judgments have fixed shapes. The main judgments of this spec are:

| Judgment           | Meaning                                                                   | Defined in     |
|--------------------|---------------------------------------------------------------------------|----------------|
| `a ≈ b ⊣ θ`        | Atom `a` matches atom `b`, producing bindings `θ`                         | §04            |
| `a ≡α b`           | Atom `a` is α-equivalent to atom `b`                                      | §04.8.2        |
| `θ₁ ⊕ θ₂ ⇒ Θ`      | Merging `θ₁` with `θ₂` yields bindings-set `Θ`                            | §04.4.3        |
| `θ ∈ (θ₁ ⊕ θ₂)`    | `θ` is some element of the merge-result BindingsSet (used as a premise)   | §04.3, §04.4.3 |
| `Σ ⊢ a ⇒ T`        | In space `Σ`, atom `a` synthesizes type `T`                               | §08            |
| `Σ ⊢ a ⇐ T`        | In space `Σ`, atom `a` checks against type `T`                            | §08            |
| `Σ ⊢ T₁ <: T₂`     | Subtype relation                                                          | §08            |
| `Σ ⊢ T₁ ≈ᵀ T₂ ⊣ θ` | Type-matching judgment                                                    | §08            |
| `C → C'`           | One-step kernel transition                                                | §06            |
| `C ⇒* F`           | Multi-step transition reaching final configuration with finished list `F` | §06            |

**Failure-rule convention [N].** A rule whose conclusion denotes the
*absence* of a derivation (e.g., M-SYM-SYM-NEQ, M-EXPR-EXPR-LEN-DIFF)
is marked with the `[failure]` annotation immediately after the rule
name. Such rules are proof-system stubs: in a mechanization, they
correspond to negation-as-absence (no constructor of the inductive
judgment applies) rather than to a distinct constructor. The
`[failure]` annotation is a reader aid and does not by itself add
proof content.

**Merge premise associativity [N].** Where a premise of the form
`θ_result ∈ θ₁ ⊕ θ₂ ⊕ … ⊕ θₙ` appears, the fold is **left-
associative**: the set is computed as `(((θ₁ ⊕ θ₂) ⊕ θ₃) ⊕ … ⊕ θₙ)`,
inheriting the cardinality of the intermediate splits (§4.4.3).
Implementations MAY use any algorithm whose final BindingsSet is
equal as a multi-set modulo α to the left-associative fold's output.

### 0.5.4 Set and list notation [N]

- `{ e₁, …, eₙ }` — a set.
- `⟨ e₁, …, eₙ ⟩` — an ordered tuple or sequence.
- `⟦ e₁, …, eₙ ⟧` — a multiset (a.k.a. bag).
- `ε` — the empty sequence / empty multiset / empty set (context-dependent).
- `a :: 𝓛` — cons of `a` onto list `𝓛`.
- `𝓛 ++ 𝓛'` — concatenation of lists / multisets.
- `a ∈ S`, `a ∉ S` — membership.
- `fv(a)` — the set of free variable atoms occurring in atom `a`.
- `a[b/x]` — capture-avoiding substitution of `b` for `x` in `a`.
- `θ · a` — application of bindings `θ` to atom `a` (yields `a` with all
  variables resolved against `θ`).
- `dom(θ)` — domain of `θ` (the variables it mentions).

### 0.5.5 Special-purpose notation [N]

- `⟨P, F, Σ, μ⟩` — a configuration of the kernel interpreter.
- `⟦atom | bindings | handler⟧` — a stack frame (§06.3).
- `★` in a section title — indicates a core section (particularly dense or
  load-bearing). Informative decoration.

### 0.5.6 Pseudocode [N]

Pseudocode fragments appear in `monospace block` style and use Rust-like
syntax where it aids readability, or Python-like syntax where brevity matters.
Pseudocode is **informative** unless the enclosing section explicitly declares
otherwise: pseudocode inside §11–§16 per-op semantics **is normative**, and
serves as the algorithmic specification alongside any inference rules.

## 0.6 Relationship to prior documents [I]

Two prior documents exist inside MeTTa HE:

- `hyperon-experimental/docs/metta.md` — Python-like pseudocode specification
  of the top-level evaluator and matching algorithm.
- `hyperon-experimental/docs/minimal-metta.md` — prose description of the 13
  kernel instructions and sketched semantics.

This document supersedes both. It preserves the names, general intent, and
examples, but replaces informal prose with formal inference rules and adds
exhaustive stdlib coverage, a bisimilarity criterion, and a conformance suite.

Where this document disagrees with HE behaviour, the disagreement is noted in
Appendix E, §E.9 "Known discrepancies". Such discrepancies are listed as
(i) spec bug (should be fixed here) or (ii) HE bug (should be fixed upstream);
reference and reasoning are provided.

## 0.7 Relationship to MOPS [I]

The Meta-MeTTa operational semantics (MOPS) of Meredith, Goertzel, Warrell,
and Vandervorst is the theoretical foundation from which the HE implementation
derives. This spec is not a formalisation of MOPS; it is a formalisation of HE.
Where MOPS and HE differ, this spec tracks HE. Known differences:

- MOPS uses `Query`, `Chain`, `Transform` as primitive. HE uses `eval`,
  `chain`, `unify` and additional instructions `function`, `return`,
  `cons-atom`, `decons-atom`, `collapse-bind`, `superpose-bind`.
- MOPS is call-by-name in essence; HE's `eval` leaves evaluation-order choice
  explicit via `chain`. Default for non-grounded expressions is normal order
  at the kernel and applicative at the top-level interpreter `metta()`.
- `cons-atom`/`decons-atom` enable deterministic data manipulation without
  pattern matching; MOPS has no direct analogue.

## 0.8 Reading order of normative sections [I]

Normative sections should be read in the order they are numbered (§01 → §21).
Appendix A (BNF grammar) is a normative condensation of §01 and §02; Appendix
B (reserved symbols) is a normative catalogue of symbols introduced across
§06–§16 and §21; Appendix C (error taxonomy) is a normative catalogue of all
`Error` atom patterns.

Appendices D (metamathematics) and E (source map) are informative. Appendix F
(glossary) is an informative cross-reference aid. Appendix G (denotational
semantics) is an informative parallel formulation of the §06 kernel
semantics; see §D.7 for mechanisation notes.

## 0.9 Character encoding of the spec itself [N]

All spec files are UTF-8. Mathematical notation uses Unicode characters listed
in the Rocq standard library (`≈ ⊣ ⊢ ⟨ ⟩ ⟦ ⟧ Σ Γ θ σ ρ μ κ φ ★ ⇒ → ∈ ∉ ⊕ ∅`).
Any other non-ASCII character is display-only and is defined in Appendix F.

## 0.10 Document conventions summary [I]

- Sections numbered `§NN` with zero-padded double-digit ids.
- Appendices lettered `A`–`G`.
- Rule names in `SMALL-CAPS-WITH-HYPHENS`.
- Conformance tests referenced as `T0N-topic/NNN-test-name`.
- Cross-references to HE source: absolute path + line range, in tables
  labelled "Source reference". Always informative.
- Per-operation specs in §11–§16 use a fixed template described in §0.11.

## 0.11 Per-operation template [N]

Every stdlib operation in §11–§16 is specified using this template:

```
### Operation name  (e.g. `+` or `cons-atom`)

**Signature.** (-> ArgType₁ ArgType₂ … ArgTypeₙ ResultType)
**Arity.** n
**Meta-type classification.** Pure | Stateful | Non-deterministic | Partial
**Evaluation order.** Applicative | Normal | Mixed
**Kernel elaboration.**
   (if the op is defined as MeTTa in stdlib.metta, quote it verbatim;
    if the op is grounded in Rust, give an algorithmic pseudocode.)
**Semantics rule(s).**
   (formal SOS rules for grounded ops, or reference to kernel rules for
    MeTTa-defined ops.)
**Non-determinism.**
   (What multi-set of outputs is produced for each input class?
    If deterministic, state so.)
**Side effects.** (List. If none: "None".)
**Errors.** (List every Error atom pattern this op may produce; cross-reference Appendix C.)
**Example.** (Normative example: input → output, side effects.)
**Conformance tests.** Tnn-topic/nnn-test-name, …
**Source reference.** /abs/path/to/he/source.rs §function_name (informative).
```

Any operation whose template entries are missing from §11–§16 is considered
**unspecified**, and conformance test harnesses MUST treat differences
between implementations for unspecified operations as non-conforming only if
the operation's name is listed in Appendix B (reserved symbols).
