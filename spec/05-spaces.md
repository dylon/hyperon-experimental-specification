# §05 — Atomspaces (Spaces)

## 5.1 Overview [N]

A **Space** (also called **atomspace**) is a storage container for atoms
that supports pattern-matching queries. Spaces are the principal stateful
datum of a MeTTa program: equations (`=`), type declarations (`:`), and
user data all live in spaces.

A Space is conceptually a **multi-set** of atoms. Queries against a space
yield a BindingsSet. Mutations modify the multi-set.

## 5.2 Abstract signature [N]

The abstract signature of a Space is given by the following typed operations:

| Operation     | Type                           | Side-effect class                                  |
|---------------|--------------------------------|----------------------------------------------------|
| `new-space`   | `() → Space`                   | Creates a fresh empty space                        |
| `add-atom`    | `Space × Atom → ()`            | Mutating                                           |
| `remove-atom` | `Space × Atom → Bool`          | Mutating                                           |
| `replace`     | `Space × Atom × Atom → Bool`   | Mutating                                           |
| `query`       | `Space × Atom → BindingsSet`   | Read                                               |
| `subst`       | `Space × Atom × Atom → [Atom]` | Read                                               |
| `get-atoms`   | `Space → [Atom]`               | Read                                               |
| `atom_count`  | `Space → Option ℕ`             | Read (may be unknown for large/distributed spaces) |

Two additional hooks are available at the implementation level but are
not required for Kernel profile:

| Operation           | Type                                  | Required profile |
|---------------------|---------------------------------------|------------------|
| `visit`             | `Space × SpaceVisitor → Result`       | Implementation   |
| `register_observer` | `Space × SpaceObserver → ObserverRef` | Full             |

## 5.3 Query semantics [N]

Given a space `Σ` and a **query atom** `q`, the operation
`query(Σ, q)` returns a BindingsSet `Θ` such that:

```
Θ = ⟦ θ | ∃ a ∈ Σ.  q ≈ a ⊣ θ  ∧  ¬ has_loops(θ) ⟧
```

That is: for every atom `a` in the space, attempt to match `q` with `a`;
every successful match contributes one Bindings element to the result.
Duplicates arising from multiple space atoms producing the same bindings
are preserved (this is a multi-set, not a set).

### 5.3.1 Narrowing of result bindings [N]

Before returning, `query` narrows each Bindings to the free variables of
the **query atom only** (not of the matched space atom):

```
Θ' = ⟦ narrow_vars(θ, fv(q)) | θ ∈ Θ ⟧
```

This prevents implementation-detail variables inside the space from
leaking into the query result. (See HE `GroundingSpace::single_query` in
`lib/src/space/grounding/mod.rs` lines 152–163.)

### 5.3.2 Conjunctive queries [N]

When the query atom's head is the symbol `,` (comma), the query is
treated as **conjunctive**. Specifically:

```
query(Σ, (, q₁ q₂ … qₙ))
   =  flat_map (λ θ₁.
          flat_map (λ θ₂.
              … flat_map (λ θₙ. θ_combined = θ₁ ⊕ θ₂ ⊕ … ⊕ θₙ) …
              (query(Σ, θ₂_applied_qₙ))) …)
       (query(Σ, q₁))
```

Each sub-query is evaluated left-to-right; bindings propagate forward.
See `lib/src/space/grounding/mod.rs` `complex_query`.

[I] Note: the `,` here is the ordinary symbol, not part of MeTTa syntax.
Users who want conjunctive queries can write `(, q1 q2)` manually.

## 5.4 Space type [N]

Every space value has the type atom `SpaceType` (atom: `(sym "Space")` or
a module-specific subtype). Space values are grounded atoms carrying a
reference to the implementation.

A space is a **reference-counted mutable resource**. Two atoms whose
grounded content is the same space reference are `eq_gnd`-equal. Distinct
spaces are distinguishable only by identity (implementation-defined,
typically pointer equality).

### 5.4.1 Subtypes of `SpaceType` [N]

The spec reserves one additional subtype of `SpaceType`:

```
(:< DistributedSpace SpaceType)
```

A space value of type `DistributedSpace` is an opt-in weakening of
the per-space linearizability rule L-SPACE (§21.3): it MAY observe
the rule EVENTUAL-L-SPACE (§21.3.1) instead. Implementations
creating a distributed-backed space (e.g., DAS, §17.4) SHOULD return
a grounded atom whose declared type is `DistributedSpace`; purely
local spaces remain `SpaceType`. Operations accepting `SpaceType`
accept any `DistributedSpace` by the subtype relation.

