# §21 — Concurrency Model

★ This section specifies the MeTTa language semantics under
concurrent execution. It applies to implementations that expose
spaces, runners, or evaluation to more than one concurrent execution
unit. Single-threaded implementations satisfy this section trivially
(see §21.2 and §21.8).

## 21.1 Scope and definitions [N]

Concurrency is an OPTIONAL capability of a conforming MeTTa
implementation. An implementation that does NOT support concurrent
access to spaces or runners is conformant at any profile (§00.3)
without further obligation; this section's rules become vacuous when
the number of concurrent execution units is one. An implementation
that DOES support concurrent access MUST satisfy §21.3–§21.10 for
every well-formed program and every conformance test.

**Definitions [N].**

- **Thread** — an abstract unit of concurrent execution. The spec
  does not bind "thread" to OS threads, OS processes, green threads,
  fibers, async tasks, or actors; any abstraction that can execute
  MeTTa operations independently and in parallel with other such
  abstractions is a thread for §21's purposes.

- **Concurrent operations** — two operations are *concurrent* iff
  they are executed on different threads and neither strictly
  happens-before the other (§21.1 below).

- **Sequential operations** — two operations are *sequential* iff
  one strictly happens-before the other.

- **Happens-before (`<_hb`)** — the smallest transitive relation
  over operations such that:
  (i) for operations on the same thread, program order is
      happens-before;
  (ii) the linearization order of any two operations on the same
       space (§21.3) is happens-before for the second operation
       relative to the first;
  (iii) `change-state!` and `compare-and-swap-state!` on a state
        atom create a happens-before edge from the writer to the
        next reader on any thread (§21.5);
  (iv) `await!` on a thread handle (§21.13.2) creates a
       happens-before edge from every operation in the awaited
       thread to the calling thread's continuation;
  (v) `await-barrier!` (§21.13.3) creates a happens-before edge
      from every operation completed before the barrier on any
      thread to every operation initiated after the barrier on
      the calling thread.

- **Synchronisation operation** — any space operation (§5.2),
  state-atom operation (§14.5), or concurrency primitive (§21.13).

- **Linearization point** of a synchronisation operation — the
  instant between its invocation and its return at which its
  effect becomes visible to every thread (§21.4).

- **Schedule** — a total order over synchronisation operations
  consistent with happens-before. Multiple schedules MAY be
  admissible for a single program; the schedule chosen is generally
  not under MeTTa-program control.

## 21.2 Concurrency sub-profiles [N]

To avoid forcing every implementation to support concurrency, this
section defines three **sub-profiles**, orthogonal to the
Kernel/Core/Full profiles of §00.3:

| Sub-profile           | Concurrent threads | Spaces                                                                                          | State atoms      |
|-----------------------|--------------------|-------------------------------------------------------------------------------------------------|------------------|
| **ST** (default)      | 1                  | Single-owner                                                                                    | Single-writer    |
| **MT-Shared**         | ≥ 2                | Shared across threads with per-space linearization (§21.3)                                      | Atomic (§21.5)   |
| **MT-Snapshot**       | ≥ 2                | As MT-Shared plus atomic conjunctive queries (§21.4 rule MT-SNAPSHOT). Strictly stronger than MT-Shared. | Atomic (§21.5)   |
| **MT-Partitioned**    | ≥ 2                | Each space owned by exactly one thread; cross-thread access only via message passing (out of scope) | Per owner only |

An implementation declares its sub-profile in its conformance
report. A `Core + ST` implementation must pass all Core tests; a
`Core + MT-Shared` implementation must pass Core tests AND the MT
sub-set of T08 (§21.16). The default is **ST**: programs and tests
that do not declare otherwise assume a single thread.

**Rationale [I].** Real MeTTa hosts span the spectrum: HE is ST
(`Rc<RefCell<>>` throughout the kernel); a future host built on
`Arc<RwLock<>>` would be MT-Shared; an actor-backed runtime would be
MT-Partitioned. The sub-profile mechanism lets §21 apply to all
without forcing any single concurrency model.

## 21.3 Per-space linearizability [N]

**Rule (L-SPACE).** Under MT-Shared, for every space `Σ` the set
of operations applied to `Σ` by all threads MUST be equivalent to
some total order `<_Σ` (a *linearization*) such that:

1. `<_Σ` is consistent with happens-before: if `op₁ <_hb op₂` then
   `op₁ <_Σ op₂`.
