# §19 — Bisimilarity and Observational Equivalence

★ This section specifies the **observational equivalence** relation
between MeTTa implementations. Two implementations are **conformant**
with this spec if, on every program in the applicable conformance suite
(§20), their runs are observationally equivalent.

## 19.1 What is observable [N]

For any program execution `r = run(I, P)` of program `P` on
implementation `I`, the observable data are:

### 19.1.1 Result multi-set

The **multi-set** of final atoms in the per-directive result lists,
modulo:

- α-equivalence (§03.12) of each atom.
- Internal variable IDs (`#N`).
- Bindings application: each atom `a` observed is `θ · a` where `θ` is
  the bindings-in-effect at the atom's finishing frame; internal
  representation of bindings is not observable.

The **per-directive** result list is an ordered sequence; the
**within-directive** order is **not** observable (non-determinism
branch order is implementation-defined). Implementations MAY produce
results in any order within a directive; conformance tests comparing
results MUST sort or be marked order-insensitive.

### 19.1.2 Error multi-set

The multi-set of `(Error …)` atoms produced during evaluation. Not
order-sensitive. Compared modulo α-equivalence.

### 19.1.3 Side effect stream

A sequence of side-effect events:

- Stdout writes (from `println!`, `print-alternatives!`).
- Stderr writes (from `trace!`).
- Space-mutation events (from `add-atom`, `remove-atom`, `replace`)
  **within a single directive**.
- File I/O events (open, read, write, seek, close).
- External network events (DAS).

Under sub-profile ST (§21.2), the side-effect stream is a **total
order** induced by program-order happens-before. Under MT-Shared or
MT-Partitioned, it is the **happens-before partial order** of §21.7
(rule OBS-CONC); pairs of events on different threads with no
happens-before relation between them are unordered.

Side-effect ordering WITHIN A DIRECTIVE is constrained:

- **[N, sub-profile ST]** By the **branch-serialization rule** of
  §5.6.1: mutations from distinct non-deterministic branches MUST NOT
  interleave on the same space. The choice of which branch's
  mutations precede the other's remains implementation-defined, but
  once chosen, the branch serializes atomically. Two conforming ST
  implementations may therefore select opposite orders and still be
  bisimilar modulo per-directive result multi-sets; any conformance
  test that depends on the specific intra-directive order is
  constraining one implementation's scheduler and MUST be marked
  `order_significant: true`.

- **[N, sub-profiles MT-Shared / MT-Partitioned]** By causality
  only: a mutation cannot be observed before it happens, but
  interleaving is permitted per §21.7 happens-before. Two MT
  implementations may order side effects differently across
  independent non-deterministic branches without breaking
  bisimilarity. Conformance tests that rely on specific side-effect
  ordering MUST use `order_significant: true` and MUST be
  interpreted as a constraint on an implementation's particular
  scheduler, not as part of general bisimilarity.

**Observer notifications [N].** Space-mutation events in this stream
MAY also be delivered synchronously to Full-profile observers (§5.8).
Observer delivery preserves the happens-before ordering of the stream;
an observer's handler is synchronous with the mutation's linearization
point (§5.8.1 rule 3). Observer notifications are NOT a separate
stream event — they are reconstructible from the space-mutation events
already listed above — but a test or bisimilarity proof MAY use an
observer as the stream-collection mechanism, in which case the order
is determined by §5.8.1.

### 19.1.4 Termination status

Whether the program terminates (produces a final configuration). If
both implementations fail to terminate, they are equivalent w.r.t.
termination even though infinite behavior is not directly observable.

## 19.2 What is NOT observable [N]

The following are implementation-free degrees of freedom:

1. **Variable IDs.** Internal numeric IDs (`#N`) never leak.
2. **Plan ordering.** The LIFO plan in §06 is a scheduling aid; its
   particular traversal order is not observable.
3. **Stack-frame depth values.** As long as the `StackOverflow` policy
   (§6.3.3) is honoured for intentionally-deep recursions, depth numbers
   are invisible.
4. **Bindings internal representation.** Union-find vs. substitution
   vs. any other representation — only the resolved-value on each free
   variable of observable atoms is observed.
5. **GC, allocation, object identity.** Purely implementation detail.
6. **Timing.** CPU time, wall-clock time, memory usage.
7. **Result order within a directive** (unless explicitly marked).

## 19.3 α-equivalence for observations [N]

