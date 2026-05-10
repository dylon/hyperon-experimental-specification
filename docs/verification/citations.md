# Citations

This file is the single source of truth for all bibliographic
references used across `docs/verification/`. Each entry below has
been spot‑checked against Crossref or the publisher's catalogue;
DOIs are present where verifiable, ISBNs otherwise.

When citing in another file, use the inline parenthetical short‑form
(e.g. `(Newman 1942)`) and link to the full entry here.

---

## Foundational citations (used throughout the docs)

### Park 1981 — Bisimulation theory

**David Park.** *Concurrency and Automata on Infinite Sequences.*
In *Theoretical Computer Science: 5th GI-Conference, Karlsruhe,
March 23–25, 1981, Proceedings*, edited by Peter Deussen,
pp. 167–183. Lecture Notes in Computer Science, vol. 104.
Berlin/Heidelberg: Springer-Verlag, 1981.

- **DOI:** [`10.1007/BFb0017309`](https://doi.org/10.1007/BFb0017309)

The first formal definition of bisimulation as a coinductive
relation. Used in `02-theoretical-foundations.md` as the primary
citation for the simulation framework underlying R.1–R.4.

### Milner 1989 — CCS bisimulation

**Robin Milner.** *Communication and Concurrency.* Prentice Hall
International Series in Computer Science. New York: Prentice Hall,
1989.

- **ISBN:** 0-13-115007-3

Standard reference for strong/weak bisimulation in process calculi.
Used in `02-theoretical-foundations.md` for the strong-vs-weak
distinction and the relationship between bisimulation and observable
equivalence.

### Sangiorgi 2011 — Bisimulation reference textbook

**Davide Sangiorgi.** *Introduction to Bisimulation and Coinduction.*
Cambridge: Cambridge University Press, 2011.

- **ISBN:** 978-1-107-00363-7

Modern textbook treatment of bisimulation and coinductive proof
techniques. Used in `02-theoretical-foundations.md` as the
recommended further-reading entry point.

### Plotkin 1981 / 2004 — Structural Operational Semantics

**Gordon D. Plotkin.** *A Structural Approach to Operational
Semantics.* Technical Report DAIMI FN-19, Computer Science
Department, Aarhus University, 1981. Reprinted in
*The Journal of Logic and Algebraic Programming* **60–61**
(2004), pp. 17–139.

- **DOI (2004 reprint):** [`10.1016/j.jlap.2004.05.001`](https://doi.org/10.1016/j.jlap.2004.05.001)

The foundational paper introducing SOS as a meta-language for
operational semantics. Used in `02-theoretical-foundations.md` and
`03-mechanization-tour.md` as the basis for the inductive
small-step relation `step : config → config → Prop` in
`mechanization/Kernel.v`.

### Plotkin 2004 — Retrospective essay (companion citation)

**Gordon D. Plotkin.** *The Origins of Structural Operational
Semantics.* *The Journal of Logic and Algebraic Programming*
**60–61** (2004), pp. 3–15.

- **DOI:** [`10.1016/j.jlap.2004.03.009`](https://doi.org/10.1016/j.jlap.2004.03.009)

Retrospective companion to the 1981 reprint. Cited only for
historical context.

---

## Term-rewriting and confluence citations (used by Determinism.v)

### Newman 1942 — Newman's Lemma

**Maxwell H. A. Newman.** *On Theories with a Combinatorial
Definition of "Equivalence".* *Annals of Mathematics* **43**(2)
(1942), pp. 223–243.

- **DOI:** [`10.2307/1968867`](https://doi.org/10.2307/1968867)

Original statement of Newman's Lemma (local confluence + termination
⇒ confluence). Cited as `AXIOM-CITE` in
`mechanization/Determinism.v` for the `newman_lemma` axiom; used in
`axiom-catalog.md` and `04-r1-r4-framework.md`.

### Huet 1980 — Confluent Reductions

**Gérard Huet.** *Confluent Reductions: Abstract Properties and
Applications to Term Rewriting Systems.* *Journal of the ACM*
**27**(4) (October 1980), pp. 797–821.

- **DOI:** [`10.1145/322217.322230`](https://doi.org/10.1145/322217.322230)

Modernised treatment of confluence and local-confluence properties
for abstract rewriting systems. Cited as `AXIOM-CITE` in
`mechanization/Determinism.v` for `local_confluence`.

### Baader & Nipkow 1998 — Term Rewriting and All That

**Franz Baader and Tobias Nipkow.** *Term Rewriting and All That.*
Cambridge: Cambridge University Press, 1998.

- **ISBN:** 0-521-77920-0

Standard graduate-level textbook for abstract rewriting,
confluence, and termination. Cited as a companion `AXIOM-CITE`
reference for `local_confluence`, `newman_lemma`, and
`plan_order_independence`. Theorem 2.7.4 there is Newman's Lemma in
its modern formulation.

---

## Type-system and adequacy citations

### Pierce 2002 — Types and Programming Languages

**Benjamin C. Pierce.** *Types and Programming Languages* (TaPL).
Cambridge, MA: MIT Press, 2002.

- **ISBN:** 0-262-16209-1

The standard textbook reference for preservation/progress style
type-soundness proofs. §8.3 introduces the template (Theorems 8.3.2
Progress and 8.3.3 Preservation for the simply-typed lambda
calculus); §16.3–§16.4 extends to subtyping. Cited as `AXIOM-CITE`
in `mechanization/TypeSoundness.v` for both `type_preservation` and
`type_progress`.

### Winskel 1993 — Adequacy template

**Glynn Winskel.** *The Formal Semantics of Programming Languages:
An Introduction.* Foundations of Computing series. Cambridge, MA:
MIT Press, 1993.

- **ISBN:** 0-262-23169-7

Chapter 5 develops the denotational/operational adequacy template
used in `mechanization/Adequacy.v` for `adequacy_op_den`. Theorem
5.20 (or its analogue, depending on the edition's section
renumbering) formulates adequacy of denotational w.r.t. operational
semantics for an idealised functional language; the MeTTa version is
a structural instance.

---

## Computability citation

### Boolos, Burgess & Jeffrey 2007 — Computability and Logic

**George S. Boolos, John P. Burgess, and Richard C. Jeffrey.**
*Computability and Logic*, 5th edition. Cambridge: Cambridge
University Press, 2007.

- **ISBN:** 978-0-521-87752-7

Chapter 3 introduces Turing machines and basic encoding techniques;
Chapter 4 establishes Turing-completeness equivalences for several
computational models. Cited as `AXIOM-CITE` in `mechanization/Turing.v`
for `tm_encoding_correct`.

---

## FFI / equivalence-relation citations (used by Grounded.v)

### Bourbaki — Theory of Sets

**Nicolas Bourbaki.** *Theory of Sets* (Éléments de mathématique,
Book I), English translation. Berlin/Heidelberg: Springer, 2004
reprint of the 1968 Hermann edition.

- **ISBN (Springer 2004 reprint):** 3-540-22525-0

§II.6 on equivalence relations provides the canonical reflexivity,
symmetry, transitivity laws underlying the FFI axioms `eq_gnd_refl`,
`eq_gnd_sym`, and `eq_gnd_trans` in `mechanization/Grounded.v`.
Cited there as `AXIOM-CITE`.

### Mac Lane & Birkhoff 1999 — Algebra

**Saunders Mac Lane and Garrett Birkhoff.** *Algebra*, 3rd edition.
Providence, RI: AMS Chelsea Publishing, 1999. (Reprint of the 1988
Chelsea edition; original 1967 Macmillan.)

- **ISBN:** 0-8218-1646-2

§I.6 on congruence relations covers the property that equivalence
classes preserve algebraic operations. Cited as `AXIOM-CITE` in
`mechanization/Grounded.v` for `eq_gnd_congruent` (gv_eq is a
congruence with respect to gv_type).

### Mitchell 1996 — Foundations for Programming Languages

**John C. Mitchell.** *Foundations for Programming Languages.*
Foundations of Computing series. Cambridge, MA: MIT Press, 1996.

- **ISBN:** 0-262-13321-0

§4.4 covers referential transparency and the consequences of pure
function semantics. Cited as `AXIOM-CITE` in
`mechanization/Grounded.v` for `gv_match_eq_compat`
(spec-3.0.4 successor of the redundant `gnd_match_pure`).

---

## Tooling citation

### The Coq Development Team — The Rocq (Coq) Proof Assistant

**The Coq Development Team.** *The Coq Proof Assistant Reference
Manual.* INRIA. (Now distributed under the name "The Rocq
Prover" as of the 2025 rename.)

- **URL:** [`https://coq.inria.fr/distrib/current/refman/`](https://coq.inria.fr/distrib/current/refman/)
- Mechanization built and tested with **Coq 9.1.0** (Rocq 9.1.0).

Cited in `01-introduction.md` for prerequisites and in
`09-verification-and-release.md` for `Print Assumptions` invocation
and the `_CoqProject` build mechanism.

---

## Cross-references within the spec

These are not bibliographic citations but cross-references to other
parts of the same MeTTa specification. They are listed here for
convenience.

| Reference                           | Where                              |
|-------------------------------------|------------------------------------|
| `(§04 Matching)`                    | spec/04-matching.md                |
| `(§04.5 BindingsSet)`               | spec/04-matching.md §4.5           |
| `(§04.8 α-equivalence)`             | spec/04-matching.md §4.8           |
| `(§06 Kernel SOS)`                  | spec/06-kernel-semantics.md        |
| `(§06.1.3 Module context)`          | spec/06-kernel-semantics.md §6.1.3 |
| `(§07 Top-level interpreter)`       | spec/07-interpreter.md             |
| `(§08 Type system)`                 | spec/08-type-system.md             |
| `(§09.8.2 Pragma scoping)`          | spec/09-modules.md §9.8.2          |
| `(§18 Grounded FFI)`                | spec/18-grounded-ffi.md            |
| `(§18.6.0 FFI contracts)`           | spec/18-grounded-ffi.md §18.6.0    |
| `(§19 Bisimilarity)`                | spec/19-bisimilarity.md            |
| `(§19.6 R.1–R.4 framework)`         | spec/19-bisimilarity.md §19.6      |
| `(§19.7 BISIM-MINI worked example)` | spec/19-bisimilarity.md §19.7      |
| `(§F glossary)`                     | spec/F-glossary.md                 |
| `(§E.9.2 Open HE bugs)`             | spec/E-source-map.md §E.9.2        |
| `(§G Denotational semantics)`       | spec/G-denotational-semantics.md   |

---

## Verification status

DOI URLs were resolved against the Crossref public API
(`https://api.crossref.org/works/<DOI>`) to confirm each work's
title, author(s), year, and (where applicable) container-title. The
five DOI-bearing entries above passed verification on
2026-04-27. ISBN-only entries cite well-known textbooks whose
identifiers are listed in their respective publisher catalogues; no
fabricated identifier appears in this file.

If a future reader finds an entry whose DOI/ISBN is unresolvable,
please flag it in a spec-revision PR — never silently substitute an
unverified identifier.
