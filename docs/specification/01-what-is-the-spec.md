# 01 — What Is the MeTTa Specification?

This file orients you to the **MeTTa Language Specification**
at `../../spec/`: what it is, what it is **not**, what its
parts are, and what it is for.

If you arrived here through the top-level
[`docs/README.md`](../README.md) and are about to start reading
the spec, this is the right place to begin. After reading
this file, the natural next step is
[`02-reading-paths.md`](02-reading-paths.md), which gives you a
concrete reading sequence tailored to your role.

---

## 1.1 What the spec IS

The **MeTTa Language Specification** is a normative
description of the MeTTa programming language as implemented by
**hyperon-experimental** (HE) at commit `3f76dc46`,
corresponding to the `MeTTa HE 0.2.10` release.

Three things make it a *spec* (and not a tutorial, paper, or
design document):

1. **It is normative.** Most paragraphs, rules, and tables in
   `spec/01-lexical.md` through `spec/21-concurrency.md` (and in
   appendices A–C) describe behaviours that conforming
   implementations *must* exhibit. The conformance class is
   spelled out in `spec/00-preamble.md §0.3`.

2. **It is formal.** Semantics are given as **inference rules**
   in **Structural Operational Semantics** (SOS) style. Take
   matching, for example. The spec does not say "the matcher
   recursively traverses both atoms and accumulates bindings"
   (a tutorial would). It says (paraphrasing for orientation;
   the actual rules use Unicode notation):

   ```
                                                       (M-SYM-SYM-EQ)
   ────────────────────────────────────────────────────────
                       s ≈ s ⊣ ε
   ```

   That is, the symbol `s` matches the symbol `s` with the
   empty bindings `ε`. There are similar rules for variable
   matching (`M-VAR-ANY`), expression matching by component-
   wise unification (`M-EXPR-EXPR`), grounded-atom matching
   (`M-GND-DEFAULT`, `M-GND-CUSTOM`), failures (`M-SYM-SYM-NEQ`),
   and so on. Together the rules form an inductive definition
   of the **matching judgment** `a ≈ b ⊣ θ`. Implementations
   must agree with the rules; how they agree is up to them.

3. **It is pinned.** The spec is tied to one specific HE
   commit (`3f76dc46`). When HE evolves, the spec does not
   automatically follow. This is deliberate — it gives the spec
   a stable anchor that other implementations can target and
   reason about, even when HE itself is changing.

A reader who has these three things in mind — *normative*,
*formal*, *pinned* — will find every other spec convention
flowing naturally from them.

---

## 1.2 What the spec IS **NOT**

Equally important to what the spec is, is what it is not.
Avoiding the wrong reading frame saves time:

- **Not a tutorial.** It does not teach MeTTa. It assumes you
  already know basic syntax (S-expressions, `!` for evaluating
  a directive, `$x` for variables) and have probably written a
  few small MeTTa programs already. Tutorials live in the
  hyperon-experimental repository.