No other `SpaceType` subtypes are reserved. Implementations MAY
introduce module-local subtypes via `(:< MySpaceType SpaceType)`
declarations with the caveat that L-SPACE (or a declared weakening)
applies to the resulting atoms.

## 5.5 DynSpace and polymorphism [N]

`DynSpace` is the MeTTa-level type for spaces with dynamic dispatch. It
wraps an arbitrary implementation of the Space trait. In the abstract:

- `DynSpace.new(impl) : DynSpace` — wrap an implementation.
- `DynSpace.query(q) : BindingsSet` — delegate to `impl.query(q)`.
- `DynSpace.add/remove/replace/get_atoms` — delegate.

All operations specified elsewhere in this document that take a space
parameter operate on a DynSpace (or equivalently the underlying trait
object). Two implementations are observationally equivalent iff their
queries produce α-equivalent BindingsSet values (§19).

A DynSpace value is representable as a grounded atom of type
`SpaceType` (§8.1b). The complete grounded-atom contract for spaces
— pointer-equality semantics, how `match_` routes to `query`, how the
C and Python bridges wrap spaces — is specified in §18.12.

## 5.6 Mutations and ordering [N]

Mutations (`add`, `remove`, `replace`) are executed **sequentially** within
a single directive. Two mutations in the same directive MUST be visible in
order: specifically, a later `query` within the same directive sees the
cumulative effect.

Two mutations across directives are ordered by the directive-processing
order (§10.1): directive `n+1` sees all mutations from directive `n`.

**Within a single-directive evaluation**, non-deterministic branches of
the kernel execute their mutations in an interleaving whose observable
effect is:

- The **multi-set** of atoms added or removed is deterministic.
- The **final state** of the space is deterministic.
- The **instantaneous** state during evaluation is implementation-defined.

Conformance tests relying on intra-directive instantaneous state are
non-normative and MUST be marked `order_significant: false`.

### 5.6.1 Intra-directive branch scheduling [N, sub-profile ST]

When a single directive's evaluation fans out into two or more
non-deterministic branches (e.g., via `superpose`, a multi-equation
`eval`, or multiple bindings alternatives on a space query), the
scheduling between branches is constrained as follows:

- **[N, sub-profile ST]** **Branch-serialization rule.** For every
  pair of non-deterministic branches `A`, `B` within a single
  directive, the set of space-mutation operations `mut(A)` issued by
  branch `A` MUST be totally ordered relative to `mut(B)`:
  EITHER every operation in `mut(A)` happens-before every operation
  in `mut(B)`, OR every operation in `mut(B)` happens-before every
  operation in `mut(A)`. Mutations from `A` and `B` MUST NOT
  interleave on the same space.

- **[N, sub-profile ST]** The CHOICE of order (A-before-B or
  B-before-A) remains implementation-defined. This choice is not
  observable in the final space state (§5.6 guarantees determinism
  of the final state) nor in a per-directive result multi-set
  (§19.1.1). Implementations MAY therefore select any order,
  including one driven by the kernel plan's LIFO discipline (§6.1).

- **[N, sub-profiles MT-Shared / MT-Partitioned]** The
  branch-serialization rule does NOT apply; §21.7 happens-before
  governs, and mutations from distinct branches on the same space
  MAY interleave under the per-space linearization (§21.3) of
  L-SPACE.

- **[I]** **Rationale.** HE is sub-profile ST (§E.9.3). Its kernel
  executes one plan element at a time, to completion, before taking
  another (`lib/src/metta/interpreter.rs` — `interpret_stack`
  dispatch). The observable side-effect stream (§19.1.3) of an
  ST implementation therefore never interleaves branch mutations.
  Promoting this from incidental to normative is what lets
  alternative ST implementations (MeTTaTron, MeTTaIL, PeTTa) match
  HE's observer-order bisimilarity without declaring MT-Shared.
  Implementations that perform fine-grained branch interleaving MUST
  declare MT-Shared (§21.2), where the weaker per-space
  linearization is the governing rule.

- **[I]** **Relation to the side-effect stream.** §19.1.3 quotients
  the side-effect stream under ST to a total order induced by
  program-order happens-before; the branch-serialization rule is the
  concrete scheduling discipline that makes that quotient
  well-defined for non-deterministic branching within a directive.

## 5.7 GroundingSpace: the reference implementation [N]

The reference in-memory Space implementation is `GroundingSpace`. Its
semantics are exactly those of §5.2–§5.6. HE's implementation:

- Uses an atom index for query acceleration (`AtomIndex`), not observable.
- Allows duplicates by default (`AllowDuplication`); a builder option
  disables duplicates.
