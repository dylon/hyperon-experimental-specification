# 11 — Versioning and Extension

This file is for spec authors, maintainers, reviewers, and
contributors. It explains the spec's versioning policy, how
the spec is pinned to HE, the process for proposing changes,
and how spec/HE discrepancies are handled.

The normative source for versioning is `spec/00-preamble.md
§0.4`; for HE-pinning is `spec/00-preamble.md §0.6`; for
discrepancy handling is `spec/E-source-map.md §E.9` and
§E.10. This file is the pedagogical companion.

---

## 11.1 The spec's version policy

The spec uses **semantic versioning** — `MAJOR.MINOR.PATCH`
— with a specific interpretation tailored to language
conformance:

- **MAJOR** bump (e.g. `2.x → 3.0`). Any change that could
  cause a *previously-conforming implementation to no longer
  conform*. Examples: tightening a definition; fixing an
  ambiguity in a way that excludes a once-valid behaviour;
  adding a required feature.
- **MINOR** bump (e.g. `3.0 → 3.1`). *Strictly additive*
  changes: new stdlib operations, new tests, new optional
  profiles, new informative content. A previously-conforming
  implementation remains conforming.
- **PATCH** bump (e.g. `3.0.3 → 3.0.4`). Clarifications,
  typo fixes, notation adjustments that do *not* change the
  set of conforming implementations.

The current version is recorded in two places:

- `metta-specification/README.md` — top-level master
  changelog.
- `spec/00-preamble.md` — at the top of the spec body.

Both should agree. PATCH releases update `metta-specification/
README.md`; MAJOR / MINOR updates may also update the version
number in `spec/00-preamble.md`.

---

## 11.2 HE pinning

The spec is **pinned** to a specific HE commit (currently
`3f76dc46`, corresponding to HE release `0.2.10`). This means:

- The spec describes HE's behaviour *at* that commit, not
  HE's behaviour generally.
- Breaking changes to HE *after* the pinned commit do not
  automatically change the spec.
- When HE evolves, the spec is *updated independently* — the
  spec's authors review HE's changes and decide which to
  adopt.

The pinning protects implementations: once you target spec
3.0.4, you have a stable contract. HE may move, but your
target does not.

When the spec ratchets forward to a new HE commit, that
typically requires a MINOR or MAJOR bump (depending on
whether the change is additive or breaking).

---

## 11.3 The change process

Three paths exist for proposing a change.

### 11.3.1 Editorial / clarification changes

For typos, notation tweaks, broken cross-references, missing
[N]/[I] markers — anything that does not change conforming
implementations.

- Open a PR against `metta-specification` with the change.
- Tag the PR with `editorial`.
- Reviewer ensures it is genuinely non-substantive.
- Merged → PATCH release.

The change is incorporated into the next PATCH release.
Multiple editorial changes typically batch into one PATCH.

### 11.3.2 Additive changes

For new stdlib operations, new tests, new optional features,
new informative appendix content.

- Open an issue describing the addition and motivation.
- Reviewer agrees the change is genuinely additive (no
  previously-conforming implementation breaks).
- Open a PR with: spec text + Appendix B / C entries +
  conformance tests + (if a stdlib op) Appendix H entry.
- Reviewer verifies coverage (cross-reference checks pass;
  every new symbol has a definition; tests cover the new
  behaviour).
- Merged → MINOR release.

### 11.3.3 Breaking changes

For tightening semantics, removing ambiguities, fixing
divergences with HE in a way that affects conformance.

- **High bar.** Breaking changes require:
  - documented motivation with concrete failure modes;
  - alignment with HE *or* explicit justification for
    diverging from HE;
  - migration notes for previously-conforming runtimes;
  - new conformance tests demonstrating the change;
  - mechanization update if the change affects formal
    properties.
- Open a PR against `metta-specification` with all of the
  above.
- Reviewer + at least one HE maintainer review.
- Merged → MAJOR release.

The HE-divergence policy (next section) is the typical site
of breaking-change debate.

---

## 11.4 Discrepancy handling — when spec and HE disagree

The spec is pinned to HE, but the two can drift. When they
disagree, the spec records the divergence in
`spec/E-source-map.md §E.9` and classifies it.

### 11.4.1 The two classes

- **(spec bug — should be fixed in spec).** The spec is
  wrong; HE is correct. The spec should be patched to align
  with HE. Until the patch lands, implementations follow HE
  for conformance purposes.
- **(HE bug — should be fixed in HE).** HE is wrong; the
  spec is correct. The spec mandates the correct behaviour.
  The HE 0.2.10 baseline diverges. Implementations that
  follow the spec produce conformance-test failures on the
  affected tests; they record the failure as
  `expected_failure` with a §E.9.X reference.

The choice between the two is per-issue, by the spec's
maintainers, with input from HE's maintainers.

### 11.4.2 The 11 spec-3.0.4 entries

As of spec-3.0.4, §E.9 lists ~11 known discrepancies. They
include:

- **§E.9.U** — Pragma scoping. HE has runner-global flat
  pragma scoping; the spec mandates per-module with parent-
  fallback. **HE bug.**
- **§E.9.G** — Circular-import detection. HE does not
  detect; the spec mandates detection. **HE bug.**
- **§E.9.A** — `file-write!` panic on OS error. HE panics;
  the spec mandates a returned `Error` atom. **HE bug.**

The full list is in §E.9 itself.

### 11.4.3 Implementer's perspective

