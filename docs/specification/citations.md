# Citations — Specification Subtree

This file lists citations referenced in
`docs/specification/`. The full bibliography (with verified
DOIs and ISBNs) lives at
[`../verification/citations.md`](../verification/citations.md);
this file is a *subset* used by the specification subtree
plus any local additions.

When citing, use the inline parenthetical short form (e.g.
`(Plotkin 1981)`) and link to the master entry.

---

## Citations used in this subtree

The specification subtree refers to the following works.
Each has a verified DOI or ISBN; see the master list for
full bibliographic details and verification status.

### Plotkin 1981 / 2004 — Structural Operational Semantics

**Gordon D. Plotkin.** *A Structural Approach to Operational
Semantics.* Technical Report DAIMI FN-19, Computer Science
Department, Aarhus University, 1981. Reprinted in *The
Journal of Logic and Algebraic Programming* **60–61**
(2004), pp. 17–139.

- **DOI (2004 reprint):** [`10.1016/j.jlap.2004.05.001`](https://doi.org/10.1016/j.jlap.2004.05.001)

Used as the foundation for the spec's SOS framework. Cited
in [`03-spec-conventions.md`](03-spec-conventions.md) §3.4
(inference-rule format) and §3.10 (★ marker).

### Park 1981 — Bisimulation theory

**David Park.** *Concurrency and Automata on Infinite
Sequences.* In *Theoretical Computer Science: 5th
GI-Conference, Karlsruhe, March 23–25, 1981, Proceedings*,
edited by Peter Deussen, pp. 167–183. Lecture Notes in
Computer Science, vol. 104. Berlin/Heidelberg:
Springer-Verlag, 1981.

- **DOI:** [`10.1007/BFb0017309`](https://doi.org/10.1007/BFb0017309)

Used as the foundation for the bisimulation framework
underlying §19. Cited in
[`09-theorist-workflow.md §9.2`](09-theorist-workflow.md).

### Milner 1989 — CCS bisimulation

**Robin Milner.** *Communication and Concurrency.* Prentice
Hall, 1989.

- **ISBN:** 0-13-115007-3

Used as the standard reference for strong/weak bisimulation
in process calculi. Cited in
[`09-theorist-workflow.md`](09-theorist-workflow.md).

### Sangiorgi 2011 — Bisimulation textbook

**Davide Sangiorgi.** *Introduction to Bisimulation and
Coinduction.* Cambridge University Press, 2011.

- **ISBN:** 978-1-107-00363-7

Modern textbook treatment. Cited in
[`07-concurrency-sub-profiles.md §7.9`](07-concurrency-sub-profiles.md)
and
[`09-theorist-workflow.md`](09-theorist-workflow.md).

### Pierce 2002 — Types and Programming Languages

**Benjamin C. Pierce.** *Types and Programming Languages*
(TaPL). MIT Press, 2002.

- **ISBN:** 0-262-16209-1

Cited in
[`03-spec-conventions.md §3.12`](03-spec-conventions.md#312-how-spec-conventions-differ-from-textbook-pl)
(comparison of judgment-shape conventions) and
[`09-theorist-workflow.md`](09-theorist-workflow.md).

### Mitchell 1996 — Foundations for Programming Languages

**John C. Mitchell.** *Foundations for Programming
Languages.* MIT Press, 1996.

- **ISBN:** 0-262-13321-0

Cited in
[`03-spec-conventions.md §3.12`](03-spec-conventions.md#312-how-spec-conventions-differ-from-textbook-pl)
and
[`09-theorist-workflow.md`](09-theorist-workflow.md).

### Winskel 1993 — The Formal Semantics of Programming Languages

**Glynn Winskel.** *The Formal Semantics of Programming
Languages: An Introduction.* MIT Press, 1993.

- **ISBN:** 0-262-23169-7

Cited in
[`09-theorist-workflow.md §9.6`](09-theorist-workflow.md)
for the adequacy template (Appendix G of the spec).

---

## See also

The master bibliography at
[`../verification/citations.md`](../verification/citations.md)
contains:

- Newman 1942 (Newman's Lemma)
- Huet 1980 (Confluent Reductions)
- Baader & Nipkow 1998 (Term Rewriting and All That)
- Boolos, Burgess & Jeffrey 2007 (Computability and Logic)
- Bourbaki (Theory of Sets §II.6)
- Mac Lane & Birkhoff 1999 (Algebra)
- The Coq Development Team (Reference Manual for Coq 9.1.0)

These are referenced primarily by the verification subtree
but may be cited from this subtree when the topic warrants
(e.g.,
[`09-theorist-workflow.md §9.4`](09-theorist-workflow.md#94-foundational-citations)
lists the FFI-axiom citations for completeness).

---

## Verification status

DOI URLs in this file have been resolved via Crossref and
match the master list. ISBN-only entries cite well-known
textbooks; identifiers are listed in their respective
publisher catalogues.

If a future reader finds an entry whose DOI/ISBN is
unresolvable, please flag it in a spec-revision PR — never
silently substitute an unverified identifier.
