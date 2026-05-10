# 08 — Implementer Workflow

This file is a concrete how-to for engineers building a MeTTa
runtime against the spec. The intent is to take you from "I
have read §00 and the chapter map" to "I have a Kernel-profile
runtime that passes T01–T04 of the conformance suite". After
that, the path to Core and Full is incremental.

If you have not yet read the spec's notation conventions, read
[`03-spec-conventions.md`](03-spec-conventions.md) first.

---

## 8.1 Prerequisites

Before starting:

- You have skimmed `spec/00-preamble.md` (notation, profiles,
  versioning).
- You know which **profile** and **sub-profile** you intend
  to target (see
  [`06-conformance-profiles.md`](06-conformance-profiles.md)
  and
  [`07-concurrency-sub-profiles.md`](07-concurrency-sub-profiles.md)).
- You have a host language (Rust, OCaml, C++, Java, …) and a
  general plan for how MeTTa atoms will be represented in it.
- You have access to the conformance harness in
  `../../verification/` and the test corpus in
  `../../conformance/`.

The recommended development sequence is **Kernel → Core →
Full**. Trying to skip directly to Full is rarely the fastest
path; the middle stages give you incremental test feedback.

---

## 8.2 Phase 1 — Kernel profile

**Goal.** A runtime that passes T01 (lexical), T02 (parsing),
T03 (matching), T04 (kernel) of the conformance suite.

### 8.2.1 The dependency order

The chapters of the spec are read in order, but they should be
*implemented* in roughly the same order. A practical sequence:

```
   §01 lexical          ─►  Tokeniser. Pass T01.
   §02 syntax           ─►  Parser → SyntaxNode. Pass T02.
   §03 atoms            ─►  Atom data type + 4 kinds + α-eq.
   §04 matching         ─►  match_atoms (the whole judgment). Pass T03.
   §05 spaces           ─►  GroundingSpace impl.
   §06 kernel SOS       ─►  Kernel interpreter. (Largely passes T04.)
   §07 top-level metta()─►  Top-level interpreter. (Finishes T04.)
   §08 type system      ─►  Bidirectional typing.
   §09 modules          ─►  Module loading + pragmas.
   §10 runner           ─►  Top-level event loop.
```

Each ⇒ stage produces a runtime that can be benchmarked
against the relevant test directories. The conformance harness
is happy to run a partial implementation; tests beyond your
current scope simply fail.

### 8.2.2 Per-op template

Every stdlib operation in §11–§16 follows the
**per-operation template** of `spec/00-preamble.md §0.11`. The
template's fields are walked in
[`examples/reading-a-stdlib-op.md`](examples/reading-a-stdlib-op.md).
The headline points are:

- **Signature** — the function signature in MeTTa type form.
- **Meta-type** — Pure / Stateful / Non-deterministic /
  Partial. This determines whether `chain` can dedup, whether
  the result is a multi-set or a singleton, and whether
  argument evaluation order matters.
- **Evaluation order** — Applicative (eager) / Normal (lazy)
  / Mixed. Applicative is the default for §07's `metta()`;
  the kernel itself uses normal order modulo `chain`.
- **Kernel elaboration** — for MeTTa-defined operations,
  this field references the relevant lines in
  `spec/H-stdlib-metta.md`. **You do not re-implement these
  ops**; you load `stdlib.metta` at runtime.
- **Semantics rule(s)** — formal SOS rules for grounded
  operations.
- **Errors** — every Error atom pattern emitted by the
  operation.
- **Conformance tests** — the T0N tests that exercise this
  operation.

A common implementer mistake is **re-implementing every
stdlib operation in the host language**. Most are MeTTa code
already (Appendix H). The host-language work is restricted to
grounded operations: arithmetic, I/O, FFI.

### 8.2.3 Atom representation

The four atom kinds are normatively defined in §03. A typical
Rust representation:

```rust
enum Atom {
    Symbol(SymbolId),
    Variable(VarName, VarId),
    Expression(Vec<Atom>),
    Grounded(Box<dyn Grounded>),
}
```

Decisions you must make:

- **Symbol interning.** Strings as identifiers are common;
  interning improves cache locality but adds a global table.
- **Variable IDs.** Variables carry a name and an integer ID
  (§03.3). The ID disambiguates fresh variables introduced by
  matching. ID assignment is the runtime's responsibility;
  the spec only requires that two distinct fresh variables
  have distinct IDs.
- **Grounded atom interface.** Implement the `Grounded`
  trait or its equivalent (§18). This is the FFI contract.

### 8.2.4 Bindings representation

Bindings are formally a finite map from variables to atoms,
plus a union-find structure on variables (§04.2). Two
implementations are common:

- **Substitution list.** A list of `(Variable, Atom)` pairs.
  Simpler; slower for large bindings.
- **Union-find.** A disjoint-set forest on variables, with
  representatives mapped to atoms. Faster; more complex.

The Rocq mechanization at `../../mechanization/Bindings.v`
uses substitution lists for clarity. Your runtime can use
either, *as long as `θ · a` (apply bindings to atom) agrees*
with the spec.

### 8.2.5 Matching: the heart of the kernel

§04 is the longest spec chapter. Implementing `match_atoms` is
the largest single task in Phase 1. The 16-pair table in
§4.3.2 is exhaustive; if your implementation handles every
pair, it is complete.

**Algorithm sketch** (informative, follows the rules):

```
match_atoms(a, b, θ):
    a' = θ · a
    b' = θ · b
    case (MT(a'), MT(b')) of
        (Symbol s₁,    Symbol s₂)    → if s₁ = s₂ return {θ} else {}
        (Variable x,   *)            → return {θ ⊕ {x ↦ b'}}
        (*,            Variable y)   → return {θ ⊕ {y ↦ a'}}
        (Expression e₁, Expression e₂) →
            if arity(e₁) ≠ arity(e₂) return {}
            return component-wise fold(e₁, e₂, θ)
        (Grounded g, *) if has_custom_match(g) →
            return g.custom_match(b')
        (*, Grounded g) if has_custom_match(g) →
            return g.custom_match(a')
        (Grounded g₁, Grounded g₂) →
            if gv_eq(g₁, g₂) return {θ} else {}
        otherwise → return {} (kind mismatch)
```

The `θ ⊕ {x ↦ b'}` operation must check whether `θ` already
binds `x` to a different value (in which case the result is
empty — extension *fails*, not silently shadowed).

### 8.2.6 Variables — fresh-ID protocol

The variable ID is the most subtle piece of §03 + §04. In
particular:

- When matching introduces a *new* variable (e.g.,
  destructuring a partially-bound expression), it must use a
  *fresh* ID — one not in `dom(θ)`.
- The ID assignment must be deterministic enough that
  conformance tests pass; the harness compares atoms modulo
  α-equivalence (canonicalised IDs), so the *exact* IDs do
  not matter, but they must be *self-consistent* within a run.

A common bug: leaking internal IDs across kernel boundaries.
Stable on the inside, but observably different from HE on the
outside. Catch this with `T03-matching/032-fresh-vars.metta`
and similar.

### 8.2.7 Kernel SOS — the inner loop

§06 defines the kernel as a small-step transition system on
configurations `⟨P, F, Σ⟩`. The interpreter loop is
straightforward:

```
loop:
    if P is empty → return F
    let (head, P_rest) = pop_front(P)
    let (P', F', Σ') = apply_step(head, P_rest, F, Σ)
    P, F, Σ := P', F', Σ'
```

The substantive content is `apply_step`: it reads the head's
operator and dispatches to the appropriate rule. There are
~25 named rules; each is one match arm in `apply_step`.

Implementation order for the kernel ops:

1. `eval` (§6.4) — pulls equations from the space.
2. `chain` (§6.6) — sequential composition.
3. `unify` (§6.7) — pattern unification.
4. `cons-atom`, `decons-atom` (§6.8, §6.9).
5. `function`, `return` (§6.10, §6.11).
6. `evalc` (§6.5).
7. `collapse-bind`, `superpose-bind` (§6.12).
8. `metta`, `context-space`, `call-native`.

T04 has 85 tests; expect to pass them in roughly that order.

### 8.2.8 Top-level interpreter

§07's `metta()` is built on top of the kernel. The top-level
configuration is a 5-tuple `⟨a, T, Σ, μ, R⟩` (input atom,
expected type, space, module context, result accumulator).

`metta()` is type-driven: it dispatches by inspecting the
expected type `T` and the meta-type of `a`. The 28+ rules in
§07 cover every dispatch path.

Most of the bug-fixing in Phase 1 happens in the top-level
interpreter, not the kernel. Common issues:

- **Tuple-first dispatch.** The §7.5 rules (revised in
  spec-3.0.4) require that tuple-shaped expressions (those
  with a known head) dispatch to `interpret_function` /
  `interpret_args` *before* falling through to general
  expression rules. Violating this leads to early-return on
  expressions that should be evaluated component-wise.
- **Type cast.** §7.4 specifies when `type_cast` is
  inserted; failing to insert it produces silent
  type-coercion divergence.

---

## 8.3 Phase 2 — Core profile

**Goal.** Pass T05 (typing) and T06 (stdlib).

Once Kernel is solid, Core mostly *adds*:

- Type-system completeness (§08). Most §08 functionality is
  already implemented for §07's type-cast machinery; T05's
  56 tests exercise edge cases (subtyping, function arrows,
  the `%Undefined%` escape).
- `stdlib.metta` loaded as MeTTa source (Appendix H).
- Grounded operations not yet implemented: full arithmetic
  (§13), space operations (§14), debug (`trace!`,
  `assert-equal`, `=alpha`) (§15), strings (§16).

T06 has 120 tests; most pass automatically once `stdlib.metta`
loads. Failures usually point to missing grounded ops or
divergent implementations of arithmetic / boolean operations.

---

## 8.4 Phase 3 — Full profile

**Goal.** Pass T07 (integration) and applicable
feature-gated tests.

- Implement §17's builtin modules (random, fileio, json,
  das, catalog) — but only those whose feature gate you
  declare. Tests for omitted features are skipped, not
  failed.
- Implement §18's foreign-atom FFI contract. The 5 axioms —
  `eq_gnd_refl`, `eq_gnd_sym`, `eq_gnd_trans`,
  `eq_gnd_congruent`, `gv_match_eq_compat` — are properties
  your FFI contract MUST satisfy. Each is referenced in
  [`../verification/07-ffi-axioms-discharge.md`](../verification/07-ffi-axioms-discharge.md);
  do not duplicate that content here, but read it before
  implementing FFI.
- Implement bisimilarity reporting and the harness contract
  per §19, §20. The harness already exists at
  `verification/run-conformance.py`; your runtime needs to
  satisfy the CLI contract `<binary> <metta-file>` →
  per-directive stdout, exit 0.

T07 has 30 tests; they exercise multi-feature integration
(e.g., a program that uses files, JSON, modules, and the type
system together).

---

## 8.5 Common implementer mistakes

A list, in rough order of how often each appears:

1. **Re-implementing stdlib in host language.** Most stdlib
   ops are MeTTa-defined in `spec/H-stdlib-metta.md`. Load
   that file at runtime; do not re-implement.
2. **Variable-ID leaking.** Internal IDs visible in test
   output. Canonicalise atoms when emitting per the
   harness's α-canonicalisation in
   `verification/conformance_harness/alpha.py`.
3. **Multiset vs. list confusion.** Matching, BindingsSet,
   `results` in `.expected.yaml` are all multisets. Treating
   them as ordered lists leads to spurious failures on tests
   that have multiple solutions.
