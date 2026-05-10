# 07 — Concurrency Sub-Profiles

The Kernel ⊂ Core ⊂ Full lattice
([`06-conformance-profiles.md`](06-conformance-profiles.md))
fixes *what* MeTTa features an implementation provides. The
**concurrency sub-profile** fixes *how* the implementation
behaves when more than one thread is active. It is orthogonal
to the lattice: any of `Kernel`, `Core`, `Full` can be paired
with any of `ST`, `MT-Shared`, `MT-Snapshot`, `MT-Partitioned`.

This file walks the four sub-profiles, explains
**linearizability** and **happens-before** (the formal
ordering machinery), and notes the practical guidance for
declaring a sub-profile claim. The normative source is
`spec/21-concurrency.md`; this file is its pedagogical
companion.

---

## 7.1 Why sub-profiles exist

Real MeTTa hosts span a spectrum:

- **HE 0.2.10** is single-threaded: its kernel uses
  `Rc<RefCell<…>>` throughout, which is unsafe to share
  across threads.
- A future host built atop `Arc<RwLock<…>>` would support
  shared spaces with thread-safe locking — the natural fit
  for MT-Shared.
- An actor-style runtime, where each space is owned by
  exactly one thread and cross-thread access is via
  message-passing, fits MT-Partitioned.
- A snapshot-isolated runtime, where conjunctive queries
  observe a consistent snapshot mid-flight, fits MT-Snapshot.

The sub-profile mechanism lets §21 *apply* to all of these
without forcing every implementation to adopt a single
concurrency model. ST implementations satisfy §21 trivially;
MT implementations adopt one of three named contracts.

---

## 7.2 The four sub-profiles

The normative table is `spec/21-concurrency.md §21.2`:

| Sub-profile           | Concurrent threads | Spaces                                                                  | State atoms     |
|-----------------------|--------------------|-------------------------------------------------------------------------|-----------------|
| **ST** (default)      | 1                  | Single-owner                                                            | Single-writer   |
| **MT-Shared**         | ≥ 2                | Shared across threads with per-space linearization (§21.3)              | Atomic (§21.5)  |
| **MT-Snapshot**       | ≥ 2                | MT-Shared + atomic conjunctive queries (rule MT-SNAPSHOT)               | Atomic (§21.5)  |
| **MT-Partitioned**    | ≥ 2                | Each space owned by exactly one thread; cross-thread via message-pass.  | Per-owner only  |

### 7.2.1 ST — Single-Threaded (default)

The implementation runs **one** thread of MeTTa execution at
a time. Spaces are not shared. State atoms have a single
writer. The §21 rules become vacuous.

**Practical effect.** ST implementations:

- Need not implement any §21.13 concurrency primitives
  (`spawn!`, `await!`, `await-barrier!`, etc.). Calls to
  these on an ST runtime may either error (preferred) or
  short-circuit deterministically.
- Skip every test in `conformance/T08-concurrency/` (the
  manifest declares sub-profile ST; the harness skips the
  T08 directory cleanly, not as a failure).
- Inherit determinism from §06's deterministic kernel SOS.
  The conformance criterion `≈_obs` of §19 reduces to
  per-program multiset equality with HE.

**Who declares ST.** Most implementations. HE 0.2.10 is ST.
Many production runtimes are ST behind the scenes even
when they look concurrent (e.g., they use a single
event-loop thread with cooperative tasks).

### 7.2.2 MT-Shared

The implementation supports ≥ 2 threads of MeTTa execution.
Spaces are shared across threads under **per-space
linearizability** (rule L-SPACE, §7.3 below). State atoms are
atomic.

**Practical effect.** MT-Shared implementations:

- Must implement all §21.13 primitives (`spawn!`,
  `await!`, `await-barrier!`, …).
- Must pass T08 tests labelled `sub_profile: MT-Shared` (or
  unlabelled, which means "any sub-profile").
- May fail T08 tests labelled `sub_profile: MT-Snapshot`
  (those require the strictly stronger sub-profile).

**Who declares MT-Shared.** Implementations on top of
`Arc<RwLock<…>>`, `parking_lot::RwLock`, Java's
`ConcurrentHashMap`, or any structure with per-key fine-
grained locking that satisfies single-key linearizability but
not cross-key atomic queries.

### 7.2.3 MT-Snapshot

MT-Shared **plus** atomic conjunctive queries (`spec/21-concurrency.md
§21.4` rule **MT-SNAPSHOT**). A conjunctive query that
matches multiple sub-patterns (e.g., `(match &self ((P $x) (Q $x)) …)`)
runs against a consistent snapshot of the space; no concurrent
writer can interleave with the multi-key match.

**Practical effect.** Strictly stronger than MT-Shared. A
runtime claiming MT-Snapshot also claims MT-Shared.
Implementations typically achieve MT-Snapshot via copy-on-write
spaces, MVCC, or snapshot isolation.

**Who declares MT-Snapshot.** Implementations on snapshot-
isolated stores (Postgres-style MVCC, immutable tries with
versioned root, copy-on-write `im`-rs maps).