2. Each operation appears **atomic** in `<_Σ`: it takes effect at
   exactly one instant (its *linearization point*, §21.4) between
   invocation and return.
3. Every thread that observes the result of an operation on `Σ` sees
   a state of `Σ` consistent with the prefix of `<_Σ` ending at that
   operation's linearization point.

Per-space linearizability does NOT extend across distinct spaces:
operations on different spaces are totally ordered only when
connected by happens-before.

**Commentary [I].** Per-space linearizability is the strongest
practical model that preserves the single-threaded semantics of
§5.6 as a limiting case. Snapshot isolation (where a single read
sees a consistent snapshot but later reads on the same thread may
see different snapshots) is available as an optional refinement:
see §21.4 rule MT-SNAPSHOT. Eventual consistency is also
available as an opt-in for distributed spaces: see §21.3.1 below.

### 21.3.1 Distributed spaces and eventual consistency [N, formalized in spec-3.0]

#### 21.3.1.1 Replica state machine [N, spec-3.0]

A `DistributedSpace`-typed space (§5.4.1) is implemented by one or more
**replicas** `R_1, R_2, …, R_n` interconnected by a network. Each
replica `R_i` has:

- **Local atom-set** `Σ_i` — the atoms locally stored at `R_i`.
- **Vector clock** `VC_i ∈ ℕ^n` — `VC_i[j]` is the count of mutations
  from replica `R_j` that `R_i` has observed.
- **Pending queue** `Q_i` — mutations originated elsewhere but not yet
  applied locally.

Initially, `VC_i = (0, 0, …, 0)` and `Σ_i = ∅` and `Q_i = ε` for every
`i`.

#### 21.3.1.2 Mutation events [N, spec-3.0]

When a mutation `m` (`add-atom`, `remove-atom`, or `replace`) is issued
at replica `R_i`:

1. `R_i` increments `VC_i[i]` to `VC_i[i] + 1`.
2. `R_i` applies `m` to its local atom-set `Σ_i`.
3. `R_i` tags `m` with the new vector clock `VC_i` and broadcasts the
   tagged tuple `(m, VC_i, i)` to all other replicas.

When a tagged mutation `(m, VC_origin, j)` arrives at replica `R_i`:

1. `R_i` enqueues `(m, VC_origin, j)` in `Q_i`.
2. `R_i` repeatedly dequeues mutations whose `VC_origin` is
   **causally-deliverable** at `R_i` (i.e., `VC_origin[j] = VC_i[j] + 1`
   AND `∀ k ≠ j. VC_origin[k] ≤ VC_i[k]`):
   - Apply `m` to `Σ_i`.
   - Update `VC_i[j] := VC_origin[j]`.

#### 21.3.1.3 Cross-replica happens-before [N, spec-3.0]

For two mutation events `e₁` (originated at replica `R_a` with vector
clock `VC₁`) and `e₂` (originated at replica `R_b` with vector clock
`VC₂`):

```
e₁ →_hb_DAS e₂   ⟺   VC₁ ≤ VC₂   AND   VC₁ ≠ VC₂
```

where `≤` is the pointwise partial order on vector clocks
(`v ≤ v' ⟺ ∀ i. v[i] ≤ v'[i]`).

This `→_hb_DAS` is the cross-replica extension of the §21.7
happens-before relation. It enables programs to reason about causality
across replicas without requiring a global wall-clock.

#### 21.3.1.4 EVENTUAL-L-SPACE rule [N, formalized in spec-3.0]

**Rule (EVENTUAL-L-SPACE).** A space whose declared type is
`DistributedSpace` (§5.4.1) MAY weaken L-SPACE to the following
rule instead of the L-SPACE of §21.3:

1. **Eventual delivery [N].** Every mutation applied at any replica
   eventually appears in every other replica's atom-set. Formally:
   for every mutation `m` issued at `R_i` at time `t`, there exists
   a finite time `t' ≥ t` such that for all replicas `R_j` and all
   times `t'' ≥ t'`, if no mutation invalidates `m` (e.g., a
   subsequent `replace` or `remove-atom`) before `t''`, then
   `Σ_j(t'')` contains the effect of `m`.

2. **Causal consistency [N].** The per-replica order of operations
   on each `R_i` is a **prefix of some global linearization** `<_Σ`
   consistent with `→_hb_DAS`; i.e., each replica sees a
   causally-consistent prefix. Formally: there exists a total order
   `<_Σ` on all mutation events such that for every pair `e₁, e₂`
   with `e₁ →_hb_DAS e₂`, `e₁ <_Σ e₂`, AND each replica's local
   sequence is a prefix of `<_Σ` restricted to events that have been
   delivered to that replica.