Because variable IDs are not observable, atom and bindings comparison
for observational equivalence proceeds modulo α. Specifically:

- Two result atoms `a₁, a₂` are considered equal for observation iff
  `a₁ ≡α a₂`.
- Two bindings `θ₁, θ₂` are considered equal for observation iff they
  are α-equivalent (§04.8.3), projected to the set of free variables in
  the observable atoms.

## 19.4 Observational equivalence relation `≈_obs` [N]

An alternative formulation via the denotational semantics: two
implementations are `≈_obs`-equivalent on a program iff their
`[[·]]_top` denotations (Appendix G §G.4) agree on the multiset of
result atoms and the side-effect stream. See §G.5.1 for the
adequacy theorem linking the denotational and operational forms.

Define

```
run(I, P) = ⟨ result_directives, error_multi_set, side_effect_stream, terminates? ⟩
```

where:

- `result_directives` is a list (per-directive list of result atoms,
  as multi-sets).
- `error_multi_set` is a multi-set of error atoms.
- `side_effect_stream` is an ordered list of side-effect events.
- `terminates?` is a Boolean.

Two runs `r₁ = run(I₁, P), r₂ = run(I₂, P)` are **observationally
equivalent**, written `r₁ ≈_obs r₂`, iff:

```
result_directives₁ ≡α,multi-set result_directives₂   (per-directive multi-sets compared modulo α)
error_multi_set₁   ≡α,multi-set error_multi_set₂
side_effect_stream₁ = side_effect_stream₂   (ordered equality — see §19.1.3 for scope)
terminates?₁       = terminates?₂
```

## 19.5 Bisimilarity [N]

Two implementations `I₁, I₂` are **bisimilar** iff for every program
`P` in the applicable conformance suite (§20),

```
run(I₁, P) ≈_obs run(I₂, P)
```

More strongly, we call them **universally bisimilar** if this holds
for every well-formed program `P` (not just those in the conformance
suite). Universal bisimilarity is the ideal; the conformance suite is
a practical approximation.

**Schedule-relative bisimilarity (sub-profile MT).** Under
sub-profiles MT-Shared and MT-Partitioned, the bisimilarity criterion
is extended per §21.8 (rule BISIM-CONC) to require equivalence under
every admissible schedule: for every schedule `σ₁` of `I₁` and every
schedule `σ₂` of `I₂`, the per-schedule observations
`run(I₁, P, σ₁) ≈_obs run(I₂, P, σ₂)`. Under sub-profile ST there is
exactly one admissible schedule, and this collapses to the rule
above.

## 19.6 Proof-obligation template [N]

To claim bisimilarity with the MeTTa-HE reference, an implementation
vendor exhibits a **simulation relation** `R ⊆ Conf_I × Conf_HE` with:

### R.1 Initial configuration agreement

For every source program `P`, the initial configurations
`C_init_I(P), C_init_HE(P)` satisfy `C_init_I(P)  R  C_init_HE(P)`.

### R.2 Step matching

For every `(C_I, C_HE) ∈ R`:

- If `C_I → C_I'` (a one-step kernel transition on the implementation),
  then there exists a sequence `C_HE →* C_HE'` with
  `(C_I', C_HE') ∈ R` and the observable-event prefix produced by the
  two transitions coincides.
- Symmetric: if `C_HE → C_HE'` then exists `C_I →* C_I'` matching.

### R.3 Observation compatibility

The projection of `R`-paired configurations to their observables
(result multi-set, error multi-set, side-effect stream) agrees
up to the quotients of §19.1.

### R.4 Termination preservation

`R`-paired configurations are either both terminating (both reach
final) or both non-terminating.

## 19.7 Worked example: bisimilarity for MeTTa-Mini [N, spec-3.0]

This section walks through a concrete instantiation of §19.6's R.1–R.4
template. The goal is to demonstrate how an implementation `I` proves
bisimilarity with HE on a small sub-language; readers building a
production implementation (MeTTaTron, MeTTaIL, etc.) can adapt this
template to their full surface.

### 19.7.1 The MeTTa-Mini sub-language

Define **MeTTa-Mini** as the syntactic and semantic subset of MeTTa
limited to:

- **Atoms.** Symbol, Variable, Expression (with arity ≥ 0). No
  Grounded atoms (excluded to avoid host-language semantics in this
  worked example).
- **Kernel ops.** `eval`, `chain`, `unify` (the three core kernel
  instructions; cf. §06.4, §06.6, §06.7).
