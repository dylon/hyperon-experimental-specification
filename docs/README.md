# MeTTa Specification — Documentation

Welcome. This directory is the pedagogical companion to the
**MeTTa Language Specification**. It does not replace the
normative spec at `../spec/`; it explains how to **use** the
spec, run the **automated tests** that empirically check
implementations against it, and write the **formal proofs** that
mechanically check implementations against it.

---

## What is MeTTa, and what is this project?

**MeTTa** (Meta Type Talk) is a multi-paradigm programming
language designed for compositional symbolic reasoning over an
**atomspace** (a graph-shaped first-class data store). MeTTa is
the surface language for the **OpenCog Hyperon** cognitive
architecture and is implemented today by **MeTTa HE**
(*hyperon-experimental*), a Rust runtime maintained by the
Hyperon project.

The **MeTTa Language Specification** project at
`metta-specification/` contains four substantive artefacts:

| Artefact            | Role                                                                                                  | Status                  |
|---------------------|-------------------------------------------------------------------------------------------------------|-------------------------|
| `spec/`             | The normative language definition (formal SOS rules, prose, appendices). 28 markdown files.           | spec-3.0.4 (2026-04-27) |
| `mechanization/`    | Rocq (Coq 9.1.0) formalisation of the spec. 16 `.v` files. Used to prove implementation bisimilarity. | All proofs `Qed`.       |
| `conformance/`      | Test corpus organised T01–T08. 463 paired `.metta` + `.expected.yaml` files.                          | T01–T08 cover §01–§21.  |
| `verification/`     | Python + bash harness for running tests and validating spec/HE consistency.                           | Driven by `verify-all.sh`. |

The **reference implementation** that the spec is pinned to is
hyperon-experimental at commit `3f76dc46`, corresponding to the
`MeTTa HE 0.2.10` release. Wherever the spec uses **HE** without
qualification, this is the version meant.

---

## What is in `docs/`?

```
docs/
├── README.md            ← you are here
├── specification/       How to USE the spec.
├── verification/        How to PROVE bisimilarity in Rocq.
└── conformance/         How to RUN and AUTHOR the automated tests.
```

Each subtree has its own `README.md` with a reading order and
quick-start. The three subtrees are independently readable, but
they cross-reference each other where topics overlap (e.g. both
`conformance/` and `verification/` cite §19 *bisimilarity*; both
`specification/` and `conformance/` discuss profiles).

### `docs/specification/` — for reading and using the spec

The spec at `../spec/` is normative reference material — terse,
formal, with three intended audiences (theorists, implementers,
conformance-checkers). The `specification/` subtree explains:

- What the spec is and what it is **not**.
- Three concrete **reading paths**, one per audience.
- The notation conventions (Unicode math, judgment shapes,
  inference-rule format, cross-reference grammar).
- A chapter-by-chapter map (§01–§21) and an appendix-by-appendix
  map (Appendix A–H).
- Conformance profiles (Kernel ⊂ Core ⊂ Full) and concurrency
  sub-profiles (ST / MT-Shared / MT-Snapshot / MT-Partitioned).
- Per-role workflows: *I am building a runtime; what do I do?*,
  *I am a researcher; what do I read?*, *I have a runtime; how
  do I declare conformance?*
- How spec versions evolve and how to propose changes.

Start here if you have not yet read the spec, or if you have
read parts of it but want orientation.

### `docs/conformance/` — for running and authoring automated tests

The conformance corpus at `../conformance/` and the harness at
`../verification/` together form the **automated tests for
bisimulation verification**: a finite empirical check that an
implementation produces the same observable behaviour as HE.
The `conformance/` subtree explains:

- What conformance testing **proves** (and what it does not):
  empirical evidence of the spec §19 *observational equivalence*
  relation `≈_obs`, sampled over 463 tests.
- The relationship between conformance testing (empirical) and
  bisimulation proof (formal) — they are independent and
  complementary.
- A directory-by-directory tour of T01–T08 with walked examples.
- The `.metta` + `.expected.yaml` test format, every YAML field
  explained.
- The harness architecture (CLI → orchestrator → subprocess →
  comparator), with file-by-file walkthroughs of
  `verification/conformance_harness/`.