4. **Ignoring branch serialization.** §5.6.1 fixes the order
   in which branches of a non-deterministic computation are
   serialized when emitted to the finished list. Custom
   branch ordering is a conformance failure.
5. **Skipping the per-op template.** Every stdlib op has a
   complete spec following the §0.11 template. Implementing
   from memory of the function name leads to subtle errors;
   read the template.
6. **Pragma scoping.** §9.8.2 mandates per-module pragma
   scoping with parent-fallback. HE has a known bug here
   (§E.9.U) where pragmas leak globally. Spec-conforming
   implementations follow §9.8.2; flag the divergence in
   `expected_failures` for the relevant tests.
7. **Custom-matcher asymmetry.** §4.1.1 specifies left-first
   dispatch: if `a` has a custom matcher, use it; else if
   `b` has one, use it; otherwise default. Implementations
   that try to be "smarter" by symmetric dispatch end up
   non-conformant.
8. **Error atom shape.** Errors are atoms, not strings.
   `(Error <atom> BadType)` is correct;
   `"BadType: expected Number"` is not. See
   `spec/C-errors.md`.
9. **Module-local atoms versus global atoms.** §09 fixes
   the visibility rules; common bug is leaking imported
   atoms into the importer's space without `import!`'s
   namespacing.
10. **Skipping Appendix C.** The error taxonomy is normative;
    emitting an error pattern not listed in Appendix C is a
    conformance failure even if the prose looks reasonable.

---

## 8.6 Tooling integration

While developing:

- Run the harness incrementally on the directory you are
  working on:
  ```
  python3 ../../verification/run-conformance.py \
      --target ./target/debug/my-runtime \
      --conformance-dir ../../conformance/T03-matching
  ```
- Track expected failures in a manifest as you go (see
  [`06-conformance-profiles.md §6.3`](06-conformance-profiles.md#63-the-profile-manifest-profileyaml)).
- After Kernel passes, switch to the cross-reference tooling:
  ```
  ../../verification/xref-check.sh
  ../../verification/symbol-coverage.sh
  ../../verification/he-coverage.sh
  ```
  These catch drift early.
- For a final release, run
  ```
  ../../verification/verify-all.sh
  ```
  which orchestrates every check.

The conformance docs in
[`../conformance/`](../conformance/) walk through each tool in
detail.

---

## 8.7 Bisim proof: the formal complement to conformance testing

Conformance tests are *empirical* evidence. A
**bisimulation proof** in the Rocq mechanization at
`../../mechanization/` is *formal* evidence: a
mechanically-checkable theorem that your runtime is
observationally equivalent to HE for **every** program (not
just the 463 in the corpus).

This is optional but valuable. Vendors who want a
*third-party-verifiable* claim — anyone can clone the proof,
run `make`, and confirm independently — should follow
[`../verification/06-bisim-proof-recipe.md`](../verification/06-bisim-proof-recipe.md).

The two efforts are orthogonal: pass the conformance tests as
empirical evidence; produce a Rocq proof as formal evidence.
A mature implementation has both.

---

## 8.8 What to read next

- **You are starting Kernel.** Read
  [`examples/tracing-a-kernel-rule.md`](examples/tracing-a-kernel-rule.md)
  and `spec/06-kernel-semantics.md` together.
- **You are working on the matcher.** Read
  [`examples/walking-a-judgment.md`](examples/walking-a-judgment.md)
  and `spec/04-matching.md` together.
- **You are working on stdlib.** Read
  [`examples/reading-a-stdlib-op.md`](examples/reading-a-stdlib-op.md)
  and `spec/H-stdlib-metta.md` together.
- **You want to run the harness.** Go to
  [`../conformance/05-running-the-harness.md`](../conformance/05-running-the-harness.md).
- **You want to do a bisim proof.** Go to
  [`../verification/06-bisim-proof-recipe.md`](../verification/06-bisim-proof-recipe.md).