- **Spaces.** A single static `Σ` containing user-supplied equation
  declarations `(= pattern result)`. No mutations. No imports.
- **Module context.** Trivial: a single top-level module with no
  pragmas.
- **Top-level.** Only `eval` directives `!a` are accepted.

This subset is small enough to enumerate every kernel rule that fires,
but expressive enough to demonstrate non-trivial reduction (recursive
function definitions, pattern matching with bindings, branching via
`unify`).

**Kernel reductions used.** From §06: E-EVAL-QUERY (when `eval`
matches a `(= pattern result)` equation in `Σ`), E-EVAL-NORED (when no
equation matches), E-CHAIN-START / E-CHAIN-CONT / E-CHAIN-DONE (chain
sequencing), E-UNIFY-MATCH / E-UNIFY-NOMATCH (unify branching),
E-EMPTY-DROP (Empty filtering at finished frames). Notably absent:
`function`/`return`, `cons-atom`/`decons-atom`, `collapse-bind` /
`superpose-bind`, `metta`, `context-space`, `call-native`.

### 19.7.2 The hypothetical implementation `I_mini`

`I_mini` is a hypothetical alternative MeTTa interpreter restricted to
MeTTa-Mini. It uses a **plan-as-list** scheduling discipline (LIFO,
matching HE) but represents bindings as a **substitution list** rather
than HE's union-find. The goal is to show that a different bindings
representation can be bisimilar.

**Configuration of `I_mini`.** A configuration `C^I` is a triple

```
C^I ::= ⟨ P^I, F^I, Σ ⟩
```

where:

- `P^I` — plan: list of `(atom, sub-list)` pairs.
- `F^I` — finished list: list of `(atom, sub-list)` pairs.
- `Σ` — space (immutable in MeTTa-Mini).

A **substitution list** `s = [(x₁, a₁), (x₂, a₂), …]` represents a
function from variables to atoms. Operations:

- `lookup(x, s)` — returns the first `aᵢ` with `xᵢ = x`, or `x` if no
  such entry.
- `extend(s, x, a)` — prepends `(x, a)` to `s`.
- `apply(s, a)` — recursively replaces variables in `a` with their
  lookups under `s`.

Substitution lists are an ordered representation of bindings; HE's
union-find is unordered. The two representations are observably
equivalent under §4.5.2 BindingsSet observational equivalence.

**Initial configuration.** For input atom `a₀` and space `Σ`:

```
C^I_init(a₀, Σ) = ⟨ [(a₀, ε)], ε, Σ ⟩
```

**Step relation `→ᴵ`.** Defined by direct transcription of the §06
rules used by MeTTa-Mini, with `apply(s, a)` substituted for HE's
`θ · a` and `extend(s, x, a)` substituted for `add_var_binding`.

### 19.7.3 The simulation relation `R`

Define `R ⊆ Conf_I × Conf_HE` as:

```
(C^I, C^HE) ∈ R  ⟺
  C^I.Σ = C^HE.Σ                                             (R.A)
  ∧ |C^I.P| = |C^HE.P|                                        (R.B)
  ∧ ∀ i ∈ [0, |C^I.P|).
      let (a^I, s^I) = C^I.P[i], (a^HE, θ^HE) = C^HE.P[i]
      in apply(s^I, a^I) ≡α θ^HE · a^HE                      (R.C)
  ∧ |C^I.F| = |C^HE.F|                                        (R.D)
  ∧ ∀ i ∈ [0, |C^I.F|).
      let (r^I, s^I) = C^I.F[i], (r^HE, θ^HE) = C^HE.F[i]
      in apply(s^I, r^I) ≡α θ^HE · r^HE                      (R.E)
```

In prose: `R`-related configurations have the same space, the same plan
length, the same finished length, and at every position the
already-substituted atom in `I` is α-equivalent to the
already-substituted atom in HE.

**Why this `R`?** It abstracts away the bindings representation
(substitution list vs union-find) by comparing only the **applied**
atoms — the §19.2 observation criterion. It compares pointwise on plan
and finished lists because §06's reductions are local (one plan
element at a time).

### 19.7.4 R.1 — Initial configuration agreement

**Lemma (R.1).** For every MeTTa-Mini program `P = !a₀`, the initial
configurations satisfy `(C^I_init(a₀, Σ), C^HE_init(a₀, Σ)) ∈ R`.

