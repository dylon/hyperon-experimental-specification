# MeTTa Specification — Reader's Guide

This subtree is the pedagogical companion to the normative
**MeTTa Language Specification** at `../../spec/`. The spec is
terse, formal, and assumes a great deal of background; this
subtree explains **how to read it, what conventions it uses,
and which sections matter for which readers**.

It does not duplicate spec content. Where a spec section is
load-bearing, this subtree teaches you how to read that section
rather than restating it.

---

## Three audiences, three reading paths

The spec at `../../spec/00-preamble.md §0.1` names three
intended audiences. This subtree provides a dedicated reading
path and workflow for each:

| Audience                            | Spec sections of interest                          | Workflow file                            |
|-------------------------------------|----------------------------------------------------|------------------------------------------|
| Language theorist / researcher      | §00, §03, §04, §06, §08, §19, Appendix D, G        | [`09-theorist-workflow.md`](09-theorist-workflow.md) |
| Implementation engineer             | §00, §01–§07, §10, §11–§16, §17, §18, Appendix C   | [`08-implementer-workflow.md`](08-implementer-workflow.md) |
| Conformance checker / QA            | §00, §19, §20, §21.2, conformance/, verification/  | [`10-conformance-checker-workflow.md`](10-conformance-checker-workflow.md) |

A fourth path — *spec author / maintainer* — is also covered,
in [`11-versioning-and-extension.md`](11-versioning-and-extension.md).

---

## Reading order

The numbered files are designed to be read in sequence. If you
skip ahead, the conventions file (`03`) is a hard prerequisite
for the chapter and appendix maps (`04` / `05`).

| #  | File                                                                                 | Purpose                                                                  |
|----|--------------------------------------------------------------------------------------|--------------------------------------------------------------------------|
| 01 | [`01-what-is-the-spec.md`](01-what-is-the-spec.md)                                   | What the spec is; what it is not; the [N] / [I] distinction.             |
| 02 | [`02-reading-paths.md`](02-reading-paths.md)                                         | Three concrete reading paths with section sequences and time budgets.    |
| 03 | [`03-spec-conventions.md`](03-spec-conventions.md) ★                                 | Notation, judgments, SOS rule format, cross-reference grammar.           |
| 04 | [`04-chapter-map-01-21.md`](04-chapter-map-01-21.md)                                 | Chapter-by-chapter map of §01–§21.                                       |
| 05 | [`05-appendix-map-A-H.md`](05-appendix-map-A-H.md)                                   | Appendix-by-appendix map of A–H.                                         |
| 06 | [`06-conformance-profiles.md`](06-conformance-profiles.md)                           | Kernel ⊂ Core ⊂ Full; feature gates; profile manifests.                  |
| 07 | [`07-concurrency-sub-profiles.md`](07-concurrency-sub-profiles.md)                   | ST / MT-Shared / MT-Snapshot / MT-Partitioned.                           |
| 08 | [`08-implementer-workflow.md`](08-implementer-workflow.md)                           | "I am building a runtime; what do I do?"                                 |
| 09 | [`09-theorist-workflow.md`](09-theorist-workflow.md)                                 | "I am a researcher; what do I read?"                                     |
| 10 | [`10-conformance-checker-workflow.md`](10-conformance-checker-workflow.md)           | "I have a runtime; how do I declare conformance?"                        |
| 11 | [`11-versioning-and-extension.md`](11-versioning-and-extension.md)                   | Versioning policy, HE pinning, change process, discrepancy handling.     |

★ = recommended hard prerequisite for everything after.

### Worked examples

| File                                                                | Purpose                                                                  |
|---------------------------------------------------------------------|--------------------------------------------------------------------------|
| [`examples/reading-a-stdlib-op.md`](examples/reading-a-stdlib-op.md) | How to read one §11–§16 stdlib operation top-to-bottom.                  |
| [`examples/tracing-a-kernel-rule.md`](examples/tracing-a-kernel-rule.md) | How to read one §06 inference rule premise-by-premise.                   |
| [`examples/walking-a-judgment.md`](examples/walking-a-judgment.md)   | How to read one §04 judgment forwards (verifying) and backwards (deriving). |

### Diagrams

| File                                                       | Purpose                                                                                  |
|------------------------------------------------------------|------------------------------------------------------------------------------------------|
| [`diagrams/reading-paths.txt`](diagrams/reading-paths.txt) | Composite reader-role graph with entry points per role.                                  |
| [`diagrams/profile-lattice.txt`](diagrams/profile-lattice.txt) | Kernel ⊂ Core ⊂ Full plus orthogonal sub-profiles ST / MT-Shared / MT-Snapshot / MT-Partitioned. |

### Reference

| File                            | Purpose                                                                                  |
|---------------------------------|------------------------------------------------------------------------------------------|
| [`glossary.md`](glossary.md)    | Spec-specific terms used in this subtree; cross-references to `../../spec/F-glossary.md`. |
| [`citations.md`](citations.md)  | Bibliography for this subtree; cross-references master list at `../verification/citations.md`. |

---

## What this subtree does **not** cover

- **The spec itself.** It is at `../../spec/`. Read this subtree
  alongside the spec, not instead of it.
- **The Rocq mechanization.** That is in
  `../verification/`.
- **The conformance harness.** That is in
  `../conformance/`.
- **MeTTa beginner tutorials.** This subtree assumes you have
  at least a basic acquaintance with MeTTa as a programming
  language. If you are completely new to MeTTa, the
  hyperon-experimental README and tutorial materials there are a
  better starting point than the formal spec.

---

## Status

- **Spec version covered.** `MeTTa-spec-3.0.4` (2026-04-27).
- **HE pinned commit.** `3f76dc46` (release `0.2.10`).
- **Conventions inherited from.** `../../spec/00-preamble.md §0.5`.
- **Glossary inherited from.** `../../spec/F-glossary.md`.

---

## Quick links

- Top-level docs: [`../README.md`](../README.md)
- Sibling subtree (formal verification): [`../verification/README.md`](../verification/README.md)
- Sibling subtree (conformance testing): [`../conformance/README.md`](../conformance/README.md)
- Spec: [`../../spec/`](../../spec/)
- Master changelog: [`../../README.md`](../../README.md)
