# Glossary

This file defines verification-specific terms that appear across
`docs/verification/`. Terms already defined elsewhere in the
specification are cross-referenced rather than redefined; the
authoritative source is `spec/F-glossary.md` for language-level
terms and the relevant numbered chapter (e.g. `spec/04-matching.md`)
for chapter-specific terms.

Notation in entries: cross-reference like `(see also §X.Y)` points
into the spec directory; `(see also …/file.md)` points into
`docs/verification/`.

---

## A

### α-equivalence (alpha-equivalence)

Two atoms `a₁` and `a₂` are **α-equivalent**, written `a₁ ≡α a₂`,
when they are structurally identical up to consistent renaming of
bound variables. The mechanization realises this via a
canonicalisation function (`canonicalize_atom` in
`mechanization/Atoms.v`): `a₁ ≡α a₂` iff
`canonicalize_atom a₁ = canonicalize_atom a₂` (Leibniz equality on
the canonicalised forms).

(See also spec §04.8 and `spec/F-glossary.md`.)

### applied (atom)

Given a plan element `pe = ⟨a, θ⟩` (atom paired with a
substitution), the **applied** form is `apply_subst θ a` — i.e. the
atom you get when the bindings are substituted into the syntactic
atom. The relation `R_mini` in
`mechanization/Examples/SmallSubLang.v` compares plan elements via
their applied forms because that is the only observable witness of
"what the atom evaluates to" given the current bindings.

This abstraction is essential: it lets two implementations differ
in how they internally represent bindings (e.g. substitution lists
versus union-find) so long as `apply_subst` agrees on the result.

### `AXIOM-CITE` comment

A single-line Coq comment of the form
`(* AXIOM-CITE: <citation> *)` immediately preceding an `Axiom`
statement. The build target `make check-no-admit` enforces that
every `Axiom` in the mechanization has such a comment. The
`<citation>` text identifies a published proof or specification
clause that establishes the axiomatised statement; the axiom is
never an unproven claim, only a stand-in for an external,
established result. (See `axiom-catalog.md` for the full catalog.)

---

## B

### BindingsSet

A multi-set of substitution lists, used to represent the result of
matching when multiple alternatives exist (custom matchers, multi-
valued grounded matching). Type in Rocq:
`BindingsSet := list subst_list` (in `mechanization/Bindings.v`).
Equality on `BindingsSet` is up to permutation
(`Sorting.Permutation`), matching the multi-set semantics of
spec §04.5.

### bisimulation

A binary relation `R` between configurations of two transition
systems satisfying the **simulation** property in both directions
(forward and backward). Two configurations are **bisimilar**, written
`c₁ ∼ c₂`, when there exists such an `R` with `(c₁, c₂) ∈ R`.

In MeTTa: bisimilarity between an alternative implementation `I` and
the reference HE implies that for every program, `I` and HE produce
the same observable result multi-set, side-effect stream, and
termination status. (See `02-theoretical-foundations.md`; original
formulation in Park 1981.)

---

## C

### config (kernel configuration)

A 3-tuple `⟨P, F, Σ⟩` where `P` is the plan (list of plan elements
to evaluate), `F` is the finished list (already-reduced atoms), and
`Σ` is the current space (atomspace). spec-3.0.4 dropped module
context μ from the kernel config; module concerns live at the
runner level (see `top_config`). Defined in `mechanization/Kernel.v`.

### consumer (of an axiom)

A theorem (Lemma / Theorem) whose proof invokes a particular
`Axiom`. The mechanization's design rule is that **every** axiom
has at least one consumer theorem in which the axiom is genuinely
load-bearing (not a vacuous wrapper). `Print Assumptions
<theorem>` confirms which axioms an end-user theorem ultimately
depends on. (See `axiom-catalog.md` for per-axiom consumer lists.)

---

## F

### fuel discipline

A Coq idiom for encoding terminating recursion that Coq's structural
termination checker cannot otherwise verify. A fuel-bounded function
takes an additional natural-number argument that is decremented on
each recursive call; when the fuel reaches zero the function returns
a default value. The MeTTa mechanization uses this in
`apply_subst_fuel` (`mechanization/Bindings.v`) and
`match_atoms_fuel` (`mechanization/Matching.v`). The fuel bound is
chosen so that, under acyclic substitutions / well-formed inputs,
fuel exhaustion never occurs in practice; the
`apply_subst_fuel_monotone` lemma (under an `acyclic_subst`
precondition) confirms that adding more fuel does not change the
result.

---

## I

### I-side / HE-side

In a bisimilarity proof, **I-side** denotes configurations of the
alternative implementation `I` (the one being verified), and **HE-side**
denotes configurations of the MeTTa-HE reference. The simulation
relation `R ⊆ Conf_I × Conf_HE` pairs the two sides. Originally
written `Conf_I` and `Conf_HE` in spec §19.6.

---

## M

### mechanization

The collection of Rocq (.v) files under
`metta-specification/mechanization/` that formalise the spec in
Coq's logical framework. The mechanization is the **verification
toolkit**: alternative implementations import it (or its public
type/term signatures) and instantiate the bisimilarity proof by
defining their own step relation and providing the four R.1–R.4
proofs.

### multi-set (semantics)

A collection in which order is not observable but multiplicity
(repetition count) is. Most MeTTa observables are multi-set:
`results` from `metta_call`, `BindingsSet` from matching, finished
list of a kernel evaluation. Equality on multi-sets is up to
permutation; this is the equality used in R.3 (observation
compatibility).

---

## P

### plan element

A pair `⟨a, θ⟩` consisting of an atom `a` and a substitution `θ`
under which `a` should be evaluated. The kernel's plan `P` is a
list of plan elements, processed front-first. Type in Rocq:
`plan_elem := (atom * subst_list)%type` (in
`mechanization/Kernel.v`).

