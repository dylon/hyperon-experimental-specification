# 01 — Introduction

This documentation explains how to use the Rocq mechanization at
`metta-specification/mechanization/` to prove that an alternative
MeTTa implementation behaves the same as the reference
hyperon-experimental (HE) implementation. The proof artefact you
produce is a **bisimulation** (Park 1981) between your
implementation's reduction relation and HE's reduction relation,
together with four discharge obligations (R.1–R.4). On completion,
you have a Coq theorem of the form

```
∀ programs P,  observe(I, P)  ≡_obs  observe(HE, P)
```

— a mechanically-checkable correctness theorem stating that for
every MeTTa program, your implementation `I` produces the same
**observable** behaviour as HE, modulo the equivalences specified
in `(§19)` (multi-set equality on results, α-equivalence on atoms,
ordered side-effect streams under sub-profile ST).

## Who this is for

You are reading this if you are:

- An **implementation vendor** building a MeTTa runtime (compiler,
  interpreter, or hybrid). You want a public, mechanically-checked
  claim that your runtime is observably-equivalent to HE so that
  programs written for HE run identically on yours. Examples of
  such projects: MeTTaTron (compiles MeTTa to Rholang), MeTTaIL
  (interpretive), and any future implementation. **The
  documentation is generic — none of the examples below are
  specific to a particular alternative implementation.**
- A **specification reviewer** who wants to understand how the
  Rocq mechanization relates to the spec text and what guarantees
  it provides.
- A **researcher** studying MeTTa's formal semantics. The
  mechanization makes the spec's small-step SOS, type system, and
  observational equivalence machine-checkable.

## What the bisim proof guarantees

A successful bisim proof produces, in your Coq development, a
theorem whose dependencies (verifiable via the `Print Assumptions`
vernacular) consist of exactly:

1. **Five FFI contract axioms** (`eq_gnd_refl`, `eq_gnd_sym`,
   `eq_gnd_trans`, `eq_gnd_congruent`, `gv_match_eq_compat`)
   characterising your host language's grounded-value type and
   custom matchers. (See `axiom-catalog.md` and
   `07-ffi-axioms-discharge.md`.)
2. **Seven HE-side meta-theorems** (`local_confluence`,
   `newman_lemma`, `plan_order_independence`, `type_preservation`,
   `type_progress`, `adequacy_op_den`, `tm_encoding_correct`)
   that describe HE's reference behaviour. **You do not have to
   re-prove these** — they are properties of HE that your bisim
   proof inherits. (See `axiom-catalog.md`.)
3. **Host-provided Parameters** (the abstract type
   `grounded_value` and the abstract functions `gv_type`, `gv_eq`,
   `gv_match`, `gv_has_custom_match`, `execute`, and `native_fn`)
   for which you provide concrete definitions in your host
   language.

Anything else (e.g. inadvertent Coq axioms slipped in via tactics
that elaborate to `axiom_*` proofs, classical-logic axioms, or
`Admitted.` lemmas) appears in the `Print Assumptions` output as a
red flag and indicates a defect in your bisim proof.

The proof says exactly:

> Under the assumption that your host language's grounded-value
> type satisfies the five FFI contracts and that the kernel-level
> meta-theorems hold for HE (each of which has a published proof
> cited in `axiom-catalog.md`), your implementation produces the
> same observable behaviour as HE for every MeTTa program.

What it does NOT say (and these limitations are made explicit in
`08-edge-cases.md`):

- The proof does not establish performance equivalence. One
  implementation can be exponentially slower than the other and
  still bisimulate.
- The proof does not establish behavioural equivalence under
  sub-profile MT (multi-threaded), which is currently aspirational
  in the spec `(§21)` and not mechanised.
- The proof does not certify the correctness of your host
  language's grounded-value implementation; that is what the FFI
  axioms factor out as host-side proof obligations.

## What you need before starting

You need familiarity with:

- **Coq / Rocq.** The mechanization is in Coq 9.1.0 (Rocq 9.1.0).
  Tutorial entry points are linked from the Coq Reference Manual
  (see `citations.md`). You do not need to be an expert; the
  worked example is structured to be readable case-by-case.