- How to run the harness against any MeTTa implementation;
  every CLI flag explained.
- How to interpret results (pass / fail / skip /
  expected_failure).
- How to author new tests, with worked examples.
- The deeper concurrency-test schema (T08).
- How vendors document divergences against the HE baseline.
- Cross-reference tooling (`xref-check.sh`,
  `symbol-coverage.sh`, `he-coverage.sh`) and the top-level
  orchestrator (`verify-all.sh`).

Start here if you want to validate a runtime, write a new test,
or understand how the test machinery works.

### `docs/verification/` — for formally proving bisimilarity in Rocq

The mechanization at `../mechanization/` is a Rocq
formalisation of the spec; alternative-implementation vendors
use it as a verification toolkit to prove that their runtime is
**bisimilar** to HE. The `verification/` subtree explains:

- Bisimulation theory (Park 1981, Plotkin 1981, Sangiorgi 2011).
- The **R.1–R.4 simulation framework** (initial agreement, step
  matching, observation compatibility, termination preservation).
- A file-by-file walkthrough of all 16 `.v` files.
- The BISIM-MINI worked example (`Examples/SmallSubLang.v`) as a
  template.
- A five-phase recipe for adapting the worked example to a
  generic alternative implementation.
- The 5 FFI axioms (host-provided contracts) and how to
  discharge them.
- The 12 cited axioms, each with a verified DOI/ISBN.
- Edge cases (side-effects, concurrency, custom matchers,
  partial conformance).
- The build pipeline (`make`, `make check-no-admit`,
  `Print Assumptions`) and how to position the proof as a public
  claim.

Start here if you want a *mechanically-checkable* correctness
theorem against HE, beyond the empirical evidence the
conformance suite provides.

---

## Where to start, by role

```
            ┌──────────────────────────────────────────────────┐
            │                                                  │
            │             Reader role → entry point            │
            │                                                  │
            └──────────────────────────────────────────────────┘

   Spec author / maintainer        →  specification/01-what-is-the-spec.md
                                      then 11-versioning-and-extension.md

   Language theorist / researcher  →  specification/02-reading-paths.md
                                      then specification/09-theorist-workflow.md
                                      then verification/02-theoretical-foundations.md

   Implementation engineer         →  specification/01 → 02 → 03 → 04
                                      then specification/08-implementer-workflow.md
                                      then conformance/05-running-the-harness.md

   Conformance checker / QA        →  specification/06-conformance-profiles.md
                                      then conformance/01 → 03 → 05 → 06

   Vendor proving bisimilarity     →  verification/01-introduction.md
                                      then verification/06-bisim-proof-recipe.md

   Curious newcomer                →  this README, then specification/01,
                                      then conformance/02-test-corpus-tour.md
```

These are starting suggestions, not strict paths. The cross-
references in each file will keep you on track.

---

## How the artefacts relate

```
   ┌────────────────────────────────────────────────────────────┐
   │                                                            │
   │                    spec/  (normative)                      │
   │             ┌─────────────────────────────┐                │
   │             │  §01–§21  +  Appendix A–H   │                │
   │             └─────────────────────────────┘                │
   │                ↓               ↓               ↓           │
   │   ┌────────────────┐ ┌──────────────────┐ ┌─────────────┐  │
   │   │ mechanization/ │ │   conformance/   │ │ verification│  │
   │   │  (Rocq proofs) │ │  (test corpus)   │ │  (harness)  │  │
   │   └────────────────┘ └──────────────────┘ └─────────────┘  │
   │            ↑                  ↑                  ↑         │
   │  ┌─────────┴─────┐  ┌─────────┴────────┐  ┌──────┴──────┐  │
   │  │docs/          │  │docs/             │  │docs/        │  │
   │  │verification/  │  │conformance/      │  │specification│  │
   │  │(this trio is  │  │(plus parts of    │  │(plus parts  │  │
   │  │ orchestrated  │  │ specification/   │  │ of all      │  │
   │  │ by verify-    │  │ for profiles)    │  │ subtrees)   │  │
   │  │ all.sh)       │  │                  │  │             │  │
   │  └───────────────┘  └──────────────────┘  └─────────────┘  │
   │                                                            │
   └────────────────────────────────────────────────────────────┘
```