### 7.2.4 MT-Partitioned

The implementation supports ≥ 2 threads, but each space is
**owned by exactly one thread**. Cross-thread access is via
message-passing (out of scope for the spec, but the message-
pass channel is host-defined). State atoms are per-owner only.

**Practical effect.** Eliminates linearizability concerns by
construction (no shared mutation), but trades off cross-space
coordination for cross-thread message-pass. Common in
actor-style architectures.

**Who declares MT-Partitioned.** Erlang-style or Akka-style
runtimes; embedded systems with one thread per logical
worker.

---

## 7.3 Per-space linearizability — rule **L-SPACE**

The technical heart of MT-Shared. Defined in
`spec/21-concurrency.md §21.3`:

> **Rule (L-SPACE).** Under MT-Shared, for every space Σ the
> set of operations applied to Σ by all threads MUST be
> equivalent to some total order `<_Σ` (a *linearization*)
> such that:
>
> 1. `<_Σ` is consistent with happens-before: if `op₁ <_hb op₂`
>    then `op₁ <_Σ op₂`.
> 2. Each operation appears **atomic** in `<_Σ`: it takes
>    effect at exactly one instant (its *linearization point*).
> 3. Every thread that observes the result of an operation on Σ
>    sees a state of Σ consistent with the prefix of `<_Σ`
>    ending at that operation's linearization point.

In words: even though many threads run concurrently, *for any
single space*, you can pretend the operations happened in some
global order — the implementation must produce results
indistinguishable from such an order. The order may differ
across spaces.

### 7.3.1 Picture

For a single space Σ, three threads, six operations:

```
                      ┌──────────────────────────────────┐
                      │           Space Σ                │
                      │   (shared, linearizable)         │
                      └──────────┬───────────────────────┘
                                 │
                                 ▼
                  Σ-linearization order  (some total order)
                  ───────────────────────────────────
                       op_a (T1)
                       op_b (T2)
                       op_c (T1)
                       op_d (T3)
                       op_e (T2)
                       op_f (T3)
                  ───────────────────────────────────
```

Each `op_x (Ti)` is the operation issued by thread `Ti` on
Σ. The rows in the linearization are a single global order
that all three threads agree on (in the sense that no thread
can observe an outcome inconsistent with this prefix).

The linearization is *not* under program control: it is
chosen by the runtime. Programs that need a specific order
must use `await!` / `await-barrier!` / state atoms to force
happens-before edges.

### 7.3.2 What linearizability does NOT guarantee

- **Cross-space ordering.** Operations on different spaces
  are NOT totally ordered, except where connected by
  happens-before. If thread T1 writes to Σ₁ and thread T2
  reads from Σ₂, no order is forced; they are concurrent.
- **Conjunctive query atomicity.** A multi-pattern match
  is *not* atomic across patterns under L-SPACE alone — it
  may interleave with concurrent writers between sub-pattern
  resolutions. Atomic conjunctive queries require MT-Snapshot
  (§7.2.3).
- **Transactional groups.** A program that wishes to "do
  several writes atomically" must serialize through a single
  thread, use a state atom CAS loop, or use snapshot
  isolation if the runtime supports it.

---

## 7.4 Happens-before (`<_hb`)

The partial order `<_hb` is the formal foundation of all of
§21. Operations connected by `<_hb` are *sequential* (one
strictly happens-before the other). Operations not connected
by `<_hb` are *concurrent* (no order forced).

`<_hb` is defined as the smallest transitive relation such
that:

1. **Program order (intra-thread).** Any two operations on
   the same thread are happens-before in program order.
2. **Linearization (cross-thread, same space).** The
   linearization order on a shared space is happens-before
   for the second operation relative to the first.
3. **State atoms (cross-thread).** A `change-state!` or
   `compare-and-swap-state!` writer creates a happens-before
   edge from itself to the next reader on any thread.
4. **`await!`.** Awaiting a thread handle creates a
   happens-before edge from every operation *in* the awaited
   thread to the calling thread's continuation.
5. **`await-barrier!`.** Every operation completed *before*
   the barrier (on any thread) happens-before every operation
   initiated *after* the barrier on the calling thread.

### 7.4.1 Picture: happens-before across threads

```
   Thread T1                  Thread T2                  Thread T3
   ─────────                  ─────────                  ─────────
   op1                                                                
    |                                                                  
    | (program order)                                                  
    v                                                                  
   op2 (write Σ.x)            op3 (read Σ.x)                          
    |                          |                                       
    | <_hb (lin. of Σ.x)─────► (lin. order: op2 < op3 in Σ)            
    |                          | (program order)                       
    v                          v                                       
   op4 (state.s ← v)          op5                          op6 (read s)
    |                                                       |          
    | <_hb (state-atom edge) ─────────────────────────────► |          
    |                                                       | (state edge)
    |                                                       v          
    v                                                      op7         
   op8                                                                  
```

Edges:

- `op1 <_hb op2 <_hb op4 <_hb op8` — intra-thread program
  order on T1.
