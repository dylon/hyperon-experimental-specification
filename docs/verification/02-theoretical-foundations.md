# 02 — Theoretical Foundations

This document provides the minimum theory required to read the rest
of the documentation. It introduces three concepts in order:

1. **Structural Operational Semantics (SOS).** The meta-language in
   which the MeTTa kernel and interpreter are defined.
2. **Simulation and bisimulation.** The relations that capture
   "implementation `I` does what HE does, observably".
3. **Observational equivalence.** What "the same observable
   behaviour" means precisely for MeTTa.

Each section starts with the intuition, then presents the formal
definitions in Unicode math notation, and ends with citations
pointing to the standard references for deeper reading. The
`citations.md` file is the single source of truth for citations;
DOIs are linked there.

A reader who already knows SOS and bisimulation can skip to
`03-mechanization-tour.md`.

---

## 2.1 Structural Operational Semantics

### Intuition

A programming language has a *meaning* in two complementary
mathematical forms:

- **Operational semantics** describes how a program *runs* — given
  a state, what state does the next computational step produce?
  This is closer to how an interpreter or compiler engineer thinks
  about the language.
- **Denotational semantics** describes what a program *means* as a
  mathematical object — typically a function from inputs to
  outputs, or an element of some semantic domain. This is closer
  to how a logician thinks about the language.

Plotkin 1981 introduced **Structural Operational Semantics** (SOS)
as a uniform notation for operational semantics in which the
reduction rules are expressed as **inference rules** over the
syntax tree. Each rule has *premises* (smaller-program reductions)
above a horizontal bar and a *conclusion* (the larger-program
reduction) below. The "structural" qualifier emphasises that rules
are organised by syntactic structure: there is one rule (or rule
family) per syntactic constructor.

### Formalisation

Fix a set `Conf` of **configurations** (program states) and an
abstract relation `→ ⊆ Conf × Conf` representing one-step
reduction. We write `c → c'` to mean "configuration `c` reduces in
one step to `c'`". The **reflexive-transitive closure** is

```
⇒*  ⊆  Conf × Conf
c ⇒* c    ←── reflexivity
c ⇒* c'   when  c → c''  ∧  c'' ⇒* c'    ←── transitivity
```

A **rule** has the schematic form

```
   premise₁    premise₂    …    premiseₙ
  ─────────────────────────────────────── (R-Name)
                conclusion
```

where each premise is itself a reduction `c'ᵢ → c''ᵢ` (or an
arbitrary side-condition predicate, e.g. `s₁ = s₂` for a string
equality). The conclusion is a reduction `c → c'` involving the
syntactic structure that gives the rule its name.

### Mechanisation in Coq

Coq formalises SOS as an inductive relation. Each SOS rule becomes
one constructor of the relation. For MeTTa, the kernel's `step` is

```coq
Inductive step : config → config → Prop :=
  | Step_Eval_Query  : … (* one constructor per rule *)
  | Step_Eval_NoRed  : …
  | Step_Chain_Start : …
  …
```

(See `mechanization/Kernel.v`.) The reflexive-transitive closure is

```coq
Inductive step_star : config → config → Prop :=
  | StepStar_Refl  : ∀ c, step_star c c
  | StepStar_Trans : ∀ c₁ c₂ c₃,
      step c₁ c₂ → step_star c₂ c₃ → step_star c₁ c₃.
```

Inductive relations support **case analysis by inversion**:
`inversion (H : step c c')` produces one subgoal per constructor.
This is the workhorse tactic for the bisim proof's R.2 cases.

### MeTTa-specific configuration

The MeTTa kernel configuration is a 3-tuple `⟨P, F, Σ⟩`:

| Component | Type                        | Meaning                                            |
|-----------|-----------------------------|----------------------------------------------------|
| `P`       | list of plan elements       | atoms still to be evaluated, processed front-first |
| `F`       | list of (atom, subst) pairs | finished (fully-reduced) results                   |
| `Σ`       | space (list of equations)   | the atomspace currently in scope                   |

A plan element is itself a pair `⟨a, θ⟩` where `a : atom` is the
atom and `θ : subst_list` are the bindings under which `a` should
be evaluated. The kernel's reduction `→` consumes plan elements
from the front, possibly producing more plan elements (e.g.
`Step_Eval_Query` spawns one new plan element per matching
equation) or moving them to the finished list (`Step_Finish_Sym`).

Module context μ is **runner-level**, not kernel-level — the spec
3.0.4 revision moved μ out of the kernel config to align with HE's
architecture. (`(§6.1.3)` of the spec.)

