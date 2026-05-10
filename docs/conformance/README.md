# MeTTa Conformance — Automated Tests for Bisimulation Verification

This subtree explains the **automated tests for bisimulation
verification**: the conformance corpus at `../../conformance/`
(463 tests across T01–T08), the Python harness at
`../../verification/`, and the cross-reference tooling that
keeps spec, tests, and HE source in sync.

The bisimulation framing in one paragraph: per `spec/19-bisimilarity.md
§19.4`, two MeTTa runs are observationally equivalent
(`r₁ ≈_obs r₂`) iff they produce the same observation tuple
(result multiset modulo α-equivalence, error multiset, stdout,
stderr, termination). Conformance tests **operationalise** this
criterion: each test fixes a `.metta` source and a
`.expected.yaml` observation tuple; the harness runs the
target implementation, captures its observation, and compares.
Passing 463 tests is **strong empirical evidence** of
bisimilarity with HE; it is not a formal proof.

For the formal complement — a Rocq mechanization that **proves**
bisimilarity for *every* program — see `../verification/`. The
two efforts are complementary: empirical conformance and
formal proof both have value, and a mature implementation has
both.

---

## What you can do here

This subtree's documents are organised so you can:

- **Understand what conformance tests prove** (§19's `≈_obs`,
  finite empirical sample, vs. formal bisim).
- **Tour the test corpus** directory by directory.
- **Read the test format** every YAML field, every default.
- **Understand the harness architecture** four-layer
  pipeline; per-file walkthrough.
- **Run the harness** worked invocations against HE and
  vendor implementations.
- **Interpret the report** pass / fail / skip /
  expected_failure semantics.
- **Author new tests** five-step process with worked
  examples.
- **Handle concurrency tests** T08's deeper schema.
- **Compare two implementations** vendor baseline reports.
- **Use the cross-reference tooling** xref-check,
  symbol-coverage, he-coverage, drift detection.
- **Run the full pipeline** verify-all.sh + Rocq build.

---

## Reading order

Read the numbered files in sequence for a complete
understanding. Diagrams (`diagrams/`) are linked from the
body files at the points where they help.

| #  | File                                                                                       | Purpose                                                                                       |
|----|--------------------------------------------------------------------------------------------|-----------------------------------------------------------------------------------------------|
| 01 | [`01-what-conformance-tests-prove.md`](01-what-conformance-tests-prove.md)                 | The `≈_obs` definition and its operationalisation as a test corpus.                           |
| 02 | [`02-test-corpus-tour.md`](02-test-corpus-tour.md)                                         | Directory-by-directory tour of T01–T08 with walked examples.                                  |
| 03 | [`03-test-format.md`](03-test-format.md)                                                   | The `.metta` + `.expected.yaml` schema; every YAML field documented.                          |
| 04 | [`04-harness-architecture.md`](04-harness-architecture.md)                                 | Four-layer pipeline; per-file walkthrough of `conformance_harness/`.                          |
| 05 | [`05-running-the-harness.md`](05-running-the-harness.md)                                   | Worked CLI invocations; every flag explained.                                                 |
| 06 | [`06-interpreting-results.md`](06-interpreting-results.md)                                 | Status semantics; failure-report reading; flake distinction.                                  |
| 07 | [`07-authoring-tests.md`](07-authoring-tests.md)                                           | Five-step process for adding tests; worked T03 + T06 examples.                                |
| 08 | [`08-concurrency-tests.md`](08-concurrency-tests.md)                                       | T08-specific schema (`concurrency:` block); sub-profiles; admissible outcomes.                |
| 09 | [`09-vendor-baseline-reports.md`](09-vendor-baseline-reports.md)                           | Generic vendor baseline-report template walkthrough.                                          |
| 10 | [`10-cross-reference-tooling.md`](10-cross-reference-tooling.md)                           | xref-check / symbol-coverage / he-coverage / Appendix-H drift.                                |
| 11 | [`11-orchestrator-and-mechanization-check.md`](11-orchestrator-and-mechanization-check.md) | verify-all.sh + check-mechanization.sh; absolute-no-admit policy.                             |

