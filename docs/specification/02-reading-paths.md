# 02 — Reading Paths Through the Spec

The MeTTa spec is 28 markdown files and ~17,400 lines. Reading
it linearly takes ten or more hours and most readers do not
need to read it linearly. This file gives you three concrete,
role-tailored **reading paths** — a sequence of sections plus a
time budget — and points out the most common pitfalls when
straying from them.

If you have not yet read [`01-what-is-the-spec.md`](01-what-is-the-spec.md),
do so first; it explains the [N] / [I] distinction and the
spec's structure, both of which are assumed below.

---

## 2.1 Picking a path

Three audiences are explicitly named in `spec/00-preamble.md
§0.1`:

| Audience                          | Primary question                                                  | Path |
|-----------------------------------|-------------------------------------------------------------------|------|
| **Theorist / researcher**         | "What does MeTTa *mean*, formally?"                               | A    |
| **Implementation engineer**       | "How do I build a runtime that conforms?"                         | B    |
| **Conformance checker / QA**      | "How do I declare and validate conformance?"                      | C    |

If you are a **spec author / maintainer** — proposing changes,
reviewing PRs, syncing with HE — see
[`11-versioning-and-extension.md`](11-versioning-and-extension.md).
The three paths below cover everyone else.

---

## 2.2 Path A — Theorist

**Goal.** Understand MeTTa's formal semantics and the proof
infrastructure built around it.

**Sequence.**

```
§00  preamble (notation, conformance classes)
 ↓
§03  atoms (4 kinds + α-equivalence)
 ↓
§04  matching ★         ← the load-bearing prerequisite
 ↓
§06  kernel SOS ★       ← the small-step semantics
 ↓
§08  type system        ← bidirectional typing
 ↓
§19  bisimilarity ★     ← observational equivalence (≈_obs)
 ↓
Appendix D  metamathematics   (theorems with proof sketches)
 ↓
Appendix G  denotational semantics  (alternative formulation)
 ↓
mechanization/    ← the Rocq formalisation; see ../verification/
```

**Time budget.** ~12–16 hours of focused reading for the
sequence above; double that to reach mastery, including reading
the Rocq mechanization.

**Why this order.**

- **§04 before §06**: kernel rules invoke matching at every
  step. Reading §06 before §04 is a guaranteed source of
  confusion. The chapter introduces α-equivalence,
  BindingsSets, the merge operation `⊕`, and the matching
  judgment `a ≈ b ⊣ θ` — all of which §06 uses freely.
- **§08 before §19**: bisimilarity is defined on the
  *observable* behaviour of programs, which depends on the
  type system's runtime checks (e.g. `(Error _ BadType)`
  emission).
- **Appendix D before Appendix G**: §D is informal proof
  sketches; §G is a parallel denotational formulation. Reading
  §G first works, but §D is a much gentler on-ramp.

**Sibling subtrees.** After Appendix G, the natural next stop
is `../verification/` for the Rocq mechanization. Start with
[`../verification/02-theoretical-foundations.md`](../verification/02-theoretical-foundations.md).

---

## 2.3 Path B — Implementation engineer

**Goal.** Build a MeTTa runtime that conforms to the spec.

**Sequence.**

```
§00  preamble (notation, conformance classes)
 ↓
§01  lexical              ← parser tokens
§02  syntax               ← parse trees, directives
 ↓
§03  atoms                ← runtime values
§04  matching ★           ← the matcher's contract
§05  spaces               ← atomspace API
 ↓
§06  kernel SOS ★         ← interpreter inner loop
§07  top-level interpreter ← the metta() function
 ↓
§09  modules
§10  runner
 ↓
§11–§16  stdlib           ← per-op semantics for the standard library
 ↓
§17  builtin modules      ← random, fileio, json, das, catalog
§18  grounded FFI         ← contract for host-side atoms
 ↓
Appendix C  errors        ← every Error atom you may emit
 ↓
conformance/              ← run T01–T07 against your runtime
 ↓
verification/run-conformance.py  ← the harness
```

**Time budget.** ~25–35 hours of focused reading to reach
implementation readiness for the **Kernel** profile;
~50+ hours to reach **Full** profile readiness.

**Why this order.**

- **Lexical and syntax first.** You need a parser before
  anything observable. §01 fixes the token grammar; §02 fixes
  the parse-tree shape and directive disposition.
- **Atoms before matching.** §03 introduces the four atom
  kinds and the variable-ID protocol that §04 unifies over.
