# 09 — Theorist Workflow

This file is for researchers who want to reason formally about
MeTTa. It maps the spec's content to the available formal
infrastructure (the Rocq mechanization), points at the
foundational PL literature on which the spec rests, and notes
the open theory questions that future work might address.

If you arrived at this file from
[`02-reading-paths.md`](02-reading-paths.md), you have
already seen the theorist reading path: §00 → §03 → §04 → §06
→ §08 → §19 → Appendix D → Appendix G → mechanization.

---

## 9.1 What is mechanised, sketched, or open

The spec's metamathematical content lives in three places:

- **Spec body** (§01–§21): definitions and rules. The
  rules are the formal core; everything in the metamathematics
  is *about* these rules.
- **Appendix D** (`spec/D-metamathematics.md`): properties
  with informal proof sketches. **Informative.**
- **Appendix G** (`spec/G-denotational-semantics.md`): a
  parallel denotational formulation with an adequacy
  theorem. **Informative.**
- **`../../mechanization/`** (Rocq files): formal
  mechanizations of as much as has been proven to date.

The status of each property as of spec-3.0.4:

| Property                                          | Spec section          | Mechanised in                                                  | Status                                     |
|---------------------------------------------------|-----------------------|----------------------------------------------------------------|--------------------------------------------|
| Determinism modulo permutation                    | §D.1                  | `mechanization/Determinism.v`                                  | Qed (cites Newman 1942, Huet 1980)         |
| Plan-order independence                           | §D.2                  | `mechanization/PlanOrder.v`                                    | Qed (cites Baader & Nipkow 1998)           |
| Turing-completeness                               | §D.3                  | `mechanization/Turing.v`                                       | Qed (cites Boolos, Burgess & Jeffrey 2007) |
| Confluence (kernel reductions)                    | §D.4                  | `mechanization/Determinism.v`                                  | Qed under local confluence (Newman)        |
| Type-system soundness, restricted                 | §D.5                  | `mechanization/TypeSoundness.v`                                | Qed (cites Pierce 2002)                    |
| Decidability of matching                          | §D.6                  | `mechanization/Matching.v`                                     | Qed                                        |
| Adequacy (denotational ↔ operational)             | §G.5.1                | `mechanization/Adequacy.v`                                     | Qed (cites Winskel 1993)                   |
| Bisimilarity proof skeleton (R.1–R.4)             | §19.6                 | `mechanization/Bisimilarity.v` + `Examples/SmallSubLang.v`     | Qed for BISIM-MINI worked example          |
| FFI contract (5 axioms)                           | §18.6.0               | `mechanization/Grounded.v`                                     | Axioms (cite Bourbaki, Mac Lane & Birkhoff, Mitchell) |
| Concurrency / sub-profile MT-Shared               | §21                   | (none yet)                                                     | Aspirational                               |
| Type-inference algorithm (vs. system)             | (no spec section yet) | (none yet)                                                     | Open                                       |

The mechanization's per-axiom catalogue is at
[`../verification/axiom-catalog.md`](../verification/axiom-catalog.md).
Every axiom there has a verified DOI / ISBN citation; nothing
is unproven in the abstract sense.

---

## 9.2 The bisimulation framework

§19 defines `≈_obs`, the conformance criterion: two MeTTa
implementations are observationally equivalent iff their runs
produce the same observation tuples (multisets of result
atoms modulo α-equivalence, multisets of error atoms,
verbatim stdout/stderr, termination status).

The mechanization treats this as a **simulation** problem in
the sense of Park 1981 / Milner 1989. To prove an
implementation `I` bisimilar to `HE`, one exhibits a relation
`R ⊆ Conf_I × Conf_HE` and discharges four obligations:

- **R.1 — Initial agreement.** For every program `P`,
  `R (init_I P) (init_HE P)`.
- **R.2 — Step matching.** For every R-related pair, every
  step on the I-side is matched by an HE-side step (and
  vice versa) preserving R.
- **R.3 — Observation compatibility.** R-related
  configurations have equal observation tuples.
- **R.4 — Termination preservation.** R-related
  configurations are both terminal or both non-terminal.

The full development is at
[`../verification/04-r1-r4-framework.md`](../verification/04-r1-r4-framework.md);
the worked example for a sub-language of MeTTa
("MeTTa-Mini") is at
[`../verification/05-worked-example.md`](../verification/05-worked-example.md);
the recipe for adapting the worked example to a generic
implementation is at
[`../verification/06-bisim-proof-recipe.md`](../verification/06-bisim-proof-recipe.md).

These three files are the natural reading targets after this
workflow file.

---

## 9.3 The denotational alternative (Appendix G)

For readers who prefer equational reasoning to rule
induction, Appendix G provides a **list-state monad**
denotational model:

```
M(a) := State → [(a, State)]
```

with kernel operations defined by equations on `M`. The
adequacy theorem (§G.5.1) states that this model agrees with
§06's small-step SOS on every observable. Mechanised in
`mechanization/Adequacy.v`.

Adequacy is *not* normative. Implementations are judged
against §06 (operational), not against Appendix G
(denotational). The model is for proof convenience.

Practical use cases for Appendix G:

- **Compositional reasoning.** Equational laws like
  `M-bind-assoc` are easier to apply than rule-induction
  proofs.
- **Program transformations.** Source-to-source rewriting
  guided by denotational equality.
- **Mechanisation of domain-specific properties.** Some
  results (e.g., loop-fusion soundness) are easier to prove
  denotationally.
- **Bridging to category-theoretic semantics.** The list-state
  monad is a standard categorical object.

§G.7 sketches a CPS reformulation; §G.8 lists future work
(extending the denotational model to concurrency, full §07
top-level interpreter coverage).

---

## 9.4 Foundational citations

