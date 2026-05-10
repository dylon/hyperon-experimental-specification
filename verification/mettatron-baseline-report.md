# MeTTaTron Conformance Baseline Report — spec-3.0

**Report date:** 2026-04-26 (placeholder; to be regenerated when
MeTTaTron conformance run completes).
**Spec version:** MeTTa-spec-3.0
**MeTTaTron version:** TBD (run against whichever commit is current
at validation time).
**HE baseline:** HE 0.2.10 (commit `3f76dc46`).

## Purpose

This report documents the results of running the spec-3.0 conformance
harness (`verification/run-conformance.py`, introduced in Workstream J)
against the MeTTaTron MeTTa compiler at
`/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/`.

The goal is to identify MeTTaTron ↔ HE divergences, classify each as
one of:
1. **MeTTaTron bug** — spec is correct, MeTTaTron needs fixing.
2. **Spec ambiguity** — spec needs clarification (file as §E.9 entry
   for spec-3.1).
3. **Conformance test bug** — test needs fixing.

## How to reproduce this report

Prerequisites:
- Rocq 9.x for the mechanization sanity check (optional).
- Python 3.11+ for the harness.
- MeTTaTron CLI binary (built from the MeTTa-Compiler repo).

```
# 1. Build MeTTaTron:
cd /home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler
cargo build --release --bin mettatron

# 2. Run the harness against MeTTaTron (Kernel profile first):
cd /home/dylon/Workspace/f1r3fly.io/metta-specification
python3 verification/run-conformance.py \
  --target /home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/target/release/mettatron \
  --profile Kernel \
  --json-report verification/mettatron-kernel-report.json

# 3. Run Core and Full profiles (if MeTTaTron supports them):
python3 verification/run-conformance.py --target ... --profile Core
python3 verification/run-conformance.py --target ... --profile Full
```

Update this document with each result section when the run completes.

## HE baseline (reference)

The same harness invocation against HE 0.2.10 is the baseline. Expected
outcomes (per §E.9.2):

- **Kernel:** passes all T01–T04 tests except `T01-lexical/031` (variable
  hash error per §E.9.2(A)), which is marked `expected_failure` in the
  `profile-kernel.yaml` manifest.
- **Core:** passes T05–T06 with exemptions for HE's specific pragma
  scoping divergence (§E.9.2(U), new in spec-3.0): `T07-integration/050`
  and `T07-integration/052` are `expected_failure`.
- **Full:** passes T07 with DAS-feature-gated tests skipped if built
  without `das`.

## MeTTaTron run: KERNEL profile

**Status:** To be executed. Results placeholder below.

| Test ID                           | Status     | Reason (if failing)         | Classification |
|-----------------------------------|------------|-----------------------------|----------------|
| T01-lexical/001-empty-program     | (TBD)      |                             |                |
| T01-lexical/002-single-comment    | (TBD)      |                             |                |
| ...                               | ...        |                             |                |

**Summary:** TBD passed / TBD failed / TBD expected-failures / TBD
skipped out of TBD total.

## MeTTaTron run: CORE profile

**Status:** To be executed.

## MeTTaTron run: FULL profile

**Status:** To be executed.

## Divergence classification

When divergences are recorded above, each row in the "Classification"
column should be one of:

- **MTron-bug** — MeTTaTron diverges from the spec; requires a
  MeTTaTron patch to conform.
- **spec-ambig** — spec text does not uniquely determine the
  expected behavior; add to §E.9 for spec-3.1 clarification.
- **test-bug** — conformance test YAML is wrong; fix the test.
- **HE-bug-divergence** — both HE and MeTTaTron disagree with the
  spec, but HE's disagreement is already tracked at §E.9.2.
  MeTTaTron is in-sync with HE, not the spec.

## Bisimilarity conclusion

Per §19.5, MeTTaTron is bisimilar with HE iff `run(MeTTaTron, P) ≈_obs
run(HE, P)` for every `P` in the profile's conformance suite.

Expected initial result: MeTTaTron is **not yet** bisimilar at any
profile due to typical divergences in a still-developing
implementation. The gaps identified here guide MeTTaTron's conformance
roadmap.

## Related

- Spec-3.0 Rocq mechanization: `mechanization/` (provides the framework
  for MeTTaTron authors to formally prove their bisimilarity claims).
- Spec-3.0 §19.7 worked example: a template instantiating R.1–R.4 for a
  small sub-language; MeTTaTron authors can adapt this pattern.
- Spec-3.0 §E.9.2: tracked HE divergences; MeTTaTron may inherit some
  (if it also diverges from spec) or may conform where HE diverges.

## Revision history

- 2026-04-26: Initial template created alongside spec-3.0. No
  MeTTaTron run executed yet.