### Citations

- **Plotkin 1981 / 2004**, *A Structural Approach to Operational
  Semantics*, DAIMI FN-19; reprinted in *JLAP* 60–61 (2004) pp.
  17–139. The foundational paper. (See `citations.md`.)

---

## 2.2 Simulation and Bisimulation

### Intuition

When are two transition systems "the same"? At one extreme, two
systems are the same if they have the same state space and the same
transitions. This is too strict — real implementations always
differ at the state-space level (different binding representations,
different intermediate states). At another extreme, two systems
might be deemed "the same" if they accept the same input and
produce the same output. This is too lax — programs can interact
through intermediate observables (side-effect streams), and trace-
equivalence misses some important differences in branching
behaviour.

Park 1981 introduced **bisimulation** as the right intermediate
notion. Two transition systems are bisimilar if there exists a
*relation* between their states such that:

1. The initial states are related.
2. Every transition on either side has a matching transition on the
   other side that preserves the relation.
3. Related states have the same observables.
4. Related states either both terminate or both don't.

This captures the structural correspondence between the two
systems' executions step by step, not just the final results.

### Formalisation

Let `(Conf₁, →₁)` and `(Conf₂, →₂)` be two transition systems. Let
`obs : Conf → Observable` be a function from configurations to
observable values (in MeTTa, the multi-set of finished atoms). A
**simulation** from system 1 to system 2 is a relation
`R ⊆ Conf₁ × Conf₂` satisfying

```
                    R c₁ c₂  ∧  c₁ →₁ c₁'
  ──────────────────────────────────────────────────  (sim-step)
              ∃ c₂'.  c₂ ⇒₂* c₂'  ∧  R c₁' c₂'
```

i.e. every step on the left side has a matching multi-step on the
right side that preserves R. A **bisimulation** is a relation that
is a simulation in both directions:

```
                    R c₁ c₂  ∧  c₁ →₁ c₁'
  ──────────────────────────────────────────────────  (bisim-fwd)
              ∃ c₂'.  c₂ ⇒₂* c₂'  ∧  R c₁' c₂'

                    R c₁ c₂  ∧  c₂ →₂ c₂'
  ──────────────────────────────────────────────────  (bisim-bkwd)
              ∃ c₁'.  c₁ ⇒₁* c₁'  ∧  R c₁' c₂'
```

Two configurations `c₁ : Conf₁` and `c₂ : Conf₂` are **bisimilar**,
written `c₁ ≈ c₂`, if there exists a bisimulation R with
`R c₁ c₂`. This is a coinductive definition: the largest fixed-
point of the bisim-fwd / bisim-bkwd functor.

### Strong vs weak bisimulation

The above is **strong** bisimulation: every step is matched. A
**weak** bisimulation allows τ-steps (silent / unobservable steps)
to be matched by zero or more τ-steps; only "real" observable
steps must be matched 1-to-1. For MeTTa, we use strong bisimulation
because the kernel's reduction is already "observable enough" — the
observable is taken at the *configuration* level (final finished
list), not at the per-step level.

### MeTTa-specific framing: R.1 through R.4

In MeTTa's `(§19.6)`, the bisim definition is unfolded into four
proof obligations (`R.1` through `R.4`) so that vendors can
discharge each obligation modularly. This is the **R.1–R.4
framework** detailed in `04-r1-r4-framework.md`. Schematically:

| Obligation                          | What it says                                                              |
|-------------------------------------|---------------------------------------------------------------------------|
| **R.1 — Initial agreement**         | Initial configs are R-related: `R (init_cfg_I a Σ) (init_cfg_HE a Σ)`.    |
| **R.2 — Step matching**             | Every step on either side has a matching multi-step preserving R.         |
| **R.3 — Observation compatibility** | R-related configs have equal observables (multi-set up to α-equivalence). |
| **R.4 — Termination preservation**  | R-related configs are simultaneously final or simultaneously non-final.   |

The four obligations together prove bisimilarity for the relation
R you exhibit; the diagram in `diagrams/r1-r4-flow.txt` makes the
flow explicit.

### Citations

- **Park 1981**, *Concurrency and Automata on Infinite Sequences*,
  in *Theoretical Computer Science: 5th GI-Conference*, LNCS 104,
  pp. 167–183. The original bisimulation definition.
- **Milner 1989**, *Communication and Concurrency*. Standard
  textbook treatment of bisimulation in process calculi.