The spec's formal infrastructure rests on standard PL theory.
The complete bibliography is at
[`citations.md`](citations.md) (this subtree's local
references) and the master list at
[`../verification/citations.md`](../verification/citations.md).
The most-load-bearing citations are:

- **Park 1981** — Bisimulation theory (`(Park 1981)`).
  *Concurrency and Automata on Infinite Sequences*, LNCS
  104, DOI [`10.1007/BFb0017309`](https://doi.org/10.1007/BFb0017309).
  Cited for the bisimulation-as-simulation-pair-in-both-
  directions definition.
- **Milner 1989** — CCS bisimulation, ISBN 0-13-115007-3.
  Cited for strong/weak bisimulation distinction.
- **Sangiorgi 2011** — *Introduction to Bisimulation and
  Coinduction*, ISBN 978-1-107-00363-7. Modern textbook
  treatment, recommended further reading.
- **Plotkin 1981** — Structural Operational Semantics.
  Original technical report DAIMI FN-19, reprinted in JLAP
  60–61 (2004), reprint DOI
  [`10.1016/j.jlap.2004.05.001`](https://doi.org/10.1016/j.jlap.2004.05.001).
  Cited for the SOS framework underlying §06's
  `step : config → config → Prop`.
- **Newman 1942** — Newman's Lemma (local confluence +
  termination ⇒ confluence). DOI
  [`10.2307/1968867`](https://doi.org/10.2307/1968867). Cited
  as the basis for `mechanization/Determinism.v`.
- **Huet 1980** — Confluent Reductions. DOI
  [`10.1145/322217.322230`](https://doi.org/10.1145/322217.322230).
  Cited for local confluence treatment.
- **Pierce 2002** — *Types and Programming Languages*, ISBN
  0-262-16209-1. Cited for the bidirectional typing
  framework and type soundness (preservation + progress).
- **Winskel 1993** — *The Formal Semantics of Programming
  Languages*, ISBN 0-262-23169-7. Cited for the adequacy
  template.
- **Boolos, Burgess & Jeffrey 2007** — *Computability and
  Logic*, ISBN 978-0-521-87752-7. Cited for Turing-machine
  encoding correctness.

For the FFI axioms specifically:

- **Bourbaki — *Theory of Sets*** §II.6 (equivalence
  relations), ISBN 3-540-22525-0. Cited for the reflexivity,
  symmetry, transitivity axioms `eq_gnd_refl/sym/trans`.
- **Mac Lane & Birkhoff 1999 — *Algebra*** §I.6 (congruence),
  ISBN 0-8218-1646-2. Cited for `eq_gnd_congruent`.
- **Mitchell 1996 — *Foundations for Programming Languages***
  §4.4 (referential transparency), ISBN 0-262-13321-0. Cited
  for `gv_match_eq_compat`.

Every citation above has been spot-checked against Crossref
or its publisher catalogue; none is fabricated. The
master `citations.md` records verification status.

---

## 9.5 Open theory questions

§D.7 and §D.8 list properties for which a full proof has not
been mechanised. As of spec-3.0.4:

1. **Concurrency mechanisation.** §21's MT-Shared,
   MT-Snapshot, MT-Partitioned sub-profiles are aspirational;
   no Rocq formalisation has been attempted. Future work:
   formalise §21's happens-before relation and prove
   linearizability properties for a model implementation.
2. **Full-interpreter denotational model.** Appendix G
   covers the kernel (§06). The top-level interpreter (§07)
   is sketched but not adequate-proven for the denotational
   semantics extension.
3. **Type-inference algorithm.** §08 specifies the
   bidirectional **system**; an explicit algorithm is left
   to implementations. A canonical algorithm and its
   completeness with respect to the system are open.
4. **Custom-matcher purity in MT.** §4.1.1 mandates
   determinism for the same-input class; under MT-Shared,
   custom matchers may have to be re-entrant and purity-
   preserving across threads. The interaction is not
   formalised.
5. **Compilation correctness.** Not strictly a spec
   question, but: when an implementation compiles MeTTa to
   another language (Rholang, JavaScript, Python bytecode),
   how is the compilation step verified? The bisim
   framework covers source-to-MeTTa-runtime equivalence
   but not source-to-target equivalence.

---

## 9.6 Recommended further reading

- **For bisimulation depth.** Sangiorgi 2011 (textbook),
  then the Rocq mechanization tour at
  [`../verification/03-mechanization-tour.md`](../verification/03-mechanization-tour.md).
- **For SOS theory.** Plotkin 1981 / 2004 reprint, then
  reading the spec's §06 with the conventions in
  [`03-spec-conventions.md`](03-spec-conventions.md).
- **For type-system theory.** Pierce 2002 chapters 8, 11,
  16. The MeTTa type system is bidirectional; chapter 16
  covers that style.
- **For denotational adequacy.** Winskel 1993 chapter 5,
  then Appendix G.
- **For confluence and term rewriting.** Baader & Nipkow
  1998 (textbook), ISBN 0-521-77920-0, in conjunction with
  `mechanization/Determinism.v`.

---

## 9.7 What to read next

- **You want the Rocq side.** Go to
  [`../verification/02-theoretical-foundations.md`](../verification/02-theoretical-foundations.md),
  then `03-mechanization-tour.md`, `04-r1-r4-framework.md`.
- **You want to write a bisim proof for a specific
  implementation.** Go to
  [`../verification/06-bisim-proof-recipe.md`](../verification/06-bisim-proof-recipe.md).
- **You want a worked walkthrough of §04's matching
  judgment.** Go to
  [`examples/walking-a-judgment.md`](examples/walking-a-judgment.md).
- **You want to understand spec versioning before proposing
  changes.** Go to
  [`11-versioning-and-extension.md`](11-versioning-and-extension.md).