### `Print Assumptions`

A Coq vernacular command that reports the transitive closure of
axioms and unfilled `Parameter` declarations on which a given
theorem depends. After completing a bisimilarity proof, an
implementation runs `Print Assumptions` on its top-level theorem to
confirm that the dependency list contains only the cited axioms
plus the host-provided Parameters (and nothing else). See
`09-verification-and-release.md`.

---

## R

### R.1 — Initial agreement

The bisimilarity proof obligation that for every program `P` the
initial I-side and HE-side configurations are R-related:
`R (init_cfg_I P) (init_cfg_HE P)`. (Chapter `04-r1-r4-framework.md`.)

### R.2 — Step matching

The bisimilarity proof obligation that R is preserved by single
steps in both directions: forward (every I-step is matched by an
HE-step that preserves R) and backward (every HE-step is matched by
an I-step that preserves R). The substantive part of any
bisimilarity proof.

### R.3 — Observation compatibility

The bisimilarity proof obligation that R-related configurations
have the same observables (finished list compared as a multi-set
modulo α-equivalence; side-effect stream compared as an ordered
list under sub-profile ST).

### R.4 — Termination preservation

The bisimilarity proof obligation that R-related configurations are
either both final (plan empty) or both non-final.

### R-relation

The simulation relation `R ⊆ Conf_I × Conf_HE` exhibited as part of
a bisimilarity proof. Names used in the mechanization include
`R_mini` (in `Examples/SmallSubLang.v`); a vendor proof would
typically name its relation `R_<vendor>` (e.g. `R_mtron`).

---

## S

### simulation (relation)

A binary relation `R` between two transition systems' configurations
satisfying the forward direction of R.2: every step on the I-side
has a matching multi-step on the HE-side that preserves R. A
**bisimulation** is a relation that is a simulation in both
directions. (Park 1981.)

### SOS (structural operational semantics)

A meta-language for defining program execution as inductive
inference rules over a transition relation. Premises above the bar,
conclusion below; rules are named. The MeTTa mechanization defines
the kernel as `step : config → config → Prop` with one constructor
per kernel rule (`mechanization/Kernel.v`); see Plotkin 1981.

### `step` / `step_star`

The kernel single-step relation (`step : config → config → Prop`)
and its reflexive-transitive closure
(`step_star : config → config → Prop`), both defined in
`mechanization/Kernel.v`. Vendors model their implementation's
reduction as `step_<vendor>` and prove R.2 against `step` /
`step_star`.

### `step_top`

The top-level interpreter step relation
(`step_top : top_config → top_config → Prop`) that handles §07
rules, including pragma read/write. Defined in
`mechanization/Interpreter.v`.

### substitution-correspondence

The lemma
`apply_subst_extend_merge_eq` in `mechanization/Bindings.v`: when
`merge_extend s k v = Some s'`, `apply_subst s' t = apply_subst
(extend s k v) t` (under an `acyclic_subst s'` precondition). This
is the bridge between the two binding-extension styles (consistent
extension via `merge_extend`, unconditional shadowing via `extend`)
that lets the I-mini and HE-mini bisimilarity proof go through.

---

## T

### `top_config`

A 5-tuple `⟨a, T, Σ, μ, R⟩` where `a` is the input atom, `T` the
expected type, `Σ` the space, `μ` the module context, and `R` the
result accumulator. Defined in `mechanization/Interpreter.v`.

---

## W

### `wf_config`

A predicate on kernel configurations
(`wf_config : config → Prop` in
`mechanization/Examples/SmallSubLang.v`) capturing the freshness
invariant required by the backward direction of the BISIM-MINI
bisimilarity proof: every chain-`_chain_ret` marker present in the
plan has a `name#id` not yet bound in its own substitution. The
spec-3.0.3 G-J workstream introduced this invariant so that the
backward direction is conditional on a *configurational* property
rather than an ad-hoc per-rule freshness hypothesis.

The strengthened predicate `deep_clean_config` (also in
`SmallSubLang.v`) requires no chain-ret marker shape *anywhere* in
the recursive structure of plan-element atoms; preserved by all
step rules under suitable host-cleanness assumptions, but the full
preservation theorem is left for future work.

---

## Cross-references

Terms not redefined here (because they are defined in the spec):

| Term                         | Defined in                                                                       |
|------------------------------|----------------------------------------------------------------------------------|
| atom                         | `spec/03-atoms.md`, `spec/F-glossary.md`                                         |
| atomspace                    | `spec/05-spaces.md` §5.1                                                         |
| chain                        | `spec/06-kernel-semantics.md` §6.6                                               |
| eval / evalc                 | `spec/06-kernel-semantics.md` §6.4–§6.5                                          |
| grounded value / Gnd         | `spec/03-atoms.md` §3.7, `spec/18-grounded-ffi.md`                               |
| `gv_eq` / FFI methods        | `spec/18-grounded-ffi.md` §18.6                                                  |
| match                        | `spec/04-matching.md` §4.1                                                       |
| meta-type                    | `spec/03-atoms.md` §3.7                                                          |
| module context μ             | `spec/06-kernel-semantics.md` §6.1.3 (revised in spec-3.0.4 — μ is runner-level) |
| `NotReducible`               | `spec/06-kernel-semantics.md` §6.2                                               |
| pragma                       | `spec/09-modules.md` §9.8                                                        |
| sub-profile (ST / MT-Shared) | `spec/21-concurrency.md` §21.2                                                   |
| superpose                    | `spec/06-kernel-semantics.md` §6.12                                              |
| unify                        | `spec/06-kernel-semantics.md` §6.7                                               |