### Diagrams

| File                                                       | Purpose                                                                |
|------------------------------------------------------------|------------------------------------------------------------------------|
| [`diagrams/harness-pipeline.txt`](diagrams/harness-pipeline.txt) | CLI → orchestrator → subprocess → comparator data flow.                |
| [`diagrams/corpus-coverage.txt`](diagrams/corpus-coverage.txt)   | T01–T08 directories ↔ spec chapters ↔ profiles map.                    |
| [`diagrams/compare-flow.txt`](diagrams/compare-flow.txt)         | How `compare_results` traverses expected vs. actual outputs.           |

### Reference

| File                            | Purpose                                                                                     |
|---------------------------------|---------------------------------------------------------------------------------------------|
| [`glossary.md`](glossary.md)    | Conformance-specific terms (directive, expected_failure, exemption, feature gate, manifest).|
| [`citations.md`](citations.md)  | Bibliography for this subtree; cross-references master at `../verification/citations.md`.   |

---

## Quick-start

If you have HE built (the `metta-repl` binary in PATH) and
just want to see the harness work:

```bash
cd /path/to/metta-specification
python3 verification/run-conformance.py \
    --target metta-repl \
    --profile Kernel
```

If you have an alternative implementation:

```bash
python3 verification/run-conformance.py \
    --target /path/to/your-runtime \
    --profile Full \
    --features random,json,fileio \
    --json-report /tmp/your-runtime-report.json
```

[`05-running-the-harness.md`](05-running-the-harness.md)
walks through every flag.

---

## Where to start, by role

- **Spec author / maintainer** — start at
  [`02-test-corpus-tour.md`](02-test-corpus-tour.md) and
  [`07-authoring-tests.md`](07-authoring-tests.md). Then
  [`10-cross-reference-tooling.md`](10-cross-reference-tooling.md)
  for the integrity checks.
- **Implementation engineer** — start at
  [`05-running-the-harness.md`](05-running-the-harness.md) to
  see how to drive the harness against your runtime, then
  [`06-interpreting-results.md`](06-interpreting-results.md)
  for triage.
- **Conformance checker / QA** — start at
  [`01-what-conformance-tests-prove.md`](01-what-conformance-tests-prove.md),
  then `03 → 04 → 05 → 06`.
- **Curious newcomer** — start at
  [`01-what-conformance-tests-prove.md`](01-what-conformance-tests-prove.md)
  and walk in order.

---

## Conventions

(Inherited from the spec and from `docs/verification/`.)

- **Notation.** Unicode math: `≈_obs`, `≡α`, `⟦⟧`, `⊣`,
  `→`, `⇒*`. Defined in
  [`../specification/03-spec-conventions.md`](../specification/03-spec-conventions.md).
- **Inline citations.** `(Author Year)` — bibliography in
  [`citations.md`](citations.md) (and the master at
  `../verification/citations.md`).
- **Cross-references.**
  `(spec §X.Y)` — normative spec; `verification/<file>` —
  the `../../verification/` directory; `conformance/T0N` —
  the `../../conformance/` directory; `mechanization/<File>.v` —
  Rocq files.
- **Diagrams.** ASCII / Unicode box-drawing only.
- **No exercises.** Worked examples only.

---

## What this subtree does **not** cover

- **The spec itself.** It is at `../../spec/`. The
  specification subtree at `../specification/` explains how
  to read it.
- **The Rocq mechanization and bisim proofs.** See
  `../verification/`.
- **Vendor-specific implementation guides.** This subtree
  treats target implementations generically.

---

## Quick links

- Top-level docs: [`../README.md`](../README.md)
- Sibling subtree (using the spec): [`../specification/README.md`](../specification/README.md)
- Sibling subtree (formal verification): [`../verification/README.md`](../verification/README.md)
- Test corpus: [`../../conformance/`](../../conformance/)
- Harness: [`../../verification/`](../../verification/)
- Master changelog: [`../../README.md`](../../README.md)