3. **No global instantaneous snapshot [N].** Two concurrent readers
   on distinct replicas MAY observe the same mutation at different
   wall-clock times. Cross-replica reads do NOT provide a single
   global snapshot.

4. **Per-replica monotonicity [N].** Happens-before edges established
   through a single replica are preserved on that replica:
   per-replica reads respect read-own-writes (a mutation followed by
   a query on the same replica MUST observe the mutation) and
   monotonic reads (once an atom is observed at `R_i`, subsequent
   queries on `R_i` continue to observe it until a mutation removes
   it).

5. **Cross-replica synchronization via `das-barrier!` [N, spec-3.0].**
   Cross-replica happens-before between two operations on distinct
   replicas requires explicit synchronization through the
   `das-barrier!` primitive (§21.13.5). After a successful
   `das-barrier!` call on replica `R_i` at time `t`:
   - `R_i.Σ` reflects every mutation issued at any replica with
     vector clock `<_Σ` the barrier's vector clock (the barrier's
     vector clock is the max of all replica VCs at `t`).
   - Subsequent mutations issued at `R_i` happen-after every
     pre-barrier mutation across all replicas.

A `DistributedSpace`-typed space that **does** satisfy L-SPACE
(e.g., a single-replica configuration) is still conforming;
EVENTUAL-L-SPACE is a weakening, not a strengthening.

#### 21.3.1.5 Convergence guarantee [N, spec-3.0]

**Property (DAS-CONVERGENCE).** When the network is quiescent (no new
mutations issued, all in-flight mutations delivered), all replicas
converge:

```
∀ i, j ∈ [1, n].  Σ_i = Σ_j   AND   VC_i = VC_j
```

This is the standard CRDT convergence property. Implementations of
`DistributedSpace` MUST achieve convergence within a bounded delay of
network quiescence (the bound is implementation-specific; the
convergence itself is guaranteed).

#### 21.3.1.6 Observability consequences

See §17.4 (DAS) for per-operation behaviour and §19.9.5 for the
bisimilarity caveat that this weakening introduces.

#### 21.3.1.7 Rationale [I]

Linearizability is incompatible with wide-area replication (latency
and partition tolerance demand weaker models). Forcing DAS to be
linearizable would make Full-profile conformance impossible on any
realistic network. The opt-in `DistributedSpace`-subtype mechanism
keeps the default semantics (L-SPACE) intact for in-memory spaces
while allowing distributed backends to claim conformance with the
appropriate weakening.

The vector-clock formalization (added in spec-3.0) makes the
causal-consistency and convergence guarantees mathematically precise,
enabling rigorous bisimilarity proofs across distributed
implementations.

## 21.4 Linearization points per operation [N]

For each operation listed in §5.2, §5.4, §14.4, and §14.5, the
linearization point is specified below.

| Operation                           | Linearization point                                                                                 |
|-------------------------------------|-----------------------------------------------------------------------------------------------------|
| `new-space`                         | Return; the fresh space is empty and visible to every thread holding its reference                  |
| `add-atom(Σ, a)`                    | The instant at which `a` becomes visible to subsequent queries on `Σ`                               |
| `remove-atom(Σ, a)`                 | The instant at which `a` becomes invisible to subsequent queries AND the return value is determined |
| `replace(Σ, a, b)`                  | A single instant atomically removing `a` and inserting `b`; no thread observes a torn state         |
| `query(Σ, q)` (non-conjunctive)     | Some instant during the call; the returned multi-set reflects the snapshot of `Σ` at that instant   |
| `query(Σ, (, q₁ … qₙ))` (conjunctive)| Each sub-query `qᵢ` has its own linearization point; sub-queries are NOT jointly atomic              |
| `subst(Σ, pat, templ)`              | Same as `query`; substitution is local                                                              |
| `get-atoms(Σ)`                      | The instant at which the returned snapshot is fixed                                                 |
| `atom_count(Σ)`                     | Some instant during the call                                                                        |
| `new-state(v)`                      | The instant at which the fresh cell becomes accessible                                              |
| `change-state!(s, v)`               | The instant at which `s` transitions to value `v`                                                   |
| `get-state(s)`                      | The instant at which the returned value is read                                                     |
| `compare-and-swap-state!(s, o, n)`  | The instant at which the swap is decided (success or failure)                                       |
| `register_observer(Σ, O)`           | The instant at which `O` is added to `Σ`'s observer registry; registrations happen-before every mutation whose linearization point strictly follows (§5.8.2). |
| `unregister_observer(ref)`          | The instant at which `ref` is removed from its space's observer registry; subsequent mutations do NOT notify the unregistered observer (§5.8.3). |

