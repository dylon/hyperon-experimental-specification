# Glossary — Conformance Subtree

This file defines terms that appear across
`docs/conformance/`. Spec-level terms (atom, atomspace,
match, etc.) are cross-referenced to
`../../spec/F-glossary.md` rather than redefined here.
Verification-specific terms (R-relation, fuel discipline,
Print Assumptions) are in
[`../verification/glossary.md`](../verification/glossary.md).

Notation: `(spec §X.Y)` points into the normative spec;
`(see also …/file.md)` points within `docs/`.

---

## A

### α-canonicalisation

The procedure used by the harness to normalise variable IDs
before comparing atoms: each variable's `(name, id)` is
renamed to `("_", k)` where `k` is its left-to-right
traversal index. Implemented in
`verification/conformance_harness/alpha.py`. See
[`04-harness-architecture.md §4.6.1`](04-harness-architecture.md#461-canonicalize-atom--α-canonicalisation).

### `≈_obs`

The **observational equivalence** relation: two MeTTa runs
are `≈_obs` iff their observation tuples (results modulo
α-equivalence, errors modulo α, stdout, stderr,
termination) are equal. See `spec/19-bisimilarity.md §19.4`
and
[`01-what-conformance-tests-prove.md §1.1`](01-what-conformance-tests-prove.md#11-the-_obs-criterion).

### `any-of` (T08)

A value of `concurrency.expected_outcome` (T08 only)
indicating that *any* of the listed admissible outcomes is
acceptable. Used for tests where multiple linearizations
are correct. See
[`08-concurrency-tests.md §8.1.4`](08-concurrency-tests.md#814-concurrencyexpected_outcome).

---

## B

### baseline report

A markdown file documenting the result of running the
conformance harness against a specific vendor's runtime,
with each divergence classified by cause. See
[`09-vendor-baseline-reports.md`](09-vendor-baseline-reports.md).

---

## C

### compare.py (standalone)

A standalone script at `verification/compare.py` that takes
two YAML files and compares them outside the harness flow.
Useful for debugging single-test comparison. Not used in
the standard harness pipeline. See
[`04-harness-architecture.md §4.8`](04-harness-architecture.md#48-the-standalone-comparepy).

### concurrency block (T08)

A `concurrency:` field in T08 tests' `.expected.yaml` that
adds sub-profile metadata: `sub_profile`, `threads`,
`scheduler`, `expected_outcome`. See
[`08-concurrency-tests.md §8.1`](08-concurrency-tests.md#81-the-t08-schema).

### conformance harness

The Python package at `verification/conformance_harness/`
that drives a target MeTTa implementation through the test
corpus. Architecture documented in
[`04-harness-architecture.md`](04-harness-architecture.md).

---

## D

### `das_replica_state`

YAML field used in T08 DAS tests (300-series); values
`converged` (replicas in sync) or `mid-flight` (during
replication). Mid-flight tests skip on non-DAS targets.
See
[`08-concurrency-tests.md §8.5`](08-concurrency-tests.md#85-das-specific-tests).

### directive

A top-level program statement: either an *add-atom*
directive (a bare atom or equation, becomes part of the
program's space) or an *eval* directive (`!`-prefixed,
evaluated). The harness compares per-directive output. See
`spec/02-syntax.md` and
[`03-test-format.md`](03-test-format.md).

---

## E

### `expected_failure`

A test status: the test failed AND the test ID is in the
manifest's `expected_failures` list. Treated as benign by
the harness (does not trigger `--exit-on-fail`). See
[`06-interpreting-results.md §6.1`](06-interpreting-results.md#61-the-four-statuses).

### `exemption`

A test the manifest declares should not be attempted at all
(reported as `skip`). Distinct from `expected_failure` (the
test would be attempted). See
[`../specification/06-conformance-profiles.md §6.4`](../specification/06-conformance-profiles.md#64-expected_failures-vs-exemptions).

### `exactly-one` (T08)

A value of `concurrency.expected_outcome` (T08 only)
indicating that *exactly one* admissible outcome is
acceptable. Used for tests with strong synchronisation. See
[`08-concurrency-tests.md §8.1.4`](08-concurrency-tests.md#814-concurrencyexpected_outcome).

---

## F

### feature gate

See `../specification/glossary.md#feature-gate`. Conformance-
relevant: tests requiring features absent from the target
are *skipped*, not failed. See
[`05-running-the-harness.md §5.3.9`](05-running-the-harness.md#539---features-optional).

---

## H

### harness pipeline

The four-layer architecture of the harness: CLI →
Orchestrator → Subprocess → Comparator. See
[`04-harness-architecture.md §4.1`](04-harness-architecture.md#41-four-layer-pipeline)
and
[`diagrams/harness-pipeline.txt`](diagrams/harness-pipeline.txt).

---

## I

### `informative` tag

A YAML tag (`tags: ["informative"]`) marking a test as
non-normative (placeholder or documentation). The harness
treats `informative` tests as `pass` unconditionally. See
[`07-authoring-tests.md §7.12`](07-authoring-tests.md#712-the-informative-tag).

---

## M

### manifest

See **profile manifest**.

### multiset comparison

The default comparison mode for `results` and `errors`:
order is not observable, multiplicity is. Implemented via
`Counter` over canonicalised atoms in
`verification/conformance_harness/alpha.py`. See
[`04-harness-architecture.md §4.6.2`](04-harness-architecture.md#462-multiset_eqxs-ys--order_significantfalse).

---

## O

### observation tuple

The 5-tuple `⟨results, errors, stdout, stderr, terminates⟩`
that the conformance harness compares. See
[`01-what-conformance-tests-prove.md §1.1`](01-what-conformance-tests-prove.md#11-the-_obs-criterion).

### `order_significant`

A per-directive flag in `.expected.yaml`. When true, atom
order is observable (rare); when false (default), result is
multiset-compared. See
[`03-test-format.md §3.4.1`](03-test-format.md#341-results--per-directive-multisets).

---

## P

### profile manifest

See `../specification/glossary.md#profile-manifest`. Used by
the harness via `--manifest <path>` to load
`expected_failures` and `exemptions`. Schema at
[`../specification/06-conformance-profiles.md §6.3`](../specification/06-conformance-profiles.md#63-the-profile-manifest-profileyaml).

---

## S

### `scheduler` (T08)

T08 field: `arbitrary` (any happens-before-respecting
schedule) or `strict-interleaving` (specific schedule
enforced by harness). See
[`08-concurrency-tests.md §8.1.3`](08-concurrency-tests.md#813-concurrencyscheduler).

### `skip`

A test status: the test was not attempted (profile filter,
sub-profile filter, feature gate, DAS-mid-flight). See
[`06-interpreting-results.md §6.1`](06-interpreting-results.md#61-the-four-statuses).

---

## T

### target binary

The MeTTa implementation being tested. Invoked by the
harness as `<target> <test-file>`. The CLI contract is in
`spec/20-conformance.md §20.3`. See
[`04-harness-architecture.md §4.9`](04-harness-architecture.md#49-the-cli-contract-for-the-target-binary).

### test corpus

The conformance test directories T01–T08 in
`../../conformance/`. 463 tests total as of spec-3.0.4. See
[`02-test-corpus-tour.md`](02-test-corpus-tour.md).

---

## U

### unexpected pass

When a test in `expected_failures` actually passes, the
manifest is stale. The harness reports it as `pass`; a
maintainer should remove the entry from the manifest. See
[`06-interpreting-results.md §6.3`](06-interpreting-results.md#63-the-unexpected-pass-diagnostic).

---

## Cross-references

Terms not redefined here:

| Term                        | Where defined                                                     |
|-----------------------------|-------------------------------------------------------------------|
| Atom                        | `spec/03-atoms.md`, `spec/F-glossary.md`                          |
| Atomspace                   | `spec/05-spaces.md` §5.1                                          |
| α-equivalence               | `spec/03-atoms.md` §3.12                                          |
| Audience (theorist, etc.)   | `../specification/glossary.md`                                    |
| BindingsSet                 | `spec/04-matching.md` §4.5, `../verification/glossary.md`         |
| Bisimilarity                | `spec/19-bisimilarity.md`, `../verification/glossary.md`          |
| Conformance profile         | `../specification/glossary.md#conformance-profile`                |
| Feature gate                | `../specification/glossary.md#feature-gate`                       |
| HE (hyperon-experimental)   | `../specification/glossary.md#he-hyperon-experimental`            |
| Match (judgment)            | `spec/04-matching.md`                                             |
| Pragma                      | `spec/09-modules.md` §9.8                                         |
| Print Assumptions           | `../verification/glossary.md`                                     |
| Sub-profile                 | `../specification/glossary.md#sub-profile`                        |
