# Citations — Conformance Subtree

This file lists citations referenced in
`docs/conformance/`. The full bibliography (with verified
DOIs and ISBNs) lives at
[`../verification/citations.md`](../verification/citations.md);
this file is a *subset* used by the conformance subtree.

When citing, use the inline parenthetical short form (e.g.
`(Park 1981)`) and link to the master entry.

---

## Citations used in this subtree

The conformance subtree refers to the following works. Each
has a verified DOI or ISBN; see the master list for full
bibliographic details and verification status.

### Park 1981 — Bisimulation theory

**David Park.** *Concurrency and Automata on Infinite
Sequences.* LNCS vol. 104, pp. 167–183. Springer, 1981.

- **DOI:** [`10.1007/BFb0017309`](https://doi.org/10.1007/BFb0017309)

Cited in
[`01-what-conformance-tests-prove.md`](01-what-conformance-tests-prove.md)
as the foundation for the bisimulation criterion `≈_obs`
that the harness operationalises.

### Plotkin 1981 / 2004 — Structural Operational Semantics

**Gordon D. Plotkin.** *A Structural Approach to Operational
Semantics.* DAIMI FN-19 (1981); reprinted in JLAP 60–61
(2004).

- **DOI (2004 reprint):** [`10.1016/j.jlap.2004.05.001`](https://doi.org/10.1016/j.jlap.2004.05.001)

Cited as the foundation for §06's small-step operational
semantics that the harness's behavioural comparison samples.

### Sangiorgi 2011 — Bisimulation textbook

**Davide Sangiorgi.** *Introduction to Bisimulation and
Coinduction.* Cambridge University Press, 2011.

- **ISBN:** 978-1-107-00363-7

Modern textbook treatment. Recommended further reading for
the bisimulation theory underlying conformance.

### The Coq Development Team — Rocq Reference Manual

**The Coq Development Team.** *The Coq Proof Assistant
Reference Manual.* INRIA. (Now distributed under the name
"The Rocq Prover" as of the 2025 rename.)

- **URL:** [`https://coq.inria.fr/distrib/current/refman/`](https://coq.inria.fr/distrib/current/refman/)
- Mechanization built and tested with Coq 9.1.0 (Rocq
  9.1.0).

Cited in
[`11-orchestrator-and-mechanization-check.md`](11-orchestrator-and-mechanization-check.md)
for `make check-no-admit` and `Print Assumptions`
mechanics.

---

## See also

The master bibliography at
[`../verification/citations.md`](../verification/citations.md)
contains the full set including:

- Newman 1942 (Newman's Lemma; cited by `Determinism.v`)
- Huet 1980 (Confluent Reductions)
- Pierce 2002 (Types and Programming Languages)
- Winskel 1993 (Formal Semantics of Programming Languages)
- Boolos, Burgess & Jeffrey 2007 (Computability and Logic)
- Bourbaki (Theory of Sets §II.6)
- Mac Lane & Birkhoff 1999 (Algebra)
- Mitchell 1996 (Foundations for Programming Languages)
- Milner 1989 (Communication and Concurrency)
- Baader & Nipkow 1998 (Term Rewriting and All That)

These are referenced primarily by the verification subtree;
the conformance subtree typically does not need them. See
also [`../specification/citations.md`](../specification/citations.md)
for the citations used in the spec-pedagogy subtree.

---

## Verification status

DOI URLs in this file have been resolved via Crossref and
match the master list. ISBN entries are well-known
textbooks; identifiers are listed in their respective
publisher catalogues.

If a future reader finds an entry whose DOI/ISBN is
unresolvable, please flag it in a spec-revision PR — never
silently substitute an unverified identifier.
