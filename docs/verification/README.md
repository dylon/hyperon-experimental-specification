# MeTTa Verification — Using the Rocq Mechanization

This directory contains pedagogical documentation for using the
Rocq (Coq) mechanization at
`metta-specification/mechanization/` to prove bisimilarity
between an alternative MeTTa implementation and the reference
hyperon-experimental (HE) implementation.

The mechanization formalises the MeTTa specification's
small-step operational semantics, type system, and observational
equivalence in Coq's logical framework. Once an implementation
vendor produces a corresponding bisim proof in this framework,
the result is a *mechanically-checkable correctness theorem* of
the form

```
∀ programs P,  observe(I, P)  ≡_obs  observe(HE, P)
```

stating that, modulo the equivalences specified in `(§19)` of the
spec, the alternative implementation `I` produces the same
observable results as HE for every MeTTa program.

These documents walk a reader from theoretical foundations
through the worked example to a step-by-step recipe for adapting
the worked example to their own implementation. The
documentation is **generic**: examples treat the alternative
implementation abstractly rather than naming a specific runtime.

---

## Reading order

The documents are designed to be read sequentially. Follow this
order for a complete understanding:

| #  | Document                                                           | Purpose                                                                                                                                                    |
|----|--------------------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------|
| 01 | [`01-introduction.md`](01-introduction.md)                         | Purpose, scope, prerequisites, what the bisim proof guarantees.                                                                                            |
| 02 | [`02-theoretical-foundations.md`](02-theoretical-foundations.md)   | Bisimulation theory (Park 1981), structural operational semantics (Plotkin 1981), observational equivalence.                                               |
| 03 | [`03-mechanization-tour.md`](03-mechanization-tour.md)             | File-by-file walkthrough of the 16 `.v` files in `mechanization/`.                                                                                         |
| 04 | [`04-r1-r4-framework.md`](04-r1-r4-framework.md)                   | The four bisimulation proof obligations (R.1 initial agreement, R.2 step matching, R.3 observation compatibility, R.4 termination preservation), formally. |
| 05 | [`05-worked-example.md`](05-worked-example.md)                     | Walkthrough of `Examples/SmallSubLang.v`, the BISIM-MINI worked example.                                                                                   |
| 06 | [`06-bisim-proof-recipe.md`](06-bisim-proof-recipe.md)             | Five-phase recipe for adapting the worked example to a generic alternative implementation.                                                                 |
| 07 | [`07-ffi-axioms-discharge.md`](07-ffi-axioms-discharge.md)         | The 5 FFI axioms (host-side contracts) and how to discharge them.                                                                                          |
| 08 | [`08-edge-cases.md`](08-edge-cases.md)                             | Side-effect streams, concurrency, custom matchers, multi-result reductions, partial conformance, compilation correctness.                                  |
| 09 | [`09-verification-and-release.md`](09-verification-and-release.md) | Build pipeline (`make`, `make check-no-admit`, `Print Assumptions`) and how to position the proof as a public claim.                                       |

### Reference materials (consult as needed, not in order)

| Document                               | Purpose                                                                                                                   |
|----------------------------------------|---------------------------------------------------------------------------------------------------------------------------|
| [`glossary.md`](glossary.md)           | Verification-specific terms; cross-references to `spec/F-glossary.md` for shared terms.                                   |
| [`citations.md`](citations.md)         | Full bibliography with verified DOIs / ISBNs. Single source of truth for all bibliographic references.                    |
| [`axiom-catalog.md`](axiom-catalog.md) | The 12 cited axioms in detail: name, file, formal statement (Unicode), citation, downstream consumer, discharge guidance. |
| `diagrams/`                            | ASCII / Unicode diagrams: architecture, R.1–R.4 flow, proof structure.                                                    |

---

## At a glance

```
        Reader's path through the documents
        ───────────────────────────────────

      01 → 02 → 03 → 04 → 05 → 06 → 07 → 08 → 09
         intro  theory  tour  framework  walkthrough
                        ↓
                  recipe  ffi  edge   release
```