**Conjunctive query weakening [N].** A conjunctive query
`(, q₁ … qₙ)` is specified in §05.3 as a sequence of sub-queries
with forward binding propagation. Under MT-Shared, this sequential
decomposition is preserved: each sub-query has its own linearization
point. Concurrent mutations between sub-queries are permitted and
may produce result multi-sets that no single global state of `Σ`
could have produced. Programs requiring snapshot consistency across
conjunctive sub-queries MUST serialise externally, OR run under an
MT-Snapshot-conforming implementation (rule MT-SNAPSHOT below).

**Snapshot refinement [N, optional, MT-Snapshot sub-profile].**

**Rule (MT-SNAPSHOT).** Under sub-profile MT-Snapshot, each
conjunctive query `(, q₁ … qₙ)` on a single space `Σ` linearises as
a single atomic unit: there is exactly one linearization point for
the whole conjunctive query, and all sub-queries `q₁ … qₙ` execute
against the same snapshot of `Σ` at that point. Individual
sub-queries do NOT expose independent linearization points.

Every MT-Snapshot-conforming implementation is also MT-Shared-
conforming (MT-SNAPSHOT narrows the set of admissible schedules by
disallowing interleaving *within* a conjunctive query, but every
schedule admissible under MT-SNAPSHOT is also admissible under
MT-Shared; the converse does not hold).

Cross-query snapshot isolation (a single consistent snapshot held
across multiple queries) is NOT part of MT-Snapshot; two successive
conjunctive queries MAY see different snapshots. Programs needing
cross-query isolation MUST use multi-version concurrency control
at the application level.

**Rationale for conjunctive weakening [I].** Even single-threaded
HE re-reads the space for each sub-query (`complex_query` in
`hyperon-space/src/lib.rs`), so the MT-Shared weakening preserves
the existing observable behaviour rather than strengthening it.
MT-Snapshot is offered as an opt-in strengthening for
implementations that can cheaply hold a read-lock across all
sub-queries of a conjunction (e.g., `Arc<RwLock<_>>`-backed
spaces).

## 21.5 State-monad atomicity [N]

The state-monad operations of §14.5 acquire concurrency-aware
specifications under MT-Shared:

**Rule (S-WRITE).** Under MT-Shared, `change-state!(s, v)` MUST
appear atomic with respect to all other state operations on `s`.
No thread observes a state of `s` between the pre-write and
post-write values. The default semantics is *atomic write* (not
compare-and-swap); programs requiring CAS MUST use
`compare-and-swap-state!` (§21.13.4).

**Rule (S-RMW).** A `get-state` followed by `change-state!` on the
same thread, where the new value is computed from the read value,
is **NOT** atomic as a pair. An interleaving thread MAY observe
the cell in a different state between the read and the write.
Programs requiring atomic read-modify-write MUST use
`compare-and-swap-state!` (§21.13.4).

**Rule (S-TYPE-IMMUT).** A state atom's wrapped *type* is
immutable after creation; only the wrapped value is mutable
through `change-state!`.

## 21.6 Evaluation concurrency [N]

**Rule (E-RUNNER).** A MeTTa **runner** (§10.1) is a single
abstract concurrent execution unit. Each runner processes
directives sequentially in the order they appear in its input
stream. An implementation MAY run multiple runners concurrently
in a single host process (§10.12); each such runner is a separate
thread for §21's purposes.

**Rule (E-STEP).** Within a single runner, the kernel step
relation `C → C'` (§6.3) is sequential: the runner advances one
plan element at a time. The plan `P` is not a parallelism
opportunity at the kernel level.

**Rule (E-FORK).** An implementation MAY evaluate
**non-deterministic branches** (alternatives produced by
`E-EVAL-QUERY`, multi-valued grounded operations, or multi-valued
custom matchers) on separate threads, provided that doing so
preserves:
1. the observable multi-set equality of §19;
2. the per-space linearizability of §21.3;
3. the side-effect partial order of §21.7.

**Rule (E-SINGLE-STEP).** A single runner MUST NOT be stepped
concurrently: two threads MUST NOT call the runner's step or
run-directive method at overlapping times. Implementations MAY
enforce this via panic, error, or blocking. Runners are not
themselves thread-safe across arbitrary concurrent method calls.