When *you* are an implementer:

- Conformance testing checks against the empirical HE
  baseline (`metta-repl` at the pinned commit). HE bugs
  manifest as test failures; record them as
  `expected_failures` per
  [`10-conformance-checker-workflow.md §10.7`](10-conformance-checker-workflow.md#107-handling-he-divergences).
- The spec's text describes the *intended* behaviour. Where
  HE and the spec disagree on a *spec bug*, follow HE. Where
  they disagree on an *HE bug*, follow the spec — and
  declare the test failure as expected.

### 11.4.4 Suggesting an addition to §E.9

If you find a divergence not yet in §E.9:

- Reproduce the divergence (a minimal `.metta` source
  showing the difference).
- Identify the spec section the divergence concerns.
- Decide which side is correct (or note the case as
  ambiguous).
- Open an issue against `metta-specification` with the
  reproduction, spec section, and your classification.
- Coordination with HE follows §E.10.

---

## 11.5 Adding a new feature gate

Feature gates are listed in `spec/00-preamble.md §0.3`. Adding
a new one (e.g., a hypothetical `gpu` feature for GPU-
accelerated grounded ops) requires:

1. **Justification.** The feature is genuinely optional —
   some hosts can provide it, some cannot. Examples:
   filesystem (yes); RNG (yes); but not "matching" (every
   host must do matching).
2. **Definition.** A new chapter in §17 (or a §17.x sub-
   chapter) with the per-op template entries for the
   feature's operations.
3. **Conformance tests.** New tests, gated by `features:
   ["gpu"]`, in T06 or T07 as appropriate.
4. **Drift policy.** Whether the feature interacts with
   sub-profiles (like `das` × MT-Shared).
5. **MAJOR or MINOR bump.** Strictly additive, so MINOR
   typically; but if the feature interacts with existing
   semantics (e.g., adds a precondition to an existing op),
   MAJOR.

---

## 11.6 Adding a new conformance test

Tests are added in MINOR releases. The process:

1. Pick the appropriate `T0N-topic/` directory.
2. Use the next available test number (`NNN-name.metta` +
   `NNN-name.expected.yaml`).
3. Write the source per
   [`../conformance/07-authoring-tests.md`](../conformance/07-authoring-tests.md).
4. Open a PR. The test must reference the spec section it
   exercises in a top-of-file comment.
5. The harness's `xref-check.sh` and `symbol-coverage.sh`
   must pass; the test must pass against HE at the pinned
   commit.

---

## 11.7 Adding a new spec chapter

Rare. The spec body §01–§21 is intended to be stable; new
top-level chapters require MAJOR bumps. New appendices may
land in MINOR releases if strictly informative.

When a chapter is added:

- Renumbering existing chapters is *forbidden* (it would
  break every external citation). Insert at the end (e.g.,
  §22) or rename if the structure demands it (with extreme
  care).
- The new chapter's reserved symbols are added to Appendix B.
- New error patterns, if any, are added to Appendix C.
- The chapter map at
  [`04-chapter-map-01-21.md`](04-chapter-map-01-21.md)
  is updated.

---

## 11.8 Changelog discipline

The master `metta-specification/README.md` records every
change. Format (see existing entries for spec-3.0, spec-3.0.1,
spec-3.0.2, spec-3.0.3, spec-3.0.4):

```
## spec-X.Y.Z

**Date:** YYYY-MM-DD
**Type:** MAJOR | MINOR | PATCH

### Tier-1 changes (MAJOR-bump-qualifying or substantive)
- [list]

### Tier-2 changes (MINOR-bump-qualifying or clarification)
- [list]

### Tier-3 changes (PATCH-bump-qualifying or editorial)
- [list]

### Mechanisation deltas
- [list]
```

The tier classification helps reviewers quickly scan whether
a release is breaking, additive, or editorial.

---

## 11.9 Reviewing PRs against the spec

Reviewers check:

- **Cross-reference integrity.** Every `§X.Y` reference
  resolves; every new symbol has an Appendix B entry.
  `verification/xref-check.sh` should pass.
- **Coverage.** Every new normative behaviour has a
  conformance test. `verification/symbol-coverage.sh` should
  pass.
- **Mechanisation impact.** If the change affects formally-
  proven properties, the relevant `.v` file in
  `mechanization/` is updated and `make check-no-admit`
  still passes.
- **HE alignment.** Either the change matches HE at the
  pinned commit, or the divergence is documented in §E.9.
- **Notation discipline.** Unicode math; no LaTeX; no ASCII-
  only fallbacks except where annotated.
- **[N] / [I] discipline.** Every paragraph's status is
  clear from context or an explicit label.

The verification harness's
[`../conformance/10-cross-reference-tooling.md`](../conformance/10-cross-reference-tooling.md)
covers the automated checks in detail.

---

## 11.10 What to read next

- **You are about to propose a spec change.** Re-read
  `spec/00-preamble.md §0.4` (versioning) and §E.9
  (discrepancies).
- **You are reviewing a PR.** Run
  `verification/verify-all.sh` against the PR branch and
  read the cross-reference tooling docs at
  [`../conformance/10-cross-reference-tooling.md`](../conformance/10-cross-reference-tooling.md).
- **You found a divergence between spec and HE.** Read
  §E.9 to see if it is already known; if not, file an issue.
- **You want to add a new conformance test.** Go to
  [`../conformance/07-authoring-tests.md`](../conformance/07-authoring-tests.md).