- **Not a textbook.** It does not motivate design choices
  (e.g. "why is matching multi-valued?", "why does `eval` differ
  from `evalc`?"). Some motivation appears in `spec/D-metamathematics.md`
  and elsewhere in the appendices, but the bulk of the document
  is *what*, not *why*.
- **Not a design defence.** Where the spec disagrees with HE's
  current behaviour, it documents the disagreement (`spec/E-source-map.md
  §E.9`) but does not litigate the choice; it states the rule
  and moves on.
- **Not a research paper.** The spec is not a vehicle for novel
  semantic theory. It draws on standard tools (SOS, bidirectional
  typing, observational equivalence) that are well-attested in
  the literature; the citations are bookkeeping, not a
  contribution.

**Practical consequence.** If a section feels too dense, the
right response is usually to consult this `docs/`-tree's chapter
map ([`04-chapter-map-01-21.md`](04-chapter-map-01-21.md)) for an
informal pre-summary, then go back to the spec for the formal
detail. The chapter map is *not* normative; treat it as
companion prose.

---

## 1.3 The Normative ([N]) / Informative ([I]) distinction

The spec marks every paragraph (often implicitly) as either
**normative** or **informative**. The convention is given in
`spec/00-preamble.md §0.2`:

- **[N] Normative.** A conforming implementation must exhibit
  the specified behaviour.
- **[I] Informative.** Provided for understanding, rationale,
  historical context, or cross-reference. Not binding on
  implementations.

**Defaults.** Unlabelled text in the *semantic content
sections* (§01–§21, Appendix A–C) is normative. Unlabelled
text in *rationale / appendix sections* (Appendix D, E, F, G)
is informative. Examples are informative unless explicitly
marked "Normative example".

### Why the distinction matters

Consider the section on chains (`spec/06-kernel-semantics.md
§6.6`). It contains:

- A formal SOS rule for `chain` reduction. **Normative.** An
  implementation that does not match the rule is non-conforming.
- A prose paragraph explaining why `chain` differs from
  `function`. **Informative.** An implementation may understand
  this differently, or skip it entirely, without affecting
  conformance.
- An example showing `(chain (eval (+ 1 2)) $r ($r $r))` reducing
  step-by-step. **Informative** by default — *unless* the example
  is explicitly labelled "Normative example", in which case the
  exact step sequence (or its observational image) is binding.

A reader who confuses `[I]` with `[N]` will overconstrain their
implementation; a reader who confuses `[N]` with `[I]` will
under-constrain it. Both errors are common and both are
spotted by checking the section's preamble for the implicit
default.

### Worked illustration

Take `spec/04-matching.md §4.3`. The chapter is in the
semantic-content range (§01–§21), so unlabelled paragraphs
default to **normative**. The section opens:

> **§4.3 The matching judgment** `a ≈ b ⊣ θ`. Defined
> inductively by the rules `M-SYM-SYM-EQ`, `M-SYM-SYM-NEQ`,
> `M-VAR-ANY`, ... [continues].

Every word of that opening — every rule it lists, every side
condition it imposes — is normative. An implementation that
omits one of the listed rules is non-conforming.

Later in the chapter, a prose subsection labelled `[I]` explains
*why* matching is multi-valued (custom matchers may produce
multiple alternatives). That paragraph is informative; an
implementation that arrives at the same multi-valued semantics
through a different rationale is fully conforming.

---

## 1.4 What is in the spec

```
spec/
├── 00-preamble.md         scope, audience, notation, version
├── 01-lexical.md          tokens, comments, whitespace
├── 02-syntax.md           parse trees and directives
├── 03-atoms.md            four atom kinds, α-equivalence
├── 04-matching.md         ★ pattern matching, bindings (load-bearing)
├── 05-spaces.md           atomspace API
├── 06-kernel-semantics.md ★ kernel SOS (load-bearing)
├── 07-interpreter.md      ★ top-level interpreter SOS
├── 08-type-system.md      bidirectional typing
├── 09-modules.md          module system, pragmas
├── 10-runner.md           top-level event loop
├── 11-stdlib-core.md      stdlib: control flow
├── 12-stdlib-atoms.md     stdlib: atom manipulation
├── 13-stdlib-arithmetic.md stdlib: arithmetic
├── 14-stdlib-space.md     stdlib: space operations
├── 15-stdlib-debug.md     stdlib: debug, assertions
├── 16-stdlib-strings.md   stdlib: strings
├── 17-builtin-modules.md  random, fileio, json, das, catalog
├── 18-grounded-ffi.md     FFI contract for grounded atoms
├── 19-bisimilarity.md     ★ observational equivalence
├── 20-conformance.md      conformance test framework
├── 21-concurrency.md      concurrency sub-profiles
├── A-bnf-grammar.md       (normative) BNF
├── B-reserved-symbols.md  (normative) symbol catalogue
├── C-errors.md            (normative) error taxonomy
├── D-metamathematics.md   (informative) theorems with proof sketches
├── E-source-map.md        (informative) HE source map + discrepancies
├── F-glossary.md          (informative) glossary
├── G-denotational-semantics.md (informative) parallel formulation
└── H-stdlib-metta.md      (normative) bundled stdlib.metta
```

The ★ markers mirror the `★` density-marker convention from
`spec/00-preamble.md §0.5.5`: those four sections (§04, §06,
§07, §19) are dense and load-bearing. Most readers should not
attempt to skip them.

[`05-appendix-map-A-H.md`](05-appendix-map-A-H.md) walks each
appendix in detail; [`04-chapter-map-01-21.md`](04-chapter-map-01-21.md)
walks each numbered chapter.

---

## 1.5 Three audiences

The spec is explicit about its audiences (`spec/00-preamble.md
§0.1`):

- **Language theorists** — researchers reasoning about MeTTa's
  semantics. Primary content: §04 (matching), §06 (kernel SOS),
  §08 (typing), §19 (bisimilarity), Appendix D (metamathematics),
  Appendix G (denotational semantics).

- **Bisimilarity-checker implementers** — engineers verifying
  that an alternative MeTTa implementation matches HE.
  Primary content: §06 (kernel SOS), §19 (observational
  equivalence), §20 (conformance).

- **MeTTa-implementation engineers** — engineers building a
  MeTTa runtime. Primary content: §11–§16 (stdlib catalogue),
  §18 (FFI contract), §09 (modules), §10 (runner).

Each audience has a tailored **workflow file** in this
subtree:

- Theorists → [`09-theorist-workflow.md`](09-theorist-workflow.md)
- Bisim-checkers → [`10-conformance-checker-workflow.md`](10-conformance-checker-workflow.md)
- Implementers → [`08-implementer-workflow.md`](08-implementer-workflow.md)

If you do not yet know which audience you are, read
[`02-reading-paths.md`](02-reading-paths.md) next; it walks
through the three paths so you can choose the most useful one.

---

## 1.6 Why the spec is dense

The spec is dense because it is written for **mechanical
checking**: every rule it states must be unambiguous enough that
a computer (the Rocq mechanization, in particular) can decide
whether a given derivation conforms.

Dense formality is the cost; mechanical checkability is the
benefit. The benefits include:

- **Bisimilarity proofs.** An alternative implementation can be
  proven bisimilar to HE *mechanically*, by encoding its
  semantics in Rocq and discharging four proof obligations
  (R.1–R.4). See `../verification/`.

- **Conformance testing.** The 463 tests in `../../conformance/`
  are an empirical sampling of conformance, finite but
  systematic, validated by a Python harness. See
  `../conformance/`.

- **Cross-implementation portability.** A MeTTa program written
  against the spec runs the same on any conforming
  implementation, modulo declared sub-profile and feature
  gates.

- **Stable semantics.** When HE is patched, the spec does not
  silently change. The pinning prevents semantic drift in
  downstream implementations.

The cost — density — is what the rest of this `docs/` subtree
exists to ease. Each of the following files is a piece of
prose that is *not* in the spec, by design, because the spec
must remain terse to remain checkable.

---

## 1.7 Spec-3.0.4 overview

As of this writing, the spec is at version **3.0.4**, released
2026-04-27. Per the version policy in
`spec/00-preamble.md §0.4`:

- **MAJOR** version bumps (e.g. `2.x → 3.0`) are *breaking*: a
  previously-conforming implementation may stop conforming.
- **MINOR** version bumps (e.g. `3.0 → 3.1`) are *strictly
  additive*: new sections, new tests, new profiles.
- **PATCH** version bumps (e.g. `3.0.3 → 3.0.4`) are
  *non-breaking*: clarifications, typo fixes, notation
  adjustments.

The `3.0.4` PATCH release captured the result of an audit
comparing the spec against HE at commit `3f76dc46`; some prose
was tightened and the kernel configuration's module-context
component was moved from the kernel layer to the runner layer
(making the kernel config a 3-tuple instead of a 4-tuple). The
master `../../README.md` documents this in detail; the changes
do not alter the set of conforming implementations.

For a practical reader, the spec version and the HE commit are
the two pieces of information that fix what "MeTTa" means in
this document. Both are recorded at the top of
`spec/00-preamble.md`.

---

## 1.8 What to read next

- If you have a role in mind (theorist / implementer /
  conformance-checker / spec maintainer): go to
  [`02-reading-paths.md`](02-reading-paths.md).

- If you want to understand the spec's notation before reading
  any section: go to
  [`03-spec-conventions.md`](03-spec-conventions.md). This is
  the most important file in the subtree and is a hard
  prerequisite for the chapter and appendix maps.

- If you want a high-level summary of every numbered chapter:
  go to [`04-chapter-map-01-21.md`](04-chapter-map-01-21.md).

- If you want to know how the spec is versioned, who can
  propose changes, and how discrepancies with HE are handled:
  go to [`11-versioning-and-extension.md`](11-versioning-and-extension.md).