The arrows ↓ from `spec/` show that each non-spec artefact
(`mechanization/`, `conformance/`, `verification/`) is **derived
from** and **must agree with** the spec. The arrows ↑ from each
`docs/` subtree show that the docs **explain** their target
artefacts — they do not change them.

---

## Conventions used across the docs

(Established in `../spec/00-preamble.md §0.5` and inherited.)

- **Notation.** Unicode math — `≡α`, `≈_obs`, `→`, `⇒*`,
  `θ · a`, `⊕`, `⟨P, F, Σ⟩`, `∀`, `∃`, `⊢`, `⊨`, `⟦ ⟧`,
  `<:`, `⇐`, `⇒`. No LaTeX-style math. The spec's `00-preamble.md
  §0.5` is the master reference; each subtree's
  `03-spec-conventions.md` (specification subtree) walks readers
  through every symbol with examples.
- **Inline citations.** Parenthetical, e.g. `(Park 1981)`,
  `(spec §06.4)`, `(mechanization/Atoms.v:42)`. Each subtree has
  its own `citations.md` with verified DOI / ISBN bibliographic
  entries; the master list is at
  `verification/citations.md`.
- **Inference rules** (when shown). Horizontal-bar SOS notation;
  premises above the bar, conclusion below, rule name in
  parentheses to the right.
- **Cross-references.**
  - `(spec §X.Y)` — section X.Y of the normative spec.
  - `mechanization/<File>.v:<line>` — Rocq line anchor.
  - `docs/<subtree>/<file>.md` — cross-subtree reference inside
    the docs.
- **Diagrams.** ASCII / Unicode box-drawing only; no Mermaid; no
  external images. Larger diagrams live in each subtree's
  `diagrams/` subdirectory.
- **No exercises.** Worked examples (read-only walkthroughs) are
  used wherever a "show me" would help a reader.
- **Define before use.** Every Greek letter, every acronym (HE,
  SOS, FFI, DAS, AST, CCS, BNF, RNG, FP, ULP, CAS, RMW, CR, LF,
  CRLF, LIFO, REPL, ABI, MT, ST), every notation `≡α`, `≈_obs`
  is defined at first use or cross-referenced to the relevant
  glossary.

---

## Status

- **Spec version.** `MeTTa-spec-3.0.4`, released 2026-04-27. See
  `../README.md` for the master changelog and the version policy
  (`MAJOR.MINOR.PATCH` per spec §0.4).
- **Reference implementation.** hyperon-experimental at commit
  `3f76dc46` (HE release `0.2.10`).
- **Mechanization.** All proofs `Qed`; 12 cited axioms; zero
  `Admitted`. Validated by
  `mechanization/Makefile`'s `check-no-admit` target.
- **Conformance corpus.** 463 tests across T01–T08. The HE
  reference passes every test by construction.

---

## Quick links

| Purpose                                | Path                          |
|----------------------------------------|-------------------------------|
| Master spec changelog                  | `../README.md`                |
| Normative spec (start at §00)          | `../spec/`                    |
| Normative glossary                     | `../spec/F-glossary.md`       |
| HE source map (and discrepancy log)    | `../spec/E-source-map.md`     |
| Rocq mechanization                     | `../mechanization/`           |
| Mechanization scientific ledger        | `../mechanization/PROOF_LOG.md` |
| Test corpus                            | `../conformance/`             |
| Verification harness                   | `../verification/`            |
| Run all checks                         | `../verification/verify-all.sh` |
| Run conformance against any binary     | `../verification/run-conformance.py` |

---

## Feedback and contributions

If you find broken cross-references, stale line numbers, or
unclear explanations, please open an issue against the
`metta-specification` repository. Documentation is tracked
alongside spec revisions and patched in PATCH-level releases.

If you complete a bisim proof for an alternative implementation,
consider contributing it back to
`mechanization/Examples/` (or documenting it in your runtime's
own repository with a pointer here).

If you discover a divergence between HE and the spec, file it as
a candidate entry for `../spec/E-source-map.md §E.9 Known
discrepancies`.