**Proof.** Direct from definitions:

- (R.A) Both initial configs use the same `Σ`.
- (R.B) Both plans have length 1.
- (R.C) For `i = 0`: `(a₀, ε)` on both sides; `apply(ε, a₀) = a₀ =
  ε · a₀`. α-equivalence is reflexive, so `a₀ ≡α a₀`. ✓
- (R.D) Both finished lists are empty (length 0).
- (R.E) Vacuously true (empty universal quantifier).

`R` holds. □

### 19.7.5 R.2 — Step matching

**Lemma (R.2-FORWARD).** For every `(C^I, C^HE) ∈ R` and every
one-step transition `C^I →ᴵ C^I′`, there exists a multistep
`C^HE ⇒*₆ C^HE′` such that `(C^I′, C^HE′) ∈ R` and the
observable-event prefixes coincide.

**Proof.** Case analysis on the kernel rule applied at the top of
`C^I.P`. We treat each MeTTa-Mini rule:

#### Case E-EVAL-QUERY

Suppose `C^I.P[0] = ((eval a), s^I)` and the §06 E-EVAL-QUERY rule
fires on the `I` side: a query `Σ ⊢ (= a $X) ⇝ Θ_q` produces a
non-empty BindingsSet `Θ_q = ⟦θ_q^1, θ_q^2, …⟧`. `I_mini` spawns one
new plan element per `θ_q^k` with the substitution list extended by
the new bindings.

By (R.C), the corresponding HE plan element is `(a^HE, θ^HE)` with
`apply(s^I, a) ≡α θ^HE · a^HE`. Since `Σ` is the same on both sides
and the query is structural (no custom matchers in MeTTa-Mini), HE's
E-EVAL-QUERY produces the same `Θ_q` modulo α (by §04 matching
determinism, §4.1.1). HE spawns the same number of new plan
elements with the same applied-atom contents.

Specifically, for each `k`:
- `I` side: `((return-template[θ_q^k]), extend(s^I, …))`.
- `HE` side: `((return-template[θ_q^k]), merge(θ^HE, θ_q^k))`.

The applied atoms are equal modulo α: `apply(extend(s^I, …),
return-template) ≡α merge(θ^HE, θ_q^k) · return-template`. (R.C)
holds for the new plan elements; (R.D) and (R.E) are unchanged.

The HE side completes in **one** step (E-EVAL-QUERY is a single rule).
✓

#### Case E-EVAL-NORED

The query produces empty `Θ_q`. Both `I_mini` and HE replace the plan
element with `(NotReducible, s^I)` / `(NotReducible, θ^HE)`
respectively. (R.C) holds since `NotReducible` is a Symbol with no
free variables: `apply(s^I, NotReducible) = NotReducible = θ^HE ·
NotReducible`. ✓

#### Case E-CHAIN-START

The plan element is `((chain a $x t), s^I)`. Both `I_mini` and HE
spawn an inner frame for evaluating `a` and a return frame for `(t
[result/$x])`. `R.B` is preserved (one plan element pops, two
push — net change +1, identical on both sides). (R.C) holds for each
new plan element by structural induction on `chain`. ✓

#### Case E-CHAIN-CONT (return from inner)

The inner `eval a` finishes with a result `r`. Both `I_mini` and HE
substitute `r` for `$x` in `t`. The substitution operations are
representationally distinct (substitution-list extend vs union-find
merge) but the resulting **applied** atoms agree:

```
apply(extend(s^I, $x, r^I), t)  ≡α  merge(θ^HE, {$x ↦ r^HE}) · t
```

This is the **substitution-correspondence lemma**: for any
substitution list `s` and union-find bindings `θ`, if `apply(s, a) ≡α
θ · a` for every `a`, then `apply(extend(s, x, b), a) ≡α merge(θ, {x ↦
b'}) · a` for every `a, b, b'` with `b ≡α b'`. The lemma follows from
α-equivalence's transitivity and the inductive structure of `apply` /
`merge`. ✓

#### Case E-UNIFY-MATCH

The plan element is `((unify a b then else), s^I)`. Both sides match
`a` against `b`. Per §04 matching determinism (§4.1.1), the resulting
BindingsSet is equal modulo α. If non-empty, both spawn one plan
element per result with the corresponding substitution / merge.
(R.C) holds. ✓

#### Case E-UNIFY-NOMATCH

