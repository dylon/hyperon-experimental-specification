# 07 — Discharging the FFI Axioms

The five FFI axioms in `mechanization/Grounded.v` are the only
axioms a vendor *must* own when claiming bisimilarity. The other
seven cited axioms (`local_confluence`, `newman_lemma`,
`plan_order_independence`, `type_preservation`, `type_progress`,
`adequacy_op_den`, `tm_encoding_correct`) constrain HE's reference
behaviour and are inherited via the bisim relation. The FFI
axioms, by contrast, constrain the *host language's* grounded-value
implementation, so each vendor must either accept them as host-
side contracts or discharge them with concrete proofs.

This document explains:

- What each axiom requires of the host.
- How the host typically satisfies it (e.g., for a Rust host,
  what the `Eq` trait and `PartialEq` give you for free).
- The two discharge strategies (acceptance vs. concrete proof).
- A worked discharge sketch showing the proof shape for each
  axiom.

The full citations and statements are in `axiom-catalog.md`. This
document focuses on the *practical workflow* of discharging
them.

---

## 7.1 The five axioms at a glance

```
┌────────────────────────────────────────────────────────────────┐
│  FFI axiom              Citation              What it requires │
├────────────────────────────────────────────────────────────────┤
│  eq_gnd_refl            Bourbaki §II.6        Reflexivity      │
│                                               of gv_eq         │
│                                                                │
│  eq_gnd_sym             Bourbaki §II.6        Symmetry         │
│                                               of gv_eq         │
│                                                                │
│  eq_gnd_trans           Bourbaki §II.6        Transitivity     │
│                                               of gv_eq         │
│                                                                │
│  eq_gnd_congruent       Mac Lane & Birkhoff   gv_eq is a       │
│                         1999 §I.6             congruence       │
│                                               wrt gv_type      │
│                                                                │
│  gv_match_eq_compat     Mitchell 1996         gv_match treats  │
│                         §4.4 + spec §18.6.0   gv_eq-equivalent │
│                         item 4                values the same  │
└────────────────────────────────────────────────────────────────┘
```

(See `axiom-catalog.md` for full Unicode-rendered statements.)

---

## 7.2 Strategy A — Accept the axioms (recommended for most vendors)

For a host language with a well-defined `Eq` (or `==`) operation,
the four equivalence-relation axioms (`eq_gnd_refl`, `eq_gnd_sym`,
`eq_gnd_trans`, `eq_gnd_congruent`) hold *by construction*: any
`Eq` instance in Rust, Java, Python, etc., is required to satisfy
reflexivity, symmetry, transitivity, and consistency with hashing.

In Coq, these axioms are then **acceptance contracts**: your
release documentation should state that the host implementation
of `gv_eq` is the host's `Eq::eq` instance, which the host's
language guarantees to satisfy the four laws.

`Print Assumptions bisim_I_HE` will report the four axioms by
name in the dependency list. Reviewers see the axioms and their
citations and accept them for the same reason `local_confluence`
or `type_preservation` are accepted: the underlying technique is
established (Bourbaki, Mac Lane & Birkhoff), and the application is
standard.

This is the common path for vendors. It minimises proof effort
without weakening the bisim's standing — the citations make
explicit what the host is being trusted to deliver.

The fifth axiom, `gv_match_eq_compat`, is **non-trivial** and
deserves attention. It says: when two grounded values are
`gv_eq`-equivalent, your custom matcher returns the same
BindingsSet for any pattern. This is **not** automatic from
host `Eq` — it is a property of *your specific custom matcher
implementations*. A matcher that hashes the grounded operand into
a non-deterministic data structure could produce different
bindings for promoted-equal numbers.

Most vendors accept this axiom too, by documenting that their
custom matchers respect host equality. If your matcher
implementations are clearly equality-respecting (no internal
state, no hash-key sensitivity), acceptance is the right call.

---

## 7.3 Strategy B — Discharge the axioms via concrete definitions