- Notifies observers on every mutation.
- Does not persist across process boundaries.

Conformance tests MUST operate correctly on the `AllowDuplication`
configuration.

## 5.8 Observer pattern [N, Full profile]

A Space exposes an observer registration mechanism:

```
SpaceEvent ::= Add(Atom) | Remove(Atom) | Replace(Atom, Atom)

trait SpaceObserver {
  fn notify(&mut self, event: &SpaceEvent);
}

register_observer   : Space × SpaceObserver → ObserverRef
unregister_observer : ObserverRef → ()   (* implicit, via drop *)
```

### 5.8.1 Event ordering [N]

1. **FIFO per-observer, per-space [N].** For a single observer `O`
   registered on a single space `S`, `O.notify` is invoked on space
   events in happens-before order (§21.7). If mutation `m₁`
   happens-before mutation `m₂` on `S`, then `O.notify(m₁)`
   happens-before `O.notify(m₂)`.
2. **Registration-order across observers [N].** When observers
   `O₁, O₂, …, Oₙ` are registered (in that order) on a space and a
   single mutation `m` fires, each `Oᵢ.notify(m)` completes before
   `Oᵢ₊₁.notify(m)` begins.
3. **Synchronous notification [N].** `add`, `remove`, and `replace`
   MUST NOT return until every registered observer's `notify` has
   been invoked for the corresponding event. This guarantees
   observer side effects are totally ordered at sub-profile ST
   and admits the side-effect-stream semantics of §19.1.3.

### 5.8.2 Thread-safety at sub-profile MT [N]

Under MT-Shared or MT-Partitioned (§21.2):

- The observer **registry** (the set of registered observers for a
  given space) MUST be thread-safe: concurrent `register_observer`
  and `unregister_observer` calls linearize at their mutation
  instant (§21.4).
- Observer `notify` calls fire **on the mutating thread** within
  that mutation's linearization point. Under concurrent mutations
  of the same space by different mutator threads, the *same*
  observer's handler MAY therefore be invoked concurrently on
  different threads; **observer implementations are responsible
  for their own internal synchronisation**.
- Concurrent `notify` calls on **different** observers for
  different mutations MAY proceed in parallel; no cross-observer
  serialisation is required.
- The per-mutation registration-order rule (§5.8.1 rule 2) is
  preserved independently on each mutating thread.

**Rationale [I].** Firing on the mutating thread is the narrowest
specification that preserves §5.8.1's single-mutation
registration-order guarantee and extends cleanly to MT without
requiring per-space observer threads. Observer implementations
that are not themselves thread-safe MUST either serialise their
observer handler internally (e.g., via a mutex) or register
against a sub-profile-ST implementation only.

### 5.8.3 Observer lifetime [N]

Observers are **weakly held** (HE uses `Weak<RefCell<dyn
SpaceObserver>>` at `hyperon-space/src/lib.rs:99`). Dropping the
`ObserverRef` returned by `register_observer` renders the observer
unreachable; subsequent events are NOT delivered to it. Garbage
collection of the observer is implementation-defined; the
normative invariant is:

> **Once `ObserverRef` is dropped, the observer is not notified
> for any event whose linearization point is strictly after the
> drop's linearization point.**

During concurrent mutation under MT, a drop whose linearization
point interleaves a mutation MAY or MAY NOT be notified of that
mutation; the result is implementation-defined within the above
invariant.

### 5.8.4 Space-copy and observer lists [N]

When a `DynSpace` is cloned (e.g., `Rc::clone` in HE), the clone's
observer list is **empty** — observers track a specific logical
space instance, not the logical-atom-set. This prevents
double-delivery through shared `Rc` handles (see
`hyperon-space/src/lib.rs:128-135`).

**Invariant [N].** Two `DynSpace` values `d₁` and `d₂` wrapping the
**same** underlying storage (e.g., the same `Rc<RefCell<Grounding
Space>>` or a logically-equivalent shared reference) maintain
**DISTINCT observer lists**. A mutation issued through `d₁`
notifies only observers registered on `d₁`; a mutation issued
through `d₂` notifies only observers registered on `d₂`. This is
observable when an application wraps a shared storage in two
`DynSpace` handles and registers observers on each: a test
pattern-matching on total observer-notification count sees exactly
one notification per mutation, per handle, regardless of whether
the two handles refer to the same underlying atom storage.

**Rationale.** The per-handle observer list is what makes
`register_observer` a local operation: you cannot inadvertently
cross-wire observers between logically separate views of the same
storage. Applications that want storage-wide notifications must
install the observer once (on any handle) and not re-register it on
other handles.