Both sides take the `else` branch, replacing the plan element with
`(else, s^I)` / `(else, θ^HE)`. (R.C) holds by induction. ✓

#### Case E-EMPTY-DROP

The top plan element finishes with `Empty`. Both sides drop the
finished frame (do not append to `F`). `(R.D)` is preserved (both
finished lists unchanged). ✓

**Backward direction (R.2-BACKWARD).** Symmetric, swap `I` and `HE`
throughout. The proof is identical because each rule's premises and
conclusions are symmetric in the two sides.

By case exhaustion (the cases above cover every rule in MeTTa-Mini),
(R.2) holds in both directions. □

### 19.7.6 R.3 — Observation compatibility

**Lemma (R.3).** For every `(C^I, C^HE) ∈ R`, the observable
projections agree modulo §19.1 quotients.

**Proof.** The observables are:

1. **Result multi-set.** Per (R.D)-(R.E), `|C^I.F| = |C^HE.F|` and
   each pair is α-equivalent. The multi-set ⟦apply(s^I, r^I) | (r^I,
   s^I) ∈ C^I.F⟧ equals (modulo α and modulo multi-set order) the
   multi-set ⟦θ^HE · r^HE | (r^HE, θ^HE) ∈ C^HE.F⟧.

2. **Error multi-set.** MeTTa-Mini does not produce errors except
   through the E-EVAL-NORED rule (which produces `NotReducible`, not
   `Error`). The error multi-set is empty on both sides.

3. **Side-effect stream.** MeTTa-Mini has no side-effect-producing
   ops (no `println!`, `add-atom`, etc.). The stream is empty on
   both sides.

4. **Termination status.** Both `I_mini` and HE evaluate the same
   plan with the same step relation modulo bindings representation;
   per (R.2), the step counts match. If one terminates, so does the
   other.

All four observables agree. □

### 19.7.7 R.4 — Termination preservation

**Lemma (R.4).** For every `(C^I, C^HE) ∈ R`, `C^I` reaches a final
configuration via `→ᴵ*` iff `C^HE` reaches a final configuration via
`⇒*₆`.

**Proof.** By (R.2), each `→ᴵ` step is matched by a multi-step
`⇒*₆` (and vice versa). By (R.B)-(R.D), the plan and finished list
sizes track each other. A configuration is final iff the plan is
empty (size 0), so `C^I.P = ε ⟺ C^HE.P = ε`. Therefore termination
on one side implies termination on the other. □

### 19.7.8 Theorem: `I_mini` is bisimilar to `HE_mini`

By (R.1)-(R.4) and §19.6 simulation-relation framework:

**Theorem (BISIM-MINI).** For every MeTTa-Mini program `P`,
`run(I_mini, P) ≈_obs run(HE_mini, P)`.

**Proof.** Direct application of §19.5 with `R` as the simulation
relation. (R.1)-(R.4) are the four conditions required by §19.6. □

### 19.7.9 Mechanized proof (spec-3.0.1)

The proof of BISIM-MINI is mechanized in Rocq at
`mechanization/Examples/SmallSubLang.v`. The mechanization includes:

- The `I_mini` step relation as `Inductive step_I : config →
  config → Prop` (distinct from `Kernel.step` for HE_mini; uses
  `merge_extend` for chain-completion bindings).
- The `R_mini` simulation relation comparing applied atoms:
  `Definition R_mini (c_I c_HE : config) : Prop := ...`.
- Theorem `simulation_R1_init` (R.1, initial agreement): Qed.
- Theorem `simulation_R2_step_match_forward` (R.2-FORWARD,
  unconditional 8-case proof): Qed. The Step_I_Chain_Cont case
  invokes the substitution-correspondence lemma
  `apply_subst_extend_merge_eq`.
- Lemma `simulation_R2_step_match_backward_fresh` (R.2-BACKWARD
  under chain-variable freshness hypothesis): Qed.
- Theorem `simulation_R3_observe` (R.3, observation compatibility):
  Qed.
- Theorem `simulation_R4_terminate` (R.4, termination preservation):
  Qed.
- Theorem `bisim_I_mini_HE_mini` (forward unconditional + backward
  under freshness hypothesis): Qed.

All proofs are `Qed`-closed (no `Admitted`). The substitution-
correspondence lemma is mechanized in `mechanization/Bindings.v`:

- `Lemma apply_extend_equiv_merge_fuel` — the fuel-parameterized
  form: when `merge_extend s k v = Some s'`, then
  `apply_subst_fuel n s' a = apply_subst_fuel n (extend s k v) a`
  for any fuel `n`. Proven by induction over fuel + case analysis
  on lookup. Qed.
- `Lemma apply_extend_equiv_merge` — top-level corollary at
  apply_subst level. Qed.
- `Lemma apply_subst_extend_merge_eq` — top-level form using
  fuel-monotonicity. Qed.

The mechanization additionally includes Coq formalizations of the
broader spec (spec-3.0.1 ships):

- §3 Atoms with decidable equality, real α-equivalence (via
  canonicalization).
- §4.2 Bindings (substitution lists), merge operation, well-formedness
  invariants I1–I3.
- §4.3 Structural matching with BindingsSet output.
- §4.5 BindingsSet type.
- §5 Spaces (immutable equation lists) with insertion-order query.
- §6 Kernel SOS for {eval, chain, unify} (3 of 13 ops).
- §7 Top-level interpreter SOS skeleton (M-METTA-* subset).
- §8 Type system bidirectional judgments (synthesize, check, subtype,
  type_match).
- §3.6, §18.6.0, §4.16 Grounded atoms with FFI-contract axioms
  (`eq_gnd_congruent`, `gnd_match_pure`).
- §D.1 D-DET-MOD-PERM via local_confluence + newman_lemma axioms.
- §D.2 D-PLAN-ORDER via plan_order_independence axiom.
- §D.3 D-TURING via tm_encoding_correct axiom.
- §D.5 Type soundness via type_preservation, type_progress axioms.
- §G.5.1 Adequacy via adequacy_op_den axiom.

All declared axioms are citably-justified per spec §D.7.2's policy
(see `mechanization/PROOF_LOG.md` for the full citation table).

### 19.7.10 Generalizing to a full implementation

To bisimilarity-prove a full MeTTa implementation `I` against HE, the
above template extends as follows:

1. **More atoms.** Include Grounded atoms — define `R` to additionally
   require equality on grounded payloads via `eq_gnd` (§18.6).
   Congruence (§18.6.0) ensures the lemma still holds.

2. **More kernel ops.** Add cases for `function`/`return`,
   `cons-atom`/`decons-atom`, `collapse-bind`/`superpose-bind`,
   `metta`, `context-space`, `call-native`. Each case is a
   straightforward extension of the (R.2) case analysis.

3. **Mutable spaces.** Augment `R` to require equality of space
   contents (modulo §05.10 insertion order). Per (R.2), space
   mutations are spawned in lock-step on both sides.

4. **Module system.** Augment the runner-level state of `C^I` and
   `C^HE` with per-module pragma tables and import chains. Per the
   spec-3.0.4 revised §6.1.3 (kernel is module-context-free) and
   the per-module pragma scoping (§9.8.2), `R` requires the runner
   states to agree on pragma-table contents under each loaded
   module's import chain. The kernel-level configuration `⟨P, F, Σ⟩`
   does not carry module context.

5. **Side effects.** For programs using `println!`, `trace!`, etc.,
   (R.3) extends to require side-effect-stream equality (per §19.1.3).
   Under sub-profile ST, the branch-serialization rule (§5.6.1)
   ensures the streams agree as ordered lists.

6. **Concurrency (§21).** Under MT, `R` quantifies over schedules σ;
   bisimilarity requires per-schedule observation equality. This is
   the Schedule-Relative Bisimilarity of §19.5.

A full implementation's proof is **structural**: it follows MeTTa-
Mini's pattern but with more cases per rule and more conditions in
`R`. The work is bounded by the number of distinct kernel ops + atoms
+ side effects, which is finite and enumerable from §06, §03, §15.

## 19.8 Strong vs weak bisimilarity [I]

- **Weak** (observational, §19.5): this is the normative criterion.
  Two runs are equivalent if observable outputs agree; any number of
  internal steps may be interposed.
- **Strong** (step-by-step matching): an optional stricter relation
  where each internal step on one side matches a step on the other,
  modulo a silent-step τ. Useful only for implementers seeking
  lock-step debugging.

Only weak bisimilarity is required for conformance.

## 19.9 Non-determinism caveats [N]

### 19.9.1 `collapse-bind` ordering

The order of alternatives within a `collapse-bind` result expression
is implementation-defined (§06.11.4). Programs that compare a
`collapse-bind` output for equality MUST either sort the output or
mark the comparison order-insensitive.