- **Matching before kernel.** Same reason as path A.
- **Kernel before top-level.** The top-level interpreter
  (`spec/07-interpreter.md`) is a thin layer atop the kernel; if
  you do not yet have the kernel rules, the top-level rules will
  not parse.
- **Stdlib last (within Core).** Each stdlib operation either
  reduces to kernel operations (so its "spec" is its definition
  in `spec/H-stdlib-metta.md` plus the kernel rules), or is
  grounded in the host (so its spec is a per-op template, given
  in §11–§16). Either way, you want the kernel and the type
  system in hand before tackling the catalogue.
- **Errors at the end.** Implementations invariably need to
  iterate on error emission *after* a working core. Reading
  Appendix C first will frustrate you; reading it after you
  have a working `(eval (+ 1 2))` will save you debugging time.

**Sibling subtrees.** After §18, switch to
`../conformance/` to learn the harness and the test corpus,
starting with [`../conformance/03-test-format.md`](../conformance/03-test-format.md).

---

## 2.4 Path C — Conformance checker

**Goal.** Validate that an existing runtime is conformant; or
declare conformance for a runtime someone else built.

**Sequence.**

```
§00  preamble  (conformance classes, sub-profiles)
 ↓
§19  bisimilarity ★         ← what conformance means observably
 ↓
§20  conformance            ← the test framework
 ↓
§21.2  concurrency sub-profiles ← if your target is MT
 ↓
docs/conformance/           ← this docs subtree
 ↓
verification/run-conformance.py   ← the harness CLI
 ↓
conformance/T01–T08         ← the test corpus
```

**Time budget.** ~6–10 hours to declare and run a Kernel
profile; double that for Full + MT-Shared.

**Why this order.**

- **§19 before §20.** Conformance is defined operationally as
  observational equivalence with HE. You cannot interpret a test
  failure (or a bindings-set mismatch) without the §19 rules
  about what counts as an "observation".
- **§21.2 only if MT.** Most implementations declare
  sub-profile **ST** (single-threaded), in which case §21 is
  not on the critical path. Single-threaded implementations
  satisfy §21 trivially.

**Sibling subtree.** After §21.2 (or after §20 if you are ST),
switch to `../conformance/` for the harness and test-corpus
walk-throughs.

---

## 2.5 Common pitfalls

The following errors are observed often enough that they are
worth flagging explicitly:

### Pitfall 1 — Skipping §00 conventions

Symptom: you encounter `a ≈ b ⊣ θ` or `⟨P, F, Σ⟩` in §06 and
have no idea what the symbols mean. Fix: read
`spec/00-preamble.md §0.5` before any other section.
Better still, read
[`03-spec-conventions.md`](03-spec-conventions.md) in this
subtree, which expands every §0.5 convention with worked
examples.

### Pitfall 2 — Reading §06 before §04

Symptom: every kernel rule's premise contains matching
judgments and merge-of-BindingsSets premises that you do not
recognise. Fix: read §04 first, fully. §04 is the densest
chapter in the spec (~1,228 lines); budget 2–3 hours for it
on its own.

### Pitfall 3 — Treating Appendix G (denotational) as normative

Symptom: you implement the denotational equations literally,
end up with a list-state monad runtime, and later discover
that §06 (operational, **normative**) takes precedence. Fix:
Appendix G is **informative** by default. The operational
semantics in §06 is the conformance contract. Appendix G is a
parallel formulation that is *equally expressive on observable
behaviour* (under sub-profile ST) but is not what an
implementation is judged against.

### Pitfall 4 — Treating Appendix D (theorems) as normative

Symptom: you assume that every theorem in §D is binding, and
derive too-strong properties about your runtime. Fix: §D is
informative. Its theorems are *consequences* of the normative
semantics, not extensions to it. Examples: D-DET-MOD-PERM
(determinism modulo permutation), D-PLAN-ORDER (plan-order
independence). These are theorems *about* spec behaviour, not
new requirements.

### Pitfall 5 — Confusing the kernel `eval` with the top-level `metta()`

Symptom: you read §06 and try to handle everything at the
kernel level, including type-driven dispatch. Fix: §06 is the
**kernel**. §07 is the **top-level interpreter**, which is a
distinct layer that wraps the kernel and adds bidirectional
typing, applicative-order evaluation, and the directive
dispatch. Most user programs are evaluated through §07's
`metta()`, which calls into §06 for individual reduction
steps.

### Pitfall 6 — Skipping `spec/H-stdlib-metta.md`