To go further, replace the Parameters with concrete `Definition`s
and prove the axioms become Qed `Lemma`s.

### Concrete definition of `gv_eq`

In your bisim file (`Examples/MyBisim.v` or in a host-specific
extension to `Grounded.v`):

```coq
(* Replace Parameter with concrete Definition. *)
Definition gv_eq_concrete (g1 g2 : grounded_value) : bool :=
  match g1, g2 with
  | YourTypeA x1, YourTypeA x2 => x1 =? x2
  | YourTypeB y1, YourTypeB y2 => y1 =? y2
  | _, _ => false
  end.
```

Then prove the four equivalence-relation laws as Qed lemmas:

```coq
Lemma gv_eq_concrete_refl :
  forall g, gv_eq_concrete g g = true.
Proof.
  intros [|]; simpl; apply Nat.eqb_refl.
Qed.

Lemma gv_eq_concrete_sym :
  forall g1 g2, gv_eq_concrete g1 g2 = gv_eq_concrete g2 g1.
Proof.
  intros [|] [|]; simpl;
    try reflexivity;
    apply Nat.eqb_sym.
Qed.

Lemma gv_eq_concrete_trans :
  forall g1 g2 g3,
    gv_eq_concrete g1 g2 = true ->
    gv_eq_concrete g2 g3 = true ->
    gv_eq_concrete g1 g3 = true.
Proof.
  intros [|] [|] [|]; simpl;
    try discriminate;
    intros H1 H2;
    apply Nat.eqb_eq in H1, H2;
    apply Nat.eqb_eq;
    transitivity (Nat.eqb _ _);
    auto.
Qed.
```

The Coq tactics will vary by host — for natural-number-based
grounded values, `Nat.eqb_*` is convenient; for string-based,
`String.eqb_*`; etc. In every case, the proof is mechanical
because the host's underlying equality satisfies the law by
construction.

### Concrete definition of `gv_match`

If your matcher dispatches on the grounded value and produces a
specific `BindingsSet`, define it concretely:

```coq
Definition gv_match_concrete (g : grounded_value) (p : atom)
                                          : list subst_list :=
  match g with
  | YourMatcherType params => …
  | _ => []  (* default: no custom match *)
  end.
```

Then prove `gv_match_eq_compat` becomes a Qed lemma:

```coq
Lemma gv_match_concrete_eq_compat :
  forall g1 g2 p,
    gv_eq_concrete g1 g2 = true ->
    gv_match_concrete g1 p = gv_match_concrete g2 p.
Proof.
  intros g1 g2 p Heq.
  unfold gv_match_concrete.
  destruct g1, g2; simpl in Heq;
    try discriminate;
    apply Nat.eqb_eq in Heq;
    subst;
    reflexivity.
Qed.
```

### Wiring the concrete definitions in

The mechanization declares `gv_eq` and `gv_match` as `Parameter`s.
To replace them with your concrete definitions, you have two
options:

- **Section/Module parameterisation.** Wrap your bisim proof in a
  Section parameterised over the abstract `gv_eq`, then
  instantiate the section with your concrete `gv_eq_concrete` to
  produce a fully-discharged theorem. This requires structuring
  `Grounded.v` itself with a Section.

- **Module type / functor.** Use Coq's module system: define a
  module type for the FFI contracts, and instantiate it with your
  concrete definitions. The bisim theorem then takes the module
  as an argument.

- **Private re-axiomatisation in your file.** Override the
  Parameters in your file with `Definition` (Coq lets you shadow
  Parameter names if you redeclare them locally) and prove the
  axioms become lemmas. This is the lightest-touch approach but
  is somewhat unidiomatic.

For most vendor proofs, the Section / functor approach is the
right level of abstraction. The mechanization currently uses
plain Parameter declarations, so adopting the functor approach
requires a small refactor of `Grounded.v` — see
`08-edge-cases.md` for the pattern.

---

## 7.4 The four equivalence axioms in detail

### `eq_gnd_refl`