If you already know:

- **bisim theory** — skip 02, start at 03.
- **MeTTa's mechanization** — skip 03, start at 04.
- **the R.1–R.4 framework** — skip 04, start at 05.

Reference materials (glossary, citations, axiom-catalog,
diagrams) are linked from the body documents at the points where
they are first useful; you don't have to read them up front.

---

## Conventions

- **Notation.** Unicode math symbols (`≡α`, `→`, `⇒*`, `θ · a`,
  `⊕`, `⟨P, F, Σ⟩`, `∀`, `∃`, `⊢`).
- **Citations.** Inline parenthetical, e.g. `(Park 1981)` or
  `(§19.6)`. Full bibliographic details with DOIs / ISBNs are in
  `citations.md`.
- **Mechanization references.** `mechanization/<file>.v:<line>`
  for line-anchored excerpts.
- **SOS rules.** Horizontal-bar inference notation; rule name in
  parentheses to the right of the bar.
- **Diagrams.** ASCII / Unicode box-drawing characters; inline
  with text where they help. See the `diagrams/` directory for
  larger diagrams.

These conventions match the rest of the specification. See the
top-level `metta-specification/` for the full spec.

---

## Output of a successful bisim proof

If you follow the recipe and the proof builds clean, you have a
Coq theorem `bisim_<runtime>_HE` whose `Print Assumptions` output
reports only:

- The 5 FFI contract axioms (`eq_gnd_refl`, `eq_gnd_sym`,
  `eq_gnd_trans`, `eq_gnd_congruent`, `gv_match_eq_compat`),
  each with a verified citation in `citations.md`.
- The 7 HE-side meta-theorem axioms (`local_confluence`,
  `newman_lemma`, `plan_order_independence`,
  `type_preservation`, `type_progress`, `adequacy_op_den`,
  `tm_encoding_correct`), each with a verified citation —
  these are HE's reference-implementation properties, inherited
  via R.
- Host-provided Parameters (`grounded_value`, `gv_type`,
  `gv_eq`, `gv_match`, `gv_has_custom_match`, `execute`,
  `native_fn`, `grounded_value_eq_dec`).

Anything else in the dependency list is a defect.

The result is a *third-party-verifiable* correctness claim
against MeTTa HE: anyone can clone your runtime's repository, run
`make`, run `make check-no-admit`, run `Print Assumptions`, and
confirm your claim independently.

---

## What the bisim does NOT establish

Important non-claims (each elaborated in the linked sections):

- **Performance equivalence** (see `08-edge-cases.md` §8.5).
  Two implementations can both bisimulate HE while one is
  exponentially slower than the other.
- **Concurrency** (see `08-edge-cases.md` §8.2). Sub-profile MT
  (`(§21)`) is currently aspirational; the bisim covers
  sub-profile ST only.
- **Compilation correctness** (see `08-edge-cases.md` §8.7) —
  for runtimes that target another language, MeTTa-level bisim
  is separate from compile correctness. Both can be proven, but
  the latter is a follow-on artefact.
- **Total functional correctness** beyond the spec. The bisim
  guarantees observable behaviour matches HE; bugs in HE that
  agree across implementations remain bugs.

---

## Feedback and contributions

If you find errors in the documentation (broken cross-
references, stale line numbers in mechanization excerpts,
unclear explanations), please open an issue against
`metta-specification/`. The documentation is part of the spec
distribution and tracked alongside spec revisions.

If you complete a bisim proof for an alternative implementation,
consider contributing it back to `metta-specification/
mechanization/Examples/` (or document it in your runtime's
repository with a pointer here). Each such proof strengthens
the ecosystem's confidence in MeTTa's portability across
implementations.

---

## Quick links

- Spec: [`../../spec/`](../../spec/)
- Mechanization: [`../../mechanization/`](../../mechanization/)
- Verification harness: [`../../verification/`](../../verification/)
- Conformance tests: [`../../conformance/`](../../conformance/)