## 21.7 Side-effect stream under concurrency [N]

Under MT-Shared and MT-Partitioned, the side-effect stream of a
program is NOT a total order — it is a happens-before partial
order (POSE: *partial-order side-effect stream*).

**Rule (OBS-CONC).** Two side-effect events `e₁, e₂` in a single
run are ordered iff `e₁ <_hb e₂` (or vice versa). Two events on
different threads with no happens-before relation between them are
**unordered**: the spec considers any total-order extension
admissible as long as it is consistent with `<_hb`.

This generalises §19.1.3, which under ST collapses to a total
order (every pair of operations is connected by program-order
happens-before).

**Conformance consequence.** A concurrency-aware conformance test
MUST specify side-effect order either:
- as a **total order** that the test scheduler is expected to
  produce (strict, requires `order_significant: true`), OR
- as a **happens-before partial order** that the implementation
  MUST respect (permissive, default).

Tests with concurrent side effects whose order is not
program-controlled MUST set `order_significant: false`.

## 21.8 Observability extension [N]

§19's observational equivalence relation `≈_obs` (§19.4) is
extended for concurrent runs:

**Rule (BISIM-CONC).** Under MT-Shared or MT-Partitioned, two
implementations `I₁, I₂` are observationally equivalent on
program `P` iff, for every admissible schedule `σ₁` of `I₁` and
every admissible schedule `σ₂` of `I₂`:

```
⟨ result_multi_set(I₁, P, σ₁),
  error_multi_set(I₁, P, σ₁),
  sideeffect_po(I₁, P, σ₁),
  terminates?(I₁, P, σ₁) ⟩
≡α
⟨ result_multi_set(I₂, P, σ₂),
  error_multi_set(I₂, P, σ₂),
  sideeffect_po(I₂, P, σ₂),
  terminates?(I₂, P, σ₂) ⟩
```

where `result_multi_set` and `error_multi_set` are compared as
multi-sets modulo α (§19.3); `sideeffect_po` is compared as a
partial order modulo relabeling of independent events (§21.7);
and `terminates?` is per-schedule.

**Backward-compatibility clause.** Under sub-profile ST there is
exactly one admissible schedule (the sequential one), so BISIM-CONC
collapses to §19.4. Every existing single-threaded conformant
implementation is automatically conformant at sub-profile ST under
§21.

**Universal vs schedule-existential.** This rule requires
equivalence under *every* admissible schedule. An implementation
MAY restrict its admissible schedules (e.g., always pinning all
threads to one CPU); doing so does not strengthen the obligation,
but the implementation MUST still satisfy the equivalence on the
schedules it admits.

## 21.9 Errors under concurrency [N]

**Rule (ERR-CONC).** When multiple concurrent non-deterministic
branches are evaluated and some produce `(Error …)` atoms while
others produce successful values, all branches that reach the
top-level finished list contribute to the result multi-set. Error
atoms are NOT privileged over successful results and do NOT abort
sibling branches. (This generalises §06.2.1's behaviour to
concurrent execution.)

**Rule (ERR-ABORT).** Errors at the *runner* level (parse errors
per §10.9, or implementation-detected stack overflows per §6.3.3)
TERMINATE the runner that observes them. They do NOT terminate
other runners sharing a space; each runner is an independent
evaluation unit (§21.6 E-RUNNER).

## 21.10 Module loading under concurrency [N]

**Rule (MOD-LOAD).** Module loading (`load_module`, `import!`) on
a given runner is sequential: a runner MUST complete one `import!`
before starting the next.