```
∀ g : grounded_value,  gv_eq g g = true
```

**What the host provides.** Any reasonable equality function `==`
or `eq` is reflexive: every value equals itself. In Rust, this
is the contract of `PartialEq` (`a == a` always returns `true`).

**Why the axiom is necessary in the kernel.** In `Matching.v`'s
`Gnd × Gnd` matching case, the kernel checks `if gv_eq g1 g2 then
Some s else None`. The consumer lemma `match_atoms_gnd_refl`
proves: matching `(Gnd g)` against `(Gnd g)` always succeeds with
empty bindings. The proof rewrites `gv_eq g g` to `true` using
`eq_gnd_refl`, then unfolds the `if`. Without `eq_gnd_refl`, the
proof can't go through — `gv_eq g g` is opaque.

### `eq_gnd_sym`

```
∀ g1 g2 : grounded_value,  gv_eq g1 g2 = gv_eq g2 g1
```

**What the host provides.** Standard `Eq` implementations are
symmetric. In Rust's `PartialEq`, this is required by the trait
contract.

**Why necessary.** `match_atoms_gnd_sym` uses it to prove the
kernel matcher is symmetric on `Gnd × Gnd` operands, which is
needed for the spec §4.1.1 left-first dispatch to be observable
the same way regardless of operand position.

### `eq_gnd_trans`

```
∀ g1 g2 g3 : grounded_value,
  gv_eq g1 g2 = true →
  gv_eq g2 g3 = true →
  gv_eq g1 g3 = true
```

**What the host provides.** Transitivity is part of any well-
defined equivalence relation.

**Why necessary.** `match_atoms_gnd_trans` chains two matches
through a common intermediate. Used in proofs about query results
and chains of `(unify a b ...)` calls.

### `eq_gnd_congruent`

```
∀ g1 g2 : grounded_value,
  gv_eq g1 g2 = true →
  gv_type g1 = gv_type g2
```

**What the host provides.** Equivalent grounded values must report
the same type. For HE's `Number`, both `Integer` and `Float`
report `gv_type` as `Number`, so promotion-equal values
(`Integer 1 ≡ Float 1.0`) report the same type by construction.

**Why necessary.** `match_atoms_gnd_type_compat` ensures that
when two grounded atoms match (per `gv_eq`), they have equal
types — preventing weird situations where matching succeeds but
the resulting binding's type would clash. This protects type-
soundness arguments downstream.

**Pitfall.** If your host's `gv_type` is *too coarse* (e.g.
returns `Atom` for everything), `eq_gnd_congruent` is trivially
true but loses type information. If your `gv_type` is too fine,
two `gv_eq`-equal values might report different types, breaking
the axiom. The right level: match the type discrimination of your
host's actual type system.

---

## 7.5 `gv_match_eq_compat` in detail

```
∀ g1 g2 : grounded_value,  ∀ p : atom,
  gv_eq g1 g2 = true →
  gv_match g1 p = gv_match g2 p
```

**What the host provides.** Custom matchers respect `gv_eq` —
when two grounded values are equivalent, they produce the same
binding set for any pattern.

**Why this is non-trivial.** Unlike the four equivalence laws,
this is *not* automatic from any standard host contract. A
matcher could:

- **Hash-based dispatch.** If the matcher hashes the grounded
  value into a lookup table, `gv_eq`-equal values that hash
  differently would dispatch to different code paths and produce
  different `BindingsSet`s.
- **Pointer-based dispatch.** If the matcher checks reference
  equality first, two equal-by-value but different-by-reference
  values would short-circuit differently.
- **Stateful matcher.** If the matcher mutates internal state
  (counter, allocator), even calls with `gv_eq`-equal arguments
  could produce different outputs depending on state.

**The contract.** If your runtime supports custom matchers, your
matchers must be:

1. **Pure** in the matched arguments (no side effects, no
   internal state).
2. **Equality-respecting** with respect to `gv_eq`. If you don't
   enforce `gv_eq` directly, document the equivalence relation
   your matcher *does* respect, and use it instead.

