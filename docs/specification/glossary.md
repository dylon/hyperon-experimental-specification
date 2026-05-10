# Glossary — Specification Subtree

This file defines terms that appear across
`docs/specification/`. Spec-level terms (atom, atomspace,
matching, etc.) are cross-referenced to
`../../spec/F-glossary.md` rather than redefined here.
Verification-specific terms (R-relation, BindingsSet,
Print Assumptions, …) are in
[`../verification/glossary.md`](../verification/glossary.md).

Notation: `(spec §X.Y)` points into the normative spec;
`(see also …/file.md)` points within `docs/`.

---

## A

### audience (of the spec)

`spec/00-preamble.md §0.1` names three audiences for the
spec: **language theorists**, **bisimilarity-checker
implementers**, and **MeTTa-implementation engineers**. Each
has a tailored reading path in
[`02-reading-paths.md`](02-reading-paths.md) and a
workflow file (`08-implementer-workflow.md`,
`09-theorist-workflow.md`,
`10-conformance-checker-workflow.md`).

The fourth path — **spec author / maintainer** — is covered
in [`11-versioning-and-extension.md`](11-versioning-and-extension.md).

---

## C

### Core profile

The middle profile in the conformance lattice (Kernel ⊂
Core ⊂ Full). Adds the standard library (§11–§16) over
Kernel. Required tests: T01–T06. See
[`06-conformance-profiles.md §6.1.2`](06-conformance-profiles.md#612-core-profile)
and `spec/00-preamble.md §0.3`.

### conformance profile

A vendor's declared *breadth* of support: Kernel, Core, or
Full. Distinct from sub-profile (concurrency dimension) and
feature gates (orthogonal optional features). See
[`06-conformance-profiles.md`](06-conformance-profiles.md).

---

## F

### feature gate

An optional capability declared per-implementation: `das`,
`fileio`, `random`, `json`. Orthogonal to profile and
sub-profile. Tests requiring a feature absent from the
target are *skipped*, not failed. Defined in
`spec/00-preamble.md §0.3`; see also
[`06-conformance-profiles.md §6.2`](06-conformance-profiles.md#62-feature-gates).

### Full profile

The top profile: Core plus builtin modules (§17), foreign-
atom FFI (§18), and bisimilarity reporting (§19, §20).
Required tests: T01–T07 plus applicable feature subsets.
See
[`06-conformance-profiles.md §6.1.3`](06-conformance-profiles.md#613-full-profile).

---

## H

### HE (hyperon-experimental)

The Rust reference implementation of MeTTa, maintained by
the Hyperon project. The spec is *pinned* to a specific HE
commit (`3f76dc46`, corresponding to release `0.2.10`). See
also `(spec/F-glossary.md)` "MeTTa HE".

### HE-pinning

The spec's policy of being tied to a specific HE commit.
When HE evolves, the spec does not automatically follow;
spec updates require explicit revisions. See
[`11-versioning-and-extension.md §11.2`](11-versioning-and-extension.md).

---

## I

### informative ([I])

A paragraph, figure, or table provided for understanding,
rationale, or cross-reference; not binding on conforming
implementations. Default for Appendix D, E, F, G; explicit
in body chapters. See
[`01-what-is-the-spec.md §1.3`](01-what-is-the-spec.md#13-the-normative-n--informative-i-distinction)
and `spec/00-preamble.md §0.2`.

---

## K

### Kernel profile

The minimum profile: lex/parse, atoms, matching, spaces,
kernel SOS, top-level interpreter, type system, modules,
runner. Required spec sections §01–§10 + Appendix A, B, C.
Required tests: T01–T04. See
[`06-conformance-profiles.md §6.1.1`](06-conformance-profiles.md#611-kernel-profile).

---

## M

### MAJOR / MINOR / PATCH

The spec's three version-bump categories. MAJOR =
breaking; MINOR = additive; PATCH = clarifying / non-
breaking. See `spec/00-preamble.md §0.4` and
[`11-versioning-and-extension.md §11.1`](11-versioning-and-extension.md).

### MeTTa

The programming language specified by this document. See
`(spec/F-glossary.md)` for definition.

### MOPS

*Meta-MeTTa Operational Semantics* of Meredith, Goertzel,
Warrell, Vandervorst. The theoretical foundation from which
HE derives. The spec tracks HE, not MOPS. See
`spec/00-preamble.md §0.7`.

### MT-Partitioned

Concurrency sub-profile where each space is owned by exactly
one thread; cross-thread access via message-passing.
Eliminates linearizability concerns by construction. See
[`07-concurrency-sub-profiles.md §7.2.4`](07-concurrency-sub-profiles.md).

### MT-Shared

Concurrency sub-profile with ≥2 threads sharing spaces under
per-space linearizability (rule L-SPACE). State atoms are
atomic. See
[`07-concurrency-sub-profiles.md §7.2.2`](07-concurrency-sub-profiles.md).

### MT-Snapshot

MT-Shared plus atomic conjunctive queries (rule
MT-SNAPSHOT). Strictly stronger than MT-Shared. See
[`07-concurrency-sub-profiles.md §7.2.3`](07-concurrency-sub-profiles.md).

---

## N

### normative ([N])

A paragraph, figure, or rule that conforming implementations
must exhibit. Default for §01–§21 and Appendix A–C. See
[`01-what-is-the-spec.md §1.3`](01-what-is-the-spec.md#13-the-normative-n--informative-i-distinction)
and `spec/00-preamble.md §0.2`.

---

## P

### per-operation template

The fixed-fields template every stdlib op in §11–§16 follows.
Defined in `spec/00-preamble.md §0.11`. Walked through in
[`examples/reading-a-stdlib-op.md`](examples/reading-a-stdlib-op.md).

### profile

See **conformance profile**.

### profile manifest

A YAML file (typically `profile.yaml`) declaring an
implementation's profile, sub-profile, features,
expected_failures, and exemptions. Schema at
[`06-conformance-profiles.md §6.3`](06-conformance-profiles.md#63-the-profile-manifest-profileyaml).

---

## R

### reading path

A role-tailored sequence of spec sections. Three paths are
defined: theorist, implementer, conformance-checker. See
[`02-reading-paths.md`](02-reading-paths.md).

---

## S

### ★ (star) density marker

A character in a section title indicating the section is
unusually dense or load-bearing. Sections marked ★ in the
spec body: §04 (matching), §06 (kernel SOS), §07 (top-level
interpreter), §19 (bisimilarity). See `spec/00-preamble.md
§0.5.5`.

### ST (single-threaded sub-profile)

Default concurrency sub-profile. The implementation runs one
thread of MeTTa execution at a time. Most production MeTTa
implementations declare ST. HE 0.2.10 is ST. See
[`07-concurrency-sub-profiles.md §7.2.1`](07-concurrency-sub-profiles.md).

### sub-profile

The concurrency dimension orthogonal to the Kernel/Core/Full
lattice. One of `ST`, `MT-Shared`, `MT-Snapshot`,
`MT-Partitioned`. See
[`07-concurrency-sub-profiles.md`](07-concurrency-sub-profiles.md).

---

## V

### versioning

The spec's `MAJOR.MINOR.PATCH` policy. See **MAJOR / MINOR
/ PATCH** entry, and
[`11-versioning-and-extension.md`](11-versioning-and-extension.md).

---

## Cross-references

Terms not redefined here (because they are in the spec or
the verification glossary):

| Term                        | Where defined                                        |
|-----------------------------|------------------------------------------------------|
| Atom (and four kinds)       | `spec/03-atoms.md`, `spec/F-glossary.md`             |
| Atomspace                   | `spec/05-spaces.md` §5.1                             |
| α-equivalence               | `spec/03-atoms.md` §3.12, `spec/F-glossary.md`       |
| BindingsSet                 | `spec/04-matching.md` §4.5, `../verification/glossary.md` |
| chain (kernel op)           | `spec/06-kernel-semantics.md` §6.6                   |
| eval / evalc                | `spec/06-kernel-semantics.md` §6.4–§6.5              |
| FFI                         | `spec/18-grounded-ffi.md`                            |
| grounded atom               | `spec/03-atoms.md` §3.6, `spec/18-grounded-ffi.md`   |
| match                       | `spec/04-matching.md` §4.1                           |
| meta-type                   | `spec/03-atoms.md` §3.7                              |
| module context μ            | `spec/06-kernel-semantics.md` §6.1                   |
| pragma                      | `spec/09-modules.md` §9.8                            |
| R.1–R.4 framework           | `../verification/04-r1-r4-framework.md`              |
| Print Assumptions           | `../verification/glossary.md`                        |
| sub-profile (ST / MT-…)     | `spec/21-concurrency.md` §21.2                       |
| superpose                   | `spec/06-kernel-semantics.md` §6.12                  |
| unify                       | `spec/06-kernel-semantics.md` §6.7                   |