**Rule (MOD-SHARED-CACHE).** If an implementation shares module
caches across runners (HE's `common_env_arc`, §10.12), the cache
MUST provide linearizable lookup and insertion. A module name
MUST resolve to a unique loaded module per cache, even under
concurrent `import!` calls from different runners. Concurrent
importers of the same module name MUST either all receive the same
cached module instance OR observe an implementation-defined
wait/retry outcome.

**Rule (MOD-NOT-ATOMIC).** `import!` is **NOT atomic** from the
MeTTa-program perspective: it performs multiple distinct
operations (load, register dependency, merge tokenizer, register
space binding; see §10.5.1). An interleaving observer on a sibling
thread MAY observe a partial import. Implementations MAY
strengthen this to full atomicity; programs MUST NOT rely on
atomicity in portable code.

## 21.11 Concurrency primitives [N, sub-profile MT only]

The kernel (§06) is **NOT extended** by this section. Profiles
Kernel and Core require no new symbols.

Implementations declaring sub-profile MT-Shared or MT-Partitioned
MUST expose the following stdlib primitives. Their semantics are
specified in §21.13. Their type atoms are reserved (Appendix B.2)
and are conditionally required (§21.14).

| Symbol                      | Arity | Section  | Profile          |
|-----------------------------|-------|----------|------------------|
| `spawn!`                    | 1     | §21.13.1 | Full + MT        |
| `await!`                    | 1     | §21.13.2 | Full + MT        |
| `await-barrier!`            | 0     | §21.13.3 | Full + MT        |
| `compare-and-swap-state!`   | 3     | §21.13.4 | Core + MT        |
| `ThreadHandle` (type atom)  | —     | §21.13.1 | Full + MT        |

An ST-only implementation MAY omit these primitives entirely.

## 21.12 Memory model summary [N]

The MeTTa-program-visible memory model has two layers:

**Layer 1 — Spaces and state cells.** Per-space linearizability
(§21.3) and per-cell atomicity (§21.5). This is the *only*
shared-state surface MeTTa programs may access concurrently.

**Layer 2 — Grounded atoms with host-language state.** Grounded
atoms MAY encapsulate arbitrary host state. The thread-safety of
that state is the responsibility of the grounded atom's
implementation, NOT the MeTTa specification. An implementation
that exposes a non-thread-safe grounded atom in an MT runtime MUST
document the restriction; portable MeTTa code MUST NOT assume
grounded operations are thread-safe beyond this section's
guarantees.

The only MeTTa-language synchronisation primitives are:
1. Space operations (each induces a happens-before edge per L-SPACE);
2. State-cell operations (per §21.5);
3. The optional concurrency primitives of §21.11 / §21.13.

There is NO lock, NO condition variable, and NO transactional
construct exposed at the language surface.

## 21.13 Primitive semantics [N, sub-profile MT only]

### 21.13.1 `spawn!`

**Signature.** Grounded: `(-> Atom (ThreadHandle $t))`
**Arity.** 1. Param: atom to evaluate on the new thread.
**Semantics.** Launches evaluation of the argument atom in a
fresh thread. The child thread inherits the calling runner's
module context (current space, pragmas, dependency tree). Returns
a `(ThreadHandle $t)` grounded atom immediately, where `$t` is
the inferred type of the argument's reduction (§8.7). If the
argument's type cannot be inferred, `$t` defaults to
`%Undefined%`. `spawn!` does not wait for the child to start or
finish.
**Atomicity.** The returned handle MAY be used immediately as
input to `await!`. The child's evaluation MAY have begun or not
by the time the handle is returned (implementation-defined).
**Side effects.** Any side effects of the child are ordered only
by happens-before (§21.7).

### 21.13.2 `await!`

**Signature.** Grounded: `(-> (ThreadHandle $t) $t)`
**Arity.** 1. Param: a thread handle.
**Semantics.** Blocks the calling thread until the child thread
finishes evaluation. Returns an `Expression` whose children are
the final atoms produced by the child (the child's result
multi-set, in some order); the result is annotated with type
`$t` from the handle's parameter. After `await!` returns, every
operation of the child happens-before every subsequent operation
of the calling thread (§21.1 clause iv).
**Errors.** If the child produced a runner-level error (§21.9
ERR-ABORT), `await!` re-raises it as an `Error` atom in the
caller's result. A type mismatch between the handle parameter
and the child's actual result type raises
`(Error (await! <h>) (BadType $t <actual>))` (§C.2).

### 21.13.3 `await-barrier!`

**Signature.** Grounded: `(-> ())`
**Arity.** 0.
**Semantics.** Establishes a global happens-before edge: every
synchronisation operation completed on any thread before this call
happens-before every synchronisation operation initiated after
this call on the calling thread. Does NOT synchronise non-shared
state (e.g., does not flush grounded-atom internals).

### 21.13.4 `compare-and-swap-state!`

**Signature.** Grounded: `(-> (StateMonad $t) $t $t Bool)`
**Arity.** 3. Params: state atom, expected current value, new
value.
**Semantics.** Atomically replaces the wrapped value of `s` with
`new` iff the current wrapped value is α-equal to `expected`.
Returns `True` on success, `False` on failure. The CAS is atomic
with respect to all other state operations on `s` (§21.5).

### 21.13.5 `das-barrier!` [N, spec-3.0]

**Signature.** `(-> SpaceType (->))`
**Arity.** 1. Param: a `DistributedSpace`-typed space.

**Profile and feature gating.** `das-barrier!` is **required** when
ALL of the following hold:

1. The implementation declares Full profile (§0.3).
2. The implementation declares concurrency sub-profile MT-Shared,
   MT-Snapshot, or MT-Partitioned (NOT ST; §21.2).
3. The implementation provides the `das` builtin module (§17.4)
   feature gate.
4. The operand space's declared type is `DistributedSpace`
   (§5.4.1).

When all four conditions hold, the implementation MUST register
`das-barrier!` and provide the semantics defined below. When any
condition fails, the implementation MAY omit `das-barrier!` from
its symbol table; if registered, the operation is a no-op (returns
`()` immediately) on non-`DistributedSpace` arguments per §21.13.5
final paragraph.

The DAS feature is **orthogonal** to the concurrency sub-profile —
an MT-Shared implementation MAY or MAY NOT provide DAS. The
conformance manifest's `features:` block (§20.4 extension)
declares the DAS-feature availability; conformance tests in
`T08-concurrency/300-302` are skipped on implementations that
omit the DAS feature.

**Semantics.**

1. Block until all mutations issued at any replica with vector clock
   `<_Σ` the current local vector clock `VC_i` have been delivered and
   applied to the local replica `R_i`'s atom-set.
2. Specifically, let `VC_max(t)` = pointwise maximum across all replica
   VCs at the time of the call. Block until `VC_i ≥ VC_max(t)`.
3. Returns `()` when the barrier completes successfully.

**Errors.**

| Error                                         | When                                                     |
|-----------------------------------------------|----------------------------------------------------------|
| `(Error (das-barrier! …) NetworkUnreachable)` | The local replica cannot reach all peers within the implementation-defined timeout |
| `(Error (das-barrier! …) ServiceNotAvailable)`| The DAS service is not operational                       |

**Cross-replica happens-before.** After a successful `das-barrier!`
call on `R_i` at time `t`:
- `R_i.Σ` reflects every mutation issued at any replica with vector
  clock `≤ VC_max(t)`.
- Subsequent mutations issued at `R_i` have vector clocks strictly
  greater than `VC_max(t)`.

**Bisimilarity implication.** Cross-replica bisimilarity is only
required between configurations that are both **post-barrier**.
Configurations that are mid-flight (some mutations in-flight) are
exempted from bisimilarity comparison; tests covering DAS MUST insert
a `das-barrier!` before any cross-replica observation.

**Example.**
```
;; Two replicas R_1, R_2 of a DistributedSpace.
;; R_1 issues add-atom, R_2 issues remove-atom.
;; Without barrier, the order of effects is non-deterministic.
;; With barrier, the order is fixed by vector-clock comparison.
(let* (
       ($_ (add-atom &das (foo 42)))      ; on R_1
       ($_ (das-barrier! &das))            ; sync point
       ($_ (remove-atom &das (foo 42)))   ; on R_1, post-barrier
      )
  ())
```

**Source reference [I, future HE].** Not implemented in HE 0.2.10
(§E.9.3 sub-profile ST). Reference implementation expected in a
future HE release built with the `das-mt` Cargo feature.

## 21.14 Resolved design questions [I]

The following questions were open at version 2.0 and have been
resolved across spec-2.1 through spec-3.0.

- **Q1 (resolved, spec-2.1).** Sub-profiles are declared via the
  conformance manifest (§20.4 `profile.yaml`), which is the
  authoritative source consumed by the test harness. A read-only
  `pragma! sub-profile` (§9.8.1) exposes the declared sub-profile
  to running MeTTa programs as one of the symbols `ST`,
  `MT-Shared`, `MT-Partitioned`, or (spec-2.1+) `MT-Snapshot`.
  Setting `(pragma! sub-profile <value>)` is a no-op when the
  `<value>` matches the manifest; otherwise it raises
  `(Error (pragma! sub-profile …) SubProfileManifestConflict)`
  (§C.7h). Rationale: a pragma-only mechanism would create a
  circular dependency (the harness must know the sub-profile to
  decide which tests to run, before any program executes); a
  manifest-only mechanism made programs unable to query their
  runtime. The read-only pragma is the minimal extension that
  solves both.
- **Q2 (resolved, spec-2.1).** `MT-Snapshot` is added as an
  OPTIONAL strengthening of MT-Shared (§21.2, §21.4 rule
  MT-SNAPSHOT). Under MT-Snapshot, each conjunctive query
  `(, q₁ … qₙ)` linearises as a single atomic unit; its
  sub-queries do not expose independent linearization points.
  Every MT-Snapshot-conforming implementation is also MT-Shared
  conforming (the reverse does not hold). Cross-query snapshot
  isolation (multi-version concurrency control) is out of scope.
- **Q3 (resolved, spec-2.1).** `ThreadHandle` is a parametric
  type constructor of kind `(-> Type Type)`. `spawn!`'s result
  type is `(ThreadHandle $t)`, where `$t` is the inferred type of
  the argument's reduction. `await!` accepts
  `(ThreadHandle $t)` and returns `$t`. Non-typed callers default
  `$t` to `%Undefined%`. The kind registration appears in §8.1b;
  the row in Appendix B.2 is updated accordingly.
- **Q4 (resolved, spec-2.1).** Observer notifications fire on the
  mutating thread, synchronously within the mutation's
  linearization point (§21.4). Under MT-Shared or MT-Partitioned
  the observer handlers MAY execute concurrently on different
  mutator threads; observer implementations MUST therefore be
  thread-safe. Registration-order is preserved **per mutation**;
  across concurrent mutations, notifications are interleaved only
  as permitted by L-SPACE. See §5.8 for the full specification.
- **Q5 (resolved across spec-2.1 and spec-3.0).** A new reserved
  type atom `DistributedSpace` was introduced in spec-2.1 with
  `(:< DistributedSpace SpaceType)` (§5.4, Appendix B.2). Spaces
  of type `DistributedSpace` MAY weaken L-SPACE to rule
  EVENTUAL-L-SPACE. Spec-3.0 fully formalised:
  - The replica state machine with vector clocks (§21.3.1.1).
  - The cross-replica happens-before relation `→_hb_DAS`
    (§21.3.1.3).
  - The `das-barrier!` synchronisation primitive (§21.13.5),
    which establishes cross-replica happens-before by waiting
    until the local replica observes every mutation issued at
    or before the barrier's vector-clock snapshot.
  - The convergence guarantee DAS-CONVERGENCE (§21.3.1.5):
    when the network is quiescent, all replicas converge on
    the same atom-set and vector clock.
  - The `NetworkUnreachable` error code (§C.7j) for transport-
    level failures.

  HE 0.2.10 does not implement DAS-MT (sub-profile ST). A future
  HE release with the `das-mt` Cargo feature would be the first
  reference implementation. Until then, the spec's DAS rules are
  validated against the test set in `T08-concurrency/300-302`
  (Workstream P8 of the spec-3.0 finalisation).
  See §17.4 and §19.9.5 for observability consequences.

## 21.15 Source reference [I]

This section is novel to spec-2.0; MeTTa HE 0.2.10 is sub-profile
ST and does not implement the §21.11 primitives. A successor
implementation built atop `Arc<RwLock<>>` over the existing
`DynSpace` (`hyperon-space/src/lib.rs`) would be MT-Shared after
adding the four primitives of §21.13. See §E.9 for the
HE-upstream tracker.

## 21.16 Conformance tests [N]

Concurrency tests live in `conformance/T08-concurrency/` and are
required only at sub-profiles MT-Shared and MT-Partitioned.
Implementations claiming ST sub-profile MAY skip T08 entirely
(declared via the conformance manifest's `concurrency:` block, see
§20.4 extension).

The test categories are:

| Category                          | Tests             | Subject                                                                    |
|-----------------------------------|-------------------|----------------------------------------------------------------------------|
| Space linearizability             | T08/001–020       | L-SPACE under concurrent add/query                                         |
| State atomicity                   | T08/021–035       | S-WRITE, S-RMW under concurrent change-state!                              |
| Conjunctive concurrency           | T08/036–050       | Sub-query interleaving observable                                          |
| Multi-runner shared space         | T08/051–070       | Two runners on one space, mutations linearizable                           |
| spawn! / await!                   | T08/071–085       | Happens-before via §21.13.1 / §21.13.2                                     |
| compare-and-swap-state!           | T08/086–095       | CAS success/failure under contention                                       |
| Barrier                           | T08/096–100       | `await-barrier!` establishes happens-before                                |
| Module loading                    | T08/101–110       | Concurrent import! resolves to one cached module per name (MOD-SHARED-CACHE)|