**How to discharge.** If your custom matchers are pure functions
of `(grounded_value, atom)` whose only data dependence is on the
algebraic structure of the inputs, the axiom holds by
case-analysis on the matcher's structure. The proof shape is
typically:

```coq
Lemma my_matcher_eq_compat :
  forall g1 g2 p,
    gv_eq_concrete g1 g2 = true ->
    my_matcher g1 p = my_matcher g2 p.
Proof.
  intros g1 g2 p Heq.
  unfold my_matcher.
  destruct g1, g2; simpl in Heq;
    try discriminate Heq;
    (* For each pair where Heq is satisfiable *)
    try (apply <equality-decoder> in Heq; subst; reflexivity).
Qed.
```

If your matcher dispatches on the grounded type alone (and uses
the value only structurally), the proof is mechanical. If your
matcher inspects the value bit-pattern, you may need to rule out
the bit-pattern divergence between `gv_eq`-equal values.

---

## 7.6 The hybrid path

The most common workflow:

1. **Accept** `eq_gnd_refl`, `eq_gnd_sym`, `eq_gnd_trans`,
   `eq_gnd_congruent`. These are routine consequences of any
   correct host `Eq` instance. Document the host's `Eq`
   implementation in your release notes. Cite Bourbaki and
   Mac Lane & Birkhoff in your dependencies.

2. **Discharge** `gv_match_eq_compat` if you have custom
   matchers. The proof is small (one case per matcher type) and
   forces you to confront the equality-respecting requirement
   explicitly.

This way your `Print Assumptions` reports four axioms (the
equivalence laws) plus the host Parameters, and you've actively
proven the only non-trivial axiom.

---

## 7.7 Common host languages

### Rust

The host's `Eq` trait (or `PartialEq` + reflexivity guarantee)
gives you the four equivalence laws for free. `gv_eq` is bound to
`==` (operator). `gv_type` is bound to a type-classifying
function over your enum's variants. `gv_match` is bound to a
custom matcher trait method (e.g. `as_match_dyn`).

For the full path, expose the Coq `Definition`s as `extern fn`s
that the host can call, ensure the host's implementations
satisfy the contracts, and either accept (per release notes) or
prove (via `gv_match_eq_compat` discharge).

### Python

Python's `__eq__` is the natural binding for `gv_eq`.
Equivalence is by user contract. The interpreter doesn't enforce
`__eq__` to be symmetric/transitive/reflexive, so you must
document the contract in your release notes and verify (via
property-based testing) that your implementations comply.

### Java / Kotlin

`equals()` returning `true` corresponds to `gv_eq … = true`. The
JVM ABI requires `equals()` to be reflexive, symmetric, and
transitive (`Object.equals()` Javadoc). `gv_type` would be bound
to `getClass()` or a custom typeOf method. Custom matchers via
interface implementations.

### Compiled targets (e.g. another language)

If your runtime is a MeTTa-to-X compiler, the FFI axioms apply
to the *target language's* grounded representation. The same
analysis applies: identify the target's equality / matcher
operations and either accept or discharge per their
specifications.

---

## 7.8 Recap

```
   Strategy A: ACCEPT (4 of 5 axioms)
                Document host's Eq instance.
                Print Assumptions reports 4–5 axiom names.
                ~0 hours additional proof effort.

   Strategy B: DISCHARGE (provide concrete Definitions)
                Replace Parameters with Definitions.
                Prove all 5 axioms become Qed lemmas.
                Print Assumptions does NOT report them.
                ~1–3 days additional proof effort.

   HYBRID:      Accept 4 equivalence laws.
                Discharge gv_match_eq_compat.
                ~0.5–1 day additional proof effort.
```

Most vendors choose the hybrid path. The next document,
`08-edge-cases.md`, covers the harder situations: side-effect
streams, concurrency, partial conformance, and what to do when
your runtime exhibits behaviour HE doesn't.