- **Sangiorgi 2011**, *Introduction to Bisimulation and
  Coinduction*, Cambridge UP. Modern reference textbook.

(All linked with DOIs / ISBNs in `citations.md`.)

---

## 2.3 Observational Equivalence

### Intuition

A bisimulation proves the two systems' reductions correspond step
by step under R. But what we ultimately want is a weaker
guarantee: for every program, the *user-visible* outputs are the
same. This is **observational equivalence** — the equivalence
relation that quotients out all internal differences and keeps only
what the user can detect.

A bisimulation is sufficient for observational equivalence (every
bisimilar pair produces the same observables, by R.3); it is
typically stronger. We use bisimilarity rather than observational
equivalence directly because:

- Bisimulation is *compositional* — a bisim proof composes through
  multi-step reductions automatically via R.2.
- Bisimulation is *modular* — R.1–R.4 can be discharged
  independently.
- Bisimulation is *coinductive* — Coq's Inductive relations and
  Print Assumptions tooling work cleanly with it.

### MeTTa observables

For MeTTa programs, the observable per spec `(§19.1)` consists of
four components:

```
observe(I, P)  =  ⟨ result_directives,
                    error_multiset,
                    side_effect_stream,
                    terminates? ⟩
```

| Component                                          | Equality on it                           |
|----------------------------------------------------|------------------------------------------|
| `result_directives` (per-`!`-directive results)    | multi-set, modulo α-equivalence on atoms |
| `error_multiset` (errors raised during evaluation) | multi-set, modulo α-equivalence          |
| `side_effect_stream` (`println!`, `trace!` calls)  | ordered list under sub-profile ST        |
| `terminates?` (Boolean)                            | strict equality                          |

Two implementations `I` and `HE` are **observationally
equivalent** at program `P`, written `observe(I, P) ≡_obs
observe(HE, P)`, when they agree on all four components under their
respective equivalences.

The mechanization captures `result_directives` and
`error_multiset` directly via `R_mini`'s pointwise comparison of
`applied` plan elements (see `mechanization/Examples/SmallSubLang.v`
lines 196–208). Side effects are captured separately under sub-
profile ST (see `08-edge-cases.md`); termination is captured by R.4.

### Why "modulo α-equivalence"?

α-equivalence (`(§04.8)`) identifies atoms that differ only in
internal variable IDs. Concretely, the atom `(λ $x. (f $x))` is
α-equivalent to `(λ $y. (f $y))` because the variable name is
arbitrary. The mechanization realises α-equivalence via
**canonicalisation**: `canonicalize_atom : atom → atom` produces a
canonical form, and `alpha_eq a₁ a₂ := canonicalize_atom a₁ =
canonicalize_atom a₂` (see `mechanization/Atoms.v`).

When R.3 says "observables are equal modulo α-equivalence", it
means: the multi-sets of canonicalised observable atoms are equal
(as multi-sets, i.e. modulo permutation).

### Why "multi-set"?

MeTTa's evaluation is inherently **non-deterministic** at the
result level. `(superpose (a b))` produces two alternatives; query
results can be enumerated in any order; custom matchers can return
arbitrary `BindingsSet`s. The spec settles on multi-set semantics
to avoid spurious bisimilarity failures from iteration-order
differences between implementations.

This is why `(§5.10)` was relaxed in spec-3.0.4 to make
*iteration order* implementation-defined: there is no observable
program that depends on it, given multi-set result semantics.

### Citations

- **Milner 1989**, Chapters 1–4. Observational equivalence
  treatment alongside strong/weak bisimulation.
- **Sangiorgi 2011**, Chapter 2. Modern textbook treatment.

---

## 2.4 Connecting back to MeTTa

The MeTTa-specific framing of these foundations is:

- **SOS** rules in `(§06)` and `(§07)` of the spec, mechanised
  as inductive relations `step : config → config → Prop` (in
  `mechanization/Kernel.v`) and `step_top : top_config → top_config
  → Prop` (in `mechanization/Interpreter.v`).
- **Bisimulation** between an alternative implementation `I` and
  HE, exhibited by a concrete relation `R_I ⊆ Conf_I × Conf_HE`.
  Discharged via R.1–R.4 (`(§19.6)`).
- **Observational equivalence** at the multi-set level over
  finished atoms modulo α-equivalence, with side-effect-stream
  agreement under sub-profile ST.

The next document, `03-mechanization-tour.md`, walks through the
mechanization file by file so you know where each artefact lives
before reading the worked example.
