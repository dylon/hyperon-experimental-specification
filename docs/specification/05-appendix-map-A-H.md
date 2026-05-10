# 05 — Appendix Map of A–H

The spec has eight appendices, three normative and five
informative. They serve different roles: some are catalogues
to consult on demand, some are theory chapters to read once,
and one (Appendix H) is a verbatim copy of HE source code that
implementations must agree with.

This file gives a one-paragraph-to-half-page summary of each.
The conventions and the [N] / [I] distinction referenced below
are defined in [`03-spec-conventions.md`](03-spec-conventions.md).

---

## Appendix A — BNF Grammar [`spec/A-bnf-grammar.md`]

**Status.** Normative.

**What it is.** A condensed Backus–Naur Form grammar distilled
from §01 (lexical) and §02 (syntax). Lexer grammar and parser
grammar are given separately, with character classes,
tokeniser interaction, precedence and associativity, bracket
matching, and known parsing ambiguities all called out.
Section A.10 gives example parses.

**When to consult.** When implementing a parser; when
disputing the syntactic well-formedness of a program; when
formalising parse trees in mechanisations.

**Relationship to chapters.** Appendix A is the *condensed*
form of §01 + §02. The chapters are the prose+rule
treatment; this appendix is the BNF condensation. They must
agree; if they disagree, treat both as buggy and file a
discrepancy.

**Common pitfall.** Forgetting that the lexer grammar and
parser grammar are *separated* by tokenisation; the parser
grammar's terminals are tokens, not characters.

---

## Appendix B — Reserved Symbols [`spec/B-reserved-symbols.md`]

**Status.** Normative.

**What it is.** A catalogue of every symbol the spec
reserves: kernel instructions (`eval`, `chain`, `unify`, …),
type-level (`Type`, `%Undefined%`, function arrow, …), special
results / errors (`Error`, `Empty`, …), top-level directives
(`!`, `=`, `:`, `import!`, …), stdlib operation names (every
function in §11–§16), builtin-module operations
(§17), and informational reserved-but-unused symbols.
Concludes with B.8: an index that maps each symbol to the
section that defines it.

**When to consult.** When implementing a tokeniser or parser
("what should this symbol do?"); when authoring a conformance
test ("is this an internal helper?"); when extending the
spec ("am I about to clash with a reserved name?").

**Relationship to chapters.** Every symbol introduced in
§06–§17 must be listed here; the verification harness's
`symbol-coverage.sh` script catches drift. Section B.7
("reserved but unused") flags identifiers that are pre-
allocated for future expansion and currently have no defined
behaviour.

**Common pitfall.** Treating a name like `_helper` as
reserved. The spec's convention (§20.2.1) is that
underscore-prefixed names are *internal helpers* and explicitly
excluded from conformance testing; vendors must not depend on
their behaviour.

---

## Appendix C — Error Taxonomy [`spec/C-errors.md`]

**Status.** Normative.

**What it is.** A catalogue of every `Error` atom pattern
that conforming implementations may emit. Each entry gives the
shape (e.g. `(Error <atom> BadType)`), the conditions under
which it is produced, the spec section that mandates it, and
example tests. Covers `BadType`, `BadArgType`,
`IncorrectNumberOfArguments`, `StackOverflow`, `NoReturn`, and
the runtime-error suite (`DivisionByZero`,
`UnsignedIntegerIsExpected`, `RangeIsEmpty`, …).

**When to consult.** Continuously, while implementing
operations. Each operation in §11–§16 ends with an *Errors*
field that lists the patterns the operation may produce; the
catalogue here is the cross-reference target.

**Relationship to chapters.** The chapters define *when*
errors arise; Appendix C defines *which* error atoms are
emitted and *what shape* they have.

**Common pitfall.** Emitting an `(Error … <free text>)` atom
with a string. The spec mandates an error *atom* (the second
slot is a symbol or expression atom from this catalogue), not
a string. A string-shaped error is a conformance failure even
if the prose message is reasonable.

---

## Appendix D — Metamathematics [`spec/D-metamathematics.md`]