- **Small-step structural operational semantics.** See
  Plotkin 1981 (DAIMI FN-19, reprinted as JLAP 60–61 2004; DOI
  [`10.1016/j.jlap.2004.05.001`](https://doi.org/10.1016/j.jlap.2004.05.001)).
  `02-theoretical-foundations.md` provides a refresher in MeTTa
  notation.
- **The MeTTa specification** at the prose level — at minimum
  `(§04 matching)`, `(§06 kernel)`, `(§07 interpreter)`, and
  `(§19 bisimilarity)`. You need not read every chapter; the
  bisim proof only depends on what your implementation actually
  does.
- **Your implementation's reduction relation** in some
  pseudocode-readable form. You will translate it into a Coq
  inductive `step_I : config → config → Prop`. If your runtime
  compiles to another language (e.g. an intermediate language),
  you have an architectural choice between modelling the reduction
  at the MeTTa level (cheaper) or at the target level (stronger
  guarantee). See `06-bisim-proof-recipe.md` for that choice.

You do **not** need:

- Rocq tactic-language expertise. The substantive proof is
  case-by-case, not heavy automation; the worked example shows the
  idiom you'll use.
- A pre-built CI pipeline. The mechanization builds with `make`;
  your additions follow the same build system.
- Bisimulation-theory expertise. This documentation provides
  enough theory to do the work; pointers in
  `02-theoretical-foundations.md` go to standard references for
  deeper reading (Park 1981, Milner 1989, Sangiorgi 2011).

## Recommended reading order

For maximum efficiency, read these documents in order:

```
   01-introduction.md          ◄── you are here
        │
        ▼
   02-theoretical-foundations.md  ◄── if you need bisimulation theory
        │                            (skip if you already know it)
        ▼
   03-mechanization-tour.md       ◄── what's in `mechanization/` and
        │                            why each artefact exists
        ▼
   04-r1-r4-framework.md          ◄── the formal proof obligations
        │
        ▼
   05-worked-example.md           ◄── walk-through of BISIM-MINI
        │                            (the template)
        ▼
   06-bisim-proof-recipe.md       ◄── how to adapt the template to
        │                            your implementation
        ▼
   07-ffi-axioms-discharge.md     ◄── how to satisfy the 5 FFI
        │                            contracts in your host
        ▼
   08-edge-cases.md               ◄── side effects, concurrency,
        │                            partial conformance
        ▼
   09-verification-and-release.md ◄── make, Print Assumptions,
                                      release-grade claim
```

Reference materials (consult as needed, not in order):

- `glossary.md` — verification-specific terms.
- `citations.md` — full bibliography with DOIs / ISBNs.
- `axiom-catalog.md` — the 12 cited axioms in detail.
- `diagrams/` — ASCII / Unicode diagrams of architecture, R.1–R.4
  flow, and proof structure.

## What lies behind the scenes

The MeTTa specification (`spec/`) defines the language at three
levels:

1. **Syntax** (`(§01)` lexical, `(§02)` syntax) — how a MeTTa
   source program is parsed.
2. **Semantics** (`(§04)` matching, `(§05)` spaces, `(§06)`
   kernel, `(§07)` interpreter, `(§08)` types, `(§09)` modules,
   `(§18)` FFI) — what each parsed program means.
3. **Observational equivalence** (`(§19)`) — when two
   implementations are observably the same.

The Rocq mechanization (`mechanization/`) renders levels 2 and 3
in Coq's logical framework as inductive types, inductive relations
(`step`, `step_top`, `synthesize`, …), and theorems. Level 1 (the
parser) is not mechanised: bisimilarity is between *evaluators*,
not parsers, so the abstract atom syntax is the entry point.

Your implementation's bisim proof connects *your* evaluator to
*HE's* evaluator, both parametrised by the same FFI contracts
(level 2 abstractions). The proof itself is just R.1–R.4 plus
some plumbing — the substantial work is making sure your `step_I`
faithfully reflects what your runtime does.

## Next

Continue to `02-theoretical-foundations.md` if you would like a
brief refresher on bisimulation and structural operational
semantics. If you already know that material, you can skip
straight to `03-mechanization-tour.md`.