Symptom: you implement §11 control-flow operations from
scratch, and discover later that the spec includes verbatim
the bundled `stdlib.metta` from HE — which means most
operations are MeTTa-defined (in `spec/H-stdlib-metta.md`)
rather than Rust-grounded. Fix: read Appendix H alongside
§11–§16. Operations whose §11–§16 entry references
`stdlib.metta` are defined as MeTTa code; you implement them by
implementing the kernel and loading `stdlib.metta` at runtime,
not by re-implementing each op as a Rust grounded function.

### Pitfall 7 — Reading §21 before declaring sub-profile

Symptom: you read all 750 lines of §21 expecting to implement
MT-Shared, then realise your runtime is single-threaded and
you needed only §21.2. Fix: §21 is sub-profile-gated. ST-only
implementations need §21.2 (the sub-profile classification) and
nothing else. Read §21 in full only if you are committing to
MT-Shared, MT-Snapshot, or MT-Partitioned.

---

## 2.6 If you only have N hours

If you cannot give the spec 25+ hours, here are tighter
selections.

### 2.6.1 If you have **1 hour**

Read `spec/00-preamble.md` (notation, conformance classes,
audiences) plus this subtree's
[`04-chapter-map-01-21.md`](04-chapter-map-01-21.md) (the
chapter-by-chapter informal map). At the end of one hour you
will know what is in the spec, who it is for, and which
chapters are dense. You will not be able to write or verify a
single semantic rule, but you will know where to look for any
question about MeTTa.

### 2.6.2 If you have **4 hours**

Add `spec/03-atoms.md`, `spec/04-matching.md` (the dense one;
budget 2 hours just for this), and `spec/06-kernel-semantics.md
§§6.1–6.4` (configuration shape, eval, chain). You will
understand atoms, matching, and the basic kernel reduction
loop. You can hand-trace small MeTTa programs at the kernel
level. You cannot build an interpreter.

### 2.6.3 If you have **16 hours**

Add the rest of §06, all of §07 (top-level interpreter), §08
(types, glanced), §11 (stdlib core, glanced), §19 (bisim
definition), and the conformance test format
(`conformance/README.md`). You will be able to read most spec
sections without stalling, and to run the conformance harness
against an existing runtime. You cannot yet write a runtime.

### 2.6.4 If you have **40 hours**

This is roughly enough to implement the **Kernel** profile.
Cover path B in full plus §07 carefully and Appendix C end
to end. At 40 hours of *reading*, you will spend another 80–200
hours of *coding*; budget accordingly.

---

## 2.7 Reader-paths diagram

A composite of the three paths, showing where they branch and
re-converge:

```
                          ┌─────────────────┐
                          │   §00 preamble  │  (everyone)
                          │  notation, [N], │
                          │  audiences,     │
                          │  versioning     │
                          └────────┬────────┘
                                   │
            ┌──────────────────────┼─────────────────────┐
            │                      │                     │
            ▼                      ▼                     ▼
       Path A                 Path B               Path C
      Theorist            Implementer        Conformance-checker
            │                      │                     │
   §03 atoms                 §01 lex            §19 bisim ★
   §04 match ★               §02 syntax         §20 conform
   §06 kernel ★              §03 atoms          §21.2 sub-profile
   §08 types                 §04 match ★              │
   §19 bisim ★               §05 spaces               │
   §D theorems               §06 kernel ★             │
   §G denot.                 §07 metta()              │
   mechanization             §09 modules              │
                             §10 runner               │
                             §11–§16 stdlib           │
                             §17 builtin              │
                             §18 FFI                  │
                             §C errors                │
                                   │                  │
                                   ▼                  ▼
                          ┌─────────────────────────────────┐
                          │ ../conformance/  (harness docs) │
                          │ ../verification/ (Rocq docs)    │
                          └─────────────────────────────────┘
```

---

## 2.8 What to read next

- **You want to understand notation.** Go to
  [`03-spec-conventions.md`](03-spec-conventions.md).

- **You want chapter-by-chapter summaries.** Go to
  [`04-chapter-map-01-21.md`](04-chapter-map-01-21.md).

- **You want appendix-by-appendix summaries.** Go to
  [`05-appendix-map-A-H.md`](05-appendix-map-A-H.md).

- **You picked a workflow.** Go to
  [`08-implementer-workflow.md`](08-implementer-workflow.md),
  [`09-theorist-workflow.md`](09-theorist-workflow.md), or
  [`10-conformance-checker-workflow.md`](10-conformance-checker-workflow.md).