### 5.8.5 Profile disposition

- **Kernel / Core:** observers are OPTIONAL.
- **Full:** observers MUST be provided with the semantics in
  §5.8.1, §5.8.3, §5.8.4.
- **Full + MT (Shared / Partitioned / Snapshot):** the above PLUS
  the thread-safety clause §5.8.2.

### 5.8.6 Side-effect stream relationship

Observer notifications are NOT, by default, part of the observable
side-effect stream (§19.1.3): they are *reconstructible* from the
space-mutation events already in the stream. However, a test or
bisimilarity proof MAY exercise an observer as a stream-collection
mechanism; in that case the ordering rules of §5.8.1 directly
determine the observed stream.

## 5.9 The `&self` token [N]

The special token `&self` (a grounded atom reference to the current
space) is parsed by the default tokenizer (see §01.6.4). It evaluates to
the space that is the current module's primary atomspace.

`&self` is **context-dependent**: its referent is the module in which the
parse occurs. Cross-module references require `(mod-space! modname)` (see
§10.8).

## 5.10 Atom iteration [N]

`add-atom` appends atoms to the space's logical multi-set. Iteration
operations (`get-atoms`, `match`, `query`) enumerate atoms from a
space's contents.

### 5.10.1 Iteration order [N, spec-3.0.4]

Iteration order over a space is **implementation-defined**.
Implementations MUST iterate over **all** atoms (or all matching
atoms for `match`/`query`); the order in which atoms appear in the
result stream is not normative.

**Rationale (spec-3.0.4 revision).** MeTTa's evaluation produces
multi-set results (BindingsSet, multi-alternative typing,
non-deterministic chain/superpose). At the result level the language
is inherently non-deterministic — programs that depend on a specific
iteration order over a space are non-portable across MeTTa
implementations. Earlier spec versions (≤ spec-3.0) mandated
insertion-order iteration; this was over-specification at the
language level. (HE happens to use insertion-order via `Vec<Atom>`
primary storage for symbol-headed atoms, but iterates a trie
structure for nested expressions; iteration order for the latter
is depth-first tree traversal, not insertion-order.)

Programs requiring deterministic ordering MUST collect results
into a list and apply explicit sorting (e.g., `sort-strings` or
`(if-equal …)` against a known set).

### 5.10.2 Implementation freedom [N]

Implementations are free to use any internal storage layout
(insertion-ordered list, hash table, trie, B-tree, etc.) and any
iteration strategy. The only requirement is enumerating all atoms
that match the predicate.

### 5.10.3 Bisimilarity implication [N, spec-3.0.4]

Per §19.9.2 (revised in spec-3.0.4), space iteration order is NOT
part of the observable behaviour for bisimulation purposes.
Bisimulation between MeTTa implementations is up to multi-set
equality on result streams; iteration-order differences between
implementations are not bisimilarity violations.

**HE compatibility [I].** HE 0.2.10 conforms — its iteration
strategy (`Vec<Atom>` for shallow atoms, `TrieNodeAtomIter` for
nested expressions) produces a fixed but implementation-defined
order.

## 5.11 Copy semantics [N]

- `new-space` creates a fresh empty space.
- Assignment of a space to a variable creates an **alias**, not a copy.
- Explicit copying of a space is not provided by the kernel; implementers
  may expose it as a stdlib operation.

## 5.12 Concurrency [N]

Concurrent access to spaces is normatively specified in §21.
Implementations conforming at sub-profile ST (the default) provide
the single-threaded semantics of §5.6 and trivially satisfy §21.
Implementations conforming at sub-profile MT-Shared MUST satisfy
the per-space linearizability rule (§21.3 L-SPACE) for every space
operation listed in §5.2.

## 5.13 Examples [I]

```
!(bind! &my-space (new-space))
!(add-atom &my-space (: foo Bar))
!(add-atom &my-space (= (double $x) (* $x 2)))
!(match &my-space (: foo $t) $t)        ; ⇒ Bar
!(match &my-space (= (double 3) $r) $r) ; ⇒ (* 3 2)
```

## 5.14 Source reference [I]

- HE Space trait: `hyperon-space/src/lib.rs`, `pub trait Space` line 152.
- HE GroundingSpace: `lib/src/space/grounding/mod.rs`.
- HE DynSpace: `hyperon-space/src/lib.rs` line 281.
- HE observers: `hyperon-space/src/lib.rs` lines 21–125.

## 5.15 Conformance tests [N]

`conformance/T04-kernel/` tests §5.2–§5.10. `conformance/T06-stdlib/`
tests stdlib wrappers (§14).