- `op3 <_hb op5` — intra-thread program order on T2.
- `op2 <_hb op3` — linearization of Σ.x.
- `op4 <_hb op6` — state-atom write happens-before next
  read on any thread.

There is **no** edge between `op1` and `op3` directly (only
via `op2`). There is **no** edge between `op5` and `op6`
(unrelated threads, unrelated spaces / state atoms).

### 7.4.2 Why happens-before, and not "happens-before in
real time"

A common misconception is that `op1 <_hb op2` means "in real
wall-clock time, op1 finished before op2 started". That is
*not* the contract. `<_hb` is the **synchronisation order**,
which the runtime is free to enforce in any way (locks,
monitors, message passing) as long as the program cannot
distinguish.

Two operations *not* connected by `<_hb` are **concurrent**;
their real-time order is not specified. A program that
depends on real-time order is non-portable.

---

## 7.5 Pragma sub-profile semantics

Pragmas (`pragma!`) configure a module's behaviour. Under
sub-profile MT-Shared, pragmas are **read-only at runtime**:
once a module has been loaded and its pragmas resolved, the
pragma state is fixed for the duration of execution. The
rationale (`spec/09-modules.md §9.8`) is that mutating pragma
state across threads creates a happens-before-free synchronisation
problem that MeTTa does not have primitives for.

Practical effect:

- ST implementations may treat pragmas as mutable (no
  observability constraint).
- MT implementations must ensure that all pragma reads after
  module load see a fixed value. Mutating pragmas at runtime
  is a conformance failure under MT-Shared.

---

## 7.6 DAS feature gate × MT-Shared

The `das` feature gate (`spec/00-preamble.md §0.3`,
[`06-conformance-profiles.md §6.2`](06-conformance-profiles.md#62-feature-gates))
provides distributed atomspaces. The DAS module's
synchronisation primitives — `das-barrier!` in particular
(§21.13.5) — are non-trivial only under MT-Shared or
stronger.

The interaction:

| Sub-profile      | `das` feature claimable | DAS semantics                                 |
|------------------|-------------------------|-----------------------------------------------|
| ST               | technically yes         | `das-barrier!` short-circuits trivially       |
| MT-Shared        | yes                     | full DAS contract                             |
| MT-Snapshot      | yes                     | full DAS contract + snapshot conjunctive query|
| MT-Partitioned   | feature gate ineffective| spaces don't span threads; DAS is per-thread  |

A vendor declaring DAS under ST has no practical
distributed-storage capability; it is rare to do so.

---

## 7.7 When can a vendor declare ST?

Most can. ST is the appropriate sub-profile when **any** of
the following holds:

- The runtime executes a single MeTTa program in a single
  thread.
- The runtime exposes spaces only through a single owner
  (e.g., the runtime's main loop).
- The runtime serialises all space access through a single
  worker thread (even if the worker has multiple consumer
  threads).
- The runtime is intended for embedding inside another
  application that owns concurrency (the host's thread model
  is not exposed to MeTTa code).

ST is **not** appropriate when:

- The runtime exposes `spawn!` and `await!` to MeTTa code.
- The runtime expects MeTTa programs to share a space across
  threads.
- The runtime has thread-safe space data structures and
  cannot truthfully claim "single owner".

When in doubt: declare ST and revisit when an actual
multi-threaded test fails.

---

## 7.8 Sub-profile and `T08` tests

The `conformance/T08-concurrency/` directory has 18 tests
covering sub-profile-specific behaviour. The harness
classifies tests by their `sub_profile:` field:

- Tests labelled `sub_profile: ST` — run on every sub-profile
  (ST sees them; MT sub-profiles also see them, with the
  understanding that ST behaviour is admissible under MT).
- Tests labelled `sub_profile: MT-Shared` — skip on ST;
  run on MT-Shared, MT-Snapshot, MT-Partitioned.
- Tests labelled `sub_profile: MT-Snapshot` — skip on ST,
  MT-Shared, MT-Partitioned; run only on MT-Snapshot.
- Tests labelled `sub_profile: MT-Partitioned` — skip on
  others.
- Tests with no `sub_profile:` field — run on every
  sub-profile.

The deeper schema for T08 — `expected_outcome`, `scheduler`,
`threads` — is in
[`../conformance/08-concurrency-tests.md`](../conformance/08-concurrency-tests.md).

---

## 7.9 What to read next

- **You declared an MT sub-profile.** Read all of
  `spec/21-concurrency.md` and
  [`../conformance/08-concurrency-tests.md`](../conformance/08-concurrency-tests.md).

- **You declared ST.** Move on to
  [`08-implementer-workflow.md`](08-implementer-workflow.md)
  or
  [`../conformance/05-running-the-harness.md`](../conformance/05-running-the-harness.md).

- **You want a primer on linearizability and happens-before
  in general PL.** See Sangiorgi 2011 (in
  [`citations.md`](citations.md) once written, or in
  [`../verification/citations.md`](../verification/citations.md)).