### 19.9.2 Space iteration order [N, tightened in spec-3.0]

The order returned by `get-atoms` and `match` is **insertion order**
per §5.10. Spec-2.x left this implementation-defined; spec-3.0 pins
it. Programs MAY rely on `(collapse (get-atoms &self))` producing
atoms in add-order without sorting.

### 19.9.3 Custom grounded matcher results

Multi-valued custom-grounded matchers may return their BindingsSet in
any order (§04.3.3). Order is never part of the normative output.

### 19.9.4 Random number generation

Seeded RNG output is deterministic **within an implementation**; cross-
implementation bisimilarity of RNG output is not required (different
implementations may use different RNG algorithms). Programs that test
RNG output MUST either:

- Use a well-known, reproducible algorithm (not required to be part of
  the MeTTa spec), OR
- Test statistical properties rather than specific values, OR
- Be marked as implementation-specific.

### 19.9.5 `DistributedSpace` observability [N]

For spaces of type `DistributedSpace` (§5.4.1) whose implementation
observes the weakened rule EVENTUAL-L-SPACE (§21.3.1), the result
multi-set of a query is implementation-defined modulo the
EVENTUAL-L-SPACE constraint:

- Two replicas observed at the same wall-clock instant MAY return
  different result multi-sets for the same query (because
  propagation delay means one replica has not yet seen a mutation
  the other has).
- A single replica's results over a single-threaded sequence of
  queries are monotonic: once a mutation is observed, subsequent
  queries on the same replica continue to see it (subject to the
  query's own filtering).
- Cross-replica bisimilarity is NOT required: two implementations
  with replicas in different convergence states are equivalent iff,
  upon quiescence of all mutations, the replicas' final states
  agree.

Conformance tests that query a `DistributedSpace` MUST either:

1. Pin the test scenario to a known-converged state (e.g., perform
   a `das-barrier!` synchronisation when that primitive is
   available), OR
2. Mark the result as `order_significant: false` AND
   `replica_significant: false` (a new metadata flag reserved for
   distributed tests), in which case any convergence-consistent
   result passes.

## 19.10 IEEE 754 edge cases [N]

- **NaN equality.** `(== NaN NaN)` → `False`. NaN values in result
  atoms MUST be compared modulo NaN-equality in the observation
  (NaN ≡ NaN for observational purposes, even though `==` inside MeTTa
  returns False).
- **Signed zero.** `+0.0` and `-0.0` are structurally distinct grounded
  atoms but `(== 0.0 -0.0)` → True. Observational equivalence treats
  them as equal if the only operations that distinguish them are
  `/` (which can produce `+∞` or `-∞`).
- **Floating-point precision.** Two Float results that are not
  bit-identical but within ULP of each other are NOT considered equal
  by default. Conformance tests involving transcendental functions
  MUST specify the required precision.

## 19.11 Applying bisimilarity to programs [N]

For a program fragment `F` consisting of one `!`-directive with body
`a`, bisimilarity-of-`F` reduces to:

```
eval_multi_set(I₁, S, a)  ≡α,multi-set  eval_multi_set(I₂, S, a)
```

where `S` is the space in effect. Side effects must also agree as an
ordered stream.

For a multi-directive program, bisimilarity is applied per-directive
with the space state carried forward.

## 19.12 Relationship to conformance [N]

The conformance suite (§20) operationalises §19.5 by providing a finite
set of programs `P₁, …, Pₖ` whose outputs are specified. An
implementation passes conformance at profile `p` iff, for every test
`Pᵢ` in profile `p`'s suite, `run(I, Pᵢ) ≈_obs expected(Pᵢ)`.

## 19.13 Summary [N]

An implementation is conformant iff its observable behaviour (result
multi-set, error multi-set, side-effect stream, termination status)
agrees with the reference (modulo α, modulo multi-set order, modulo
the other caveats in §19.1) for every program in its conformance
profile.

## 19.14 Source reference [I]

This section is novel to this spec; MeTTa HE does not define a formal
observational equivalence. The specification here is informed by
general bisimulation theory (Park, Milner) and the specific structure
of MeTTa HE's execution model. The §19.7 worked example (added in
spec-3.0) is mechanized in `mechanization/Examples/SmallSubLang.v`.

## 19.15 Conformance tests [N]

No dedicated tests — §19 is the **criterion** against which the tests
of §20 are evaluated.