**Status.** Informative.

**What it is.** Properties (theorems with proof sketches)
that hold of the spec's semantics: D.1 *Determinism modulo
permutation* (any two terminating runs of the same program in
the same space yield equal observation multi-sets), D.2
*Plan-order independence* (the kernel's LIFO scheduling is
observationally interchangeable with any well-founded
scheduler), D.3 *Turing-completeness* (the kernel encodes
every Turing machine), D.4 *Confluence* (informative; relies
on Newman's lemma + local confluence), D.5 *Type-system
soundness, restricted* (preservation and progress under
constraints), D.6 *Decidability of matching*, D.7
*Mechanisation status* (which D.x are mechanised in
`../../mechanization/`), and D.8 *Open questions*.

**When to consult.** When you need to *cite* a property of
MeTTa. When deciding what guarantees an implementation can
piggy-back on. When reading the Rocq mechanization (most of
its "downstream consumer" theorems are listed here).

**Relationship to chapters.** Appendix D's theorems are
*consequences* of the normative semantics in §04, §06, §07,
§08, §19. They are not extensions and they do not impose new
requirements on implementations.

**Common pitfall.** Treating D.1–D.8 as normative
requirements. They are *theorems about* the spec, not
*requirements on* implementations. If your implementation
agrees with §06's small-step SOS, D.1 follows automatically;
you do not need to engineer for it directly.

---

## Appendix E — Source Cross-Reference [`spec/E-source-map.md`]

**Status.** Informative.

**What it is.** A bidirectional mapping between spec sections
and HE source code:

- E.1: forward map (each spec section → HE file + primary
  function names).
- E.2: reverse index (HE function → spec section).
- E.3–E.8: secondary mappings — constants, stdlib MeTTa
  definitions, tokenizer entries, builtin modules, test files,
  Python bindings.
- **E.9: Known discrepancies log.** As of spec-3.0.4, ~11
  divergences between spec and HE behaviour at commit
  `3f76dc46`, classified per entry as either "spec bug — fix
  spec" or "HE bug — fix HE upstream". This is the canonical
  record of "where does spec disagree with HE".
- E.10: coordination procedure for spec / HE evolution.

**When to consult.** When porting a feature from HE to your
runtime ("what is the canonical implementation?"). When
debugging a divergence ("is this a known issue?"). When
proposing a spec change that depends on HE alignment.

**Relationship to chapters.** Appendix E is *not* a substitute
for reading the chapters; the chapter is the authoritative
specification, and Appendix E points at HE for *concrete
reference*, not authority. Where they disagree, the chapter
wins and the discrepancy is noted in E.9.

**Common pitfall.** Treating HE's behaviour as the spec.
When E.9 logs an HE bug, the spec mandates the *spec*
behaviour, not HE's. Conformance tests test against the spec
(they may include `expected_failures` for HE specifically; see
[`../conformance/`](../conformance/)).

---

## Appendix F — Glossary [`spec/F-glossary.md`]

**Status.** Informative.

**What it is.** Alphabetical reference of ~80 terms used in
the spec. Each entry gives a concise definition and a pointer
to the section that introduces the term formally. Terms
include `α-equivalence`, `Atom`, `Atomspace`, `Bindings`,
`BindingsSet`, `Bisimilarity`, `Configuration`, `Custom matcher`,
…through `Variable`, `Whitespace`.

**When to consult.** Continuously, especially during a first
read of the spec. The glossary is the right place to verify
your understanding of a term without re-reading the chapter
that introduces it.

**Relationship to chapters.** Cross-reference only. The
glossary is not an authoritative definition; if a glossary
entry disagrees with the chapter that defines the term, the
chapter wins.

**Pedagogical note.** This subtree's
[`glossary.md`](glossary.md) cross-references Appendix F for
spec-level terms; it adds *only* terms specific to using the
spec (e.g. "reading path", "audience") that Appendix F does
not cover.

---

## Appendix G — Denotational Semantics [`spec/G-denotational-semantics.md`]

**Status.** Informative throughout.

**What it is.** A parallel **denotational** model of the
kernel (§06). Where §06 gives a small-step SOS, Appendix G
gives semantic domains and equations expressing the same
operational behaviour as a list-state monad. Sections:

- G.1: scope (sub-profile ST, kernel + top-level bridge).
- G.2: semantic domains (`D_Atom`, `D_VarID`, `D_Binding`,
  `D_BindingSet`, `D_Space`, `D_Config`).
- G.3: equations for the 13 kernel ops.
- G.4: top-level lifting `[[·]]_top`.
- G.5: **adequacy theorem** — denotational and operational
  agree on all observable behaviour.
- G.6: mechanisation hints.
- G.7: CPS reformulation.
- G.8: future work (concurrency, full interpreter).

**When to consult.** When equational reasoning is more
ergonomic than rule induction (e.g. compositional proofs,
program transformations). When mechanising adequacy in Rocq
(`../../mechanization/Adequacy.v`).

**Relationship to chapters.** Appendix G is **not normative**.
It is a parallel formulation that agrees with §06 on observable
behaviour (the adequacy theorem), but it is not a separate
requirement. Implementations are judged against §06's
operational semantics, not against Appendix G.

**Common pitfall.** *Implementing* the denotational equations
literally and ending up with a list-state monad runtime, then
discovering that §06 takes precedence. Appendix G is a *model*,
not a recipe. Implementations are not required to agree with
the equational structure; they are required to agree with the
operational behaviour.

---

## Appendix H — Bundled `stdlib.metta` [`spec/H-stdlib-metta.md`]

**Status.** Normative.

**What it is.** A verbatim copy of HE's `lib/src/metta/runner/
stdlib/stdlib.metta` file (1,499 lines as of spec-3.0.4).
Sections:

- H.0: normative preamble (a conforming implementation must
  load this file as the standard library, byte-for-byte
  equivalent).
- H.1: source provenance (HE commit, file path).
- H.2: drift policy (process for proposing changes when HE
  evolves).
- H.3: bundled source itself, with line numbers.

**When to consult.** When implementing the stdlib (most ops in
§11–§16 are MeTTa-defined here, not Rust-grounded).

**Relationship to chapters.** Each operation in §11–§16
references its own H.3 line range when it is MeTTa-defined.
The chapters give the per-op contract (signature, errors,
examples); the appendix gives the actual code.

**Common pitfall.** Re-implementing stdlib operations in your
host language when they are MeTTa-defined here. Most stdlib
operations require *no* host-side code; they are loaded as
MeTTa source at runtime. Implementing in the host introduces
divergence risk and breaks the H.2 drift policy.

---

## Summary table

| Appendix | Title                       | Status      | Length         | Read once / consult on demand |
|----------|-----------------------------|-------------|----------------|-------------------------------|
| A        | BNF Grammar                 | Normative   | ~321 lines     | Read once (parser authors)    |
| B        | Reserved Symbols            | Normative   | ~469 lines     | Consult on demand             |
| C        | Error Taxonomy              | Normative   | ~564 lines     | Consult on demand             |
| D        | Metamathematics             | Informative | ~256 lines     | Read once (theorist)          |
| E        | HE Source Map               | Informative | ~610 lines     | Consult on demand             |
| F        | Glossary                    | Informative | ~544 lines     | Consult on demand             |
| G        | Denotational Semantics      | Informative | ~685 lines     | Read once (theorist)          |
| H        | Bundled `stdlib.metta`      | Normative   | ~1,499 lines   | Consult on demand (impl.)     |

---

## What to read next

- **You want to know how profiles work.** Go to
  [`06-conformance-profiles.md`](06-conformance-profiles.md).

- **You want a concrete implementation workflow.** Go to
  [`08-implementer-workflow.md`](08-implementer-workflow.md).

- **You want to understand the mapping to HE source.** Read
  Appendix E directly.

- **You want a worked walk through a stdlib op.** Go to
  [`examples/reading-a-stdlib-op.md`](examples/reading-a-stdlib-op.md).
