# §18 — Grounded Atom FFI Contract

This section specifies the **interface contract** that foreign
(host-language) implementors of grounded atoms MUST satisfy for their
atoms to interoperate correctly with a conforming MeTTa interpreter.

## 18.1 Overview [N]

A grounded atom (§03.6) wraps a host-language value and may expose:

1. A **type** atom (§18.2).
2. A **matching** procedure (§18.3).
3. An **executable** behaviour (§18.4).
4. A **serialization** procedure (§18.5, optional).
5. An **equality** procedure (§18.6).

Additionally, the Rust-level `GroundedAtom` supertrait requires:

- `clone_gnd` — produce a boxed clone of `self`.
- `as_any_ref` / `as_any_mut` — provide `std::any::Any` access for
  down-casting.
- `as_grounded` — return an immutable borrow of the underlying
  `Grounded` trait object.
- `Display` — human-readable rendering.
- `Debug` — developer-facing rendering.

These are load-bearing for the host runtime (the kernel clones atoms
by `Clone for Atom`, which routes to `clone_gnd`; `Atom::as_gnd::<T>`
routes to `as_any_ref` for down-casting). A grounded type
implementing `Grounded` but missing any of these supertrait methods
will fail to satisfy `Box<dyn GroundedAtom>` and is non-conforming.

Reference: `hyperon-atom/src/lib.rs:410-511` — `Grounded` /
`GroundedAtom` trait definitions and default methods.

## 18.2 Type declaration [N]

Every grounded atom has a type atom returned by its `type_()` method.

```
type_ : GroundedAtom → Atom
```

Requirements:

- Deterministic: repeated calls on the same atom return equal atoms.
- Any valid atom is acceptable as a type; the conventional form is a
  symbol (e.g., `Number`), a parameterised expression (e.g., `(List $t)`),
  or `%Undefined%`.
- If `type_()` returns `%Undefined%`, the atom is treated as untyped
  (§8.5).

## 18.3 Matching [N]

```
match_ : GroundedAtom × Atom → BindingsSet
```

Requirements:

- **Totality**: defined for all `(self, other)` atom pairs.
- **Determinism**: same inputs (by equality) → same BindingsSet.
- **Loop-free output**: returned bindings MUST be checked by `has_loops`
  eventually; implementations MAY omit the check, but the kernel
  filters loops at match call sites.

Default implementation for AutoGrounded atoms: `match_by_equality`,
which returns `{empty}` if `eq_gnd(self, other)` and `{}` otherwise.

Custom implementations (`CustomGrounded`) may return arbitrary
BindingsSet values to encode non-deterministic matching patterns
(e.g., matching a regex against a symbol, matching a set against
each of its elements).

## 18.4 Execution [N]

```
execute : GroundedAtom × [Atom] → Result<Vec<Atom>, ExecError>

ExecError ::= Runtime(String)       — user-visible runtime error
           | NoReduce                — atom cannot reduce on these args
           | IncorrectArgument       — argument shape wrong
```

### 18.4.1 Ok case

`Ok(results)` — a list of zero or more atoms, each a valid result of
executing the atom on the provided arguments. Multiple results produce
non-deterministic branching in the kernel (§06.4.1).

**Empty-result mapping [N].** An empty `Ok([])` is normatively mapped
at the kernel boundary to a single-element result list `[Empty]` with
the current bindings preserved — the branch is dropped when
`E-EMPTY-DROP` (§06.3.5) fires at the top level. This conversion
happens in HE's `metta_call` (see
`lib/src/metta/interpreter.rs` — `Ok([])` → `[(Empty, θ)]`).

Consequently, three grounded-op return patterns have subtly different
semantics:

| Return pattern              | Observable behaviour                                             |
|-----------------------------|------------------------------------------------------------------|
| `Ok([])`                    | Branch is dropped (via Empty filtering at top level).            |
| `Ok([Empty])`               | Identical — branch dropped.                                      |
| `Ok([UNIT_ATOM])` i.e. `()` | Branch produces unit result; result list includes `()`.          |
| `Ok([NotReducible])`        | Branch produces `NotReducible`; caller may re-enter the atom.    |
| `Ok([a, b])`                | Two non-deterministic branches are spawned, one per result atom. |

New code should prefer explicit `Ok([UNIT_ATOM])` or
`Ok([NotReducible])` over the legacy `Ok([])`.

### 18.4.2 Runtime error

`Err(Runtime(msg))` — produces an `(Error <call-atom> <msg>)` atom
that propagates as data.

### 18.4.3 No reduce / incorrect argument

`Err(NoReduce)` or `Err(IncorrectArgument)` — produces `NotReducible`,
which causes the call site to be kept as-is (see §06.4.3). These are
semantically distinct from `Runtime`: they signal "this operation is
not applicable to these arguments" rather than "something went wrong".

### 18.4.4 Execute with bindings [N]

Every grounded atom exposes two execution methods:

```
execute          : GroundedAtom × [Atom]
                 → Result<Vec<Atom>, ExecError>

execute_bindings : GroundedAtom × [Atom]
                 → Result<Iter<(Atom, Option<Bindings>)>, ExecError>
```

**Primary normative method.** `execute_bindings` is the **primary**
method. A conforming kernel MUST invoke `execute_bindings` at every
`eval` site (§06.4.2) on a grounded head. An implementation MAY
invoke `execute` as a convenience shortcut for grounded ops that
cannot produce new bindings; when it does, the kernel MUST behave
as if the result sequence of `execute` were lifted to
`execute_bindings`'s return type by pairing each atom with `None`:

```
execute_bindings(self, args)
  ≡ execute(self, args).map(|atoms|
      atoms.into_iter().map(|a| (a, None)))
```

This is the HE default implementation of `execute_bindings` when a
grounded atom implements only `execute` (see
`hyperon-atom/src/lib.rs:570-575`).

#### 18.4.4.1 Default-derivation equivalence [N]

If a grounded op overrides `execute` but **not** `execute_bindings`,
the default projection above applies. The kernel then sees exactly
one pair `(atom, None)` per returned atom; evaluation proceeds as
if `execute_bindings` had returned those pairs directly.

Implementations MAY additionally satisfy the reverse convenience: a
default `execute` that discards the `Option<Bindings>` component of
`execute_bindings`'s return. HE does not provide such a default (it
enforces the primary-method rule by calling `execute_bindings` at
the kernel boundary always). Implementations providing a reverse
default MUST document it.

#### 18.4.4.2 When to override `execute_bindings` [N]

A grounded op SHOULD override `execute_bindings` iff at least one
of its result branches produces *new bindings* — typically because:

- The op receives meta-type arguments (§8.6.1), which the kernel
  passes through un-reduced; the op may unify them against patterns
  and return bindings to the caller.
- The op is a pattern-producing grounded op (e.g., `metta`, §06.13,
  which returns the bindings of type-checked argument matches).

Overriding ops MUST satisfy:

1. The override's `Ok` branch MAY return any mix of `(atom, None)`
   and `(atom, Some(b))` pairs. `Err` variants are unchanged from
   §18.4.2–§18.4.3.
2. A returned `(atom, Some(b))` is semantically "the kernel should
   merge `b` into the caller's current `Bindings` via
   `Bindings::merge` (§04.4.3) before proceeding with `atom`".
3. If `Bindings::merge` produces loops (§04.6) for a particular
   branch, that branch is filtered via `E-EMPTY-DROP` (§06.3.5).
4. If an implementation also overrides `execute`, the two methods
   MUST agree on the binding-free subset of results: every atom
   returned by `execute` MUST also be returned by
   `execute_bindings` with `None` or empty bindings, and vice
   versa.

#### 18.4.4.3 Semantics of the binding slot [N]

| Pair                  | Effect                                                                      |
|-----------------------|-----------------------------------------------------------------------------|
| `(atom, None)`        | Caller's bindings preserved unchanged. The common case.                     |
| `(atom, Some(empty))` | Semantically identical to `None` (merge with empty is a no-op). Implementations MAY normalise to `None`. |
| `(atom, Some(b))`     | `b` is merged into the caller's `Bindings` via §04.4.3; subsequent evaluation proceeds with the merged bindings; loop-creating merges drop the branch per §06.3.5. |

#### 18.4.4.4 Non-determinism [N]

Multiple `(atom, bindings)` pairs in the returned iterator spawn
multiple kernel branches at the call site, uniformly with how
`execute`'s multi-atom return spawns branches (§06.4.1). The
branching rule is:

- One kernel branch per returned pair.
- For each branch, the caller's bindings are merged with the pair's
  `Option<Bindings>` per §18.4.4.3; then the child plan proceeds
  with the merged bindings.

#### 18.4.4.5 Invariant [N]

```
For every grounded op g and every argument tuple args:

∀ (atom, bindings) ∈ g.execute_bindings(args)_ok.
  match bindings with
  | None              → atom ∈ g.execute(args)_ok     (*)
  | Some(empty)       → atom ∈ g.execute(args)_ok     (*)
  | Some(non-empty)   → no corresponding atom-only projection required

(*) provided g.execute is overridden and does not return a strict
    subset Err. If g.execute is the default (not overridden), (*) is
    trivially satisfied because the kernel never calls g.execute
    directly.
```

In other words: `execute_bindings` is strictly more expressive than
`execute`. The default projection is conservative — it produces a
subset of what `execute_bindings` can return — and implementations
overriding both methods MUST keep them consistent on the binding-
free subset.

**Reference [I].** `hyperon-atom/src/lib.rs:558-576` — `CustomExecute`
trait defaults. `lib/src/metta/interpreter.rs:492-557` — kernel
invocation at the `eval` site. `metta` native (§06.13) is the
canonical example of a grounded op that overrides `execute_bindings`.

### 18.4.5 Display contract [N]

Every Grounded atom MUST implement the `Display` trait (Rust
`std::fmt::Display` or equivalent in other host languages). The
`Display` implementation governs:

- The output of the stdlib `println!`, `trace!`, and
  `print-alternatives!` operations (§15).
- The canonical form used by conformance-test comparators.
- The source-round-trippability property below.

**Round-trip contract [N].** A Grounded atom whose state is
representable in MeTTa source (e.g., a `Number`, `Bool`, `String`)
MUST have a `Display` implementation such that the text produced
by `Display` re-parses to an atom structurally equal to the
original:

```
parse(display(a)) ≡ a     for all round-trippable grounded atoms a
```

Round-trippable types include (but are not limited to) `Number`,
`Bool`, `String`, and user-defined atoms whose wrapped state
reduces to these primitives via the default tokenizer.

**Non-round-trippable atoms [N].** Grounded atoms whose state
cannot be expressed as MeTTa source (e.g., `FileHandle`,
`RandomGenerator`, `DynSpace` — atoms whose identity is a host
resource or live object) MUST display as a **parenthesised
sentinel** of the form

```
(<TypeName> <descriptor>)
```

where `<TypeName>` is the atom's declared `type_()` rendered as a
symbol and `<descriptor>` is an implementation-defined
human-readable summary (e.g., a file path, a seed value, a pointer
handle). The resulting text MUST parse as a legal expression atom
(so it can be safely logged and re-parsed as data, even if the
resulting atom does not recover the original live object).

**Formatting constraints [N].** In all cases, `Display` output:

- MUST NOT contain unbalanced parentheses.
- MUST NOT contain unescaped double-quote (`"`) characters outside
  of valid string literals.
- MUST NOT emit characters that would be lexically invalid in
  source text.
- SHOULD produce a deterministic result: two Display calls on the
  same atom within a single run MUST produce byte-identical
  output.

## 18.5 Serialization [N, optional]

```
serialize : GroundedAtom × Serializer → Result<(), serial::Error>
```

A grounded atom MAY support serialization to a byte representation for
persistence, network transport, or hash derivation. The serializer
interface is `hyperon-atom/src/serial.rs`, `Serializer` trait:

```rust
trait Serializer {
    fn serialize_bool(&mut self, _v: bool)  -> Result<(), Error> { Err(Error::NotSupported) }
    fn serialize_i64(&mut self, _v: i64)    -> Result<(), Error> { Err(Error::NotSupported) }
    fn serialize_f64(&mut self, _v: f64)    -> Result<(), Error> { Err(Error::NotSupported) }
    fn serialize_str(&mut self, _v: &str)   -> Result<(), Error> { Err(Error::NotSupported) }
}

enum serial::Error { NotSupported }
```

These four primitives are the **entire** conformance surface of the
serialization protocol. A grounded atom that supports serialization
calls the appropriate method(s) on the Serializer object passed in;
the serializer records the bytes however it sees fit.

### 18.5.1 `ConvertingSerializer` [N]

`ConvertingSerializer<T>` is the reverse bridge: given a receiver
that expects type `T`, it records only the first `serialize_*` call
whose value type matches `T`. This enables host code to "extract"
a specific primitive from a grounded atom via:

```
let n: Option<i64> = ConvertingSerializer::<i64>::convert(&atom);
```

### 18.5.2 `NullSerializer` [N]

`NullSerializer` accepts all four primitives silently. Its purpose is
as a type-check aid: an atom's `serialize()` returning `Ok(())` with
NullSerializer confirms the atom implements serialization in
principle, without collecting the actual bytes. Implementations
SHOULD provide `NullSerializer` for completeness.

### 18.5.3 `Hasher` bridge [N]

The `serde::Hasher` trait in `hyperon-atom/src/serial.rs:46-51` wraps
`std::hash::Hasher` as a `Serializer`. This is how grounded atoms'
hash codes are derived: via their `serialize()` output as a byte
stream, fed to the host `Hasher`. Note that `Atom` itself does NOT
implement `Hash` (see §03.8 note); hashing grounded atoms is
serialization-based, while symbol and variable atoms derive `Hash`
directly.

Not required for Kernel or Core profile.

## 18.6 Equality [N, tightened in spec-3.0]

```
eq_gnd : GroundedAtom × GroundedAtom → Bool
```

### 18.6.0 Congruence requirements [N, spec-3.0]

For any grounded type `G`, the host-provided `eq_gnd : G × G → Bool` MUST
satisfy ALL of the following five properties (the **congruence
requirements**):

1. **Reflexive**: `eq_gnd(g, g) = True` for all `g : G`.
2. **Symmetric**: `eq_gnd(g₁, g₂) = eq_gnd(g₂, g₁)` for all `g₁, g₂ : G`.
3. **Transitive**: `eq_gnd(g₁, g₂) = True ∧ eq_gnd(g₂, g₃) = True
   ⟹ eq_gnd(g₁, g₃) = True` for all `g₁, g₂, g₃ : G`.
4. **Compatible with `match_`**: if `eq_gnd(g₁, g₂) = True`, then for
   every pattern atom `p`, `match_(g₁, p)` and `match_(g₂, p)` produce
   α-equivalent BindingsSets (i.e., the multisets of resulting Bindings
   are equal modulo §4.5.3 multi-set order and §4.8.3 α-equivalence).
5. **Compatible with `serialize`**: if `eq_gnd(g₁, g₂) = True` and both
   atoms implement `serialize` (do not return `Err(NotSupported)`),
   then `serialize(g₁) = serialize(g₂)` byte-for-byte.

**Determinism (carried forward from spec-2.x):** same inputs → same
result within a run.

Default: delegate to the wrapped value's host-language equality (Rust
`PartialEq::eq`).

**Bisimilarity hazard [N, spec-3.0].** `eq_gnd` is the host-side
equality used by R.1 in §19.6 to relate grounded atoms across
implementations. Violation of any congruence requirement is a silent
bisimilarity break: two implementations that disagree on `eq_gnd` for
some grounded atom pair will produce divergent observable results
without any compile-time or runtime warning. Implementations of grounded
types MUST validate the congruence requirements at type-construction
time (e.g., via property-based testing) and MUST document any
exceptional cases.

**Conformance check [I].** Implementations of grounded types are
encouraged to add property-based tests covering the five requirements:
reflexivity (trivial), symmetry (`forall g1 g2 : G. eq_gnd(g1,g2) ==
eq_gnd(g2,g1)`), transitivity, the match-compatibility law (apply each
side's `match_` against a sample pattern set, compare BindingsSets), and
the serialize-compatibility law (apply each side's `serialize` and diff
the byte streams). HE's `Number` (§18.6.1) is the canonical example
satisfying all five requirements via its `PartialEq` and
`ConvertingSerializer` implementations.

### 18.6.0.1 Examples of compliant and non-compliant grounded types [I]

Compliant:

- HE's `Number` (`hyperon-atom/src/gnd/number.rs`) — cross-variant
  promotion `Integer(n) ≡ Float(n as f64)` is a transitivity-preserving
  equivalence; `match_` (default) and `serialize` agree on equal pairs.
- HE's `Bool` — atomic boolean; equality is structural; trivially
  congruent.

Non-compliant (HYPOTHETICAL examples — DO NOT IMPLEMENT):

- A grounded type whose `eq_gnd` consults the system clock or PID:
  violates determinism.
- A floating-point grounded type whose `eq_gnd` uses tolerance
  comparison (e.g., `|g₁ - g₂| < ε`): typically violates transitivity.
- A grounded type whose `match_` consults the receiver's host-language
  identity (pointer equality): may violate match-compatibility when
  `eq_gnd` returns True for two distinct pointer-identity values.

**Cross-host-type equality [N].** When two Grounded atoms have the
**same** declared `type_()` atom but **different** concrete
host-language types (e.g., two distinct Rust or Python encodings of
`Number`), conforming implementations MUST support equality
resolution through the `Serializer` protocol (§18.5) as follows:

1. If both atoms implement `serialize()` (i.e., neither returns
   `Err(NotSupported)` on the appropriate primitive), compare the
   primitive values they serialize to. If those primitive values
   are equal under host-language equality, `eq_gnd` returns
   `True`; otherwise `False`.
2. If exactly one side implements serialization, the comparison
   MAY fall back to `False` (since the two sides cannot be
   compared symmetrically) or to a host-language-specific
   mechanism; implementations MUST be deterministic.
3. If neither side implements serialization (both return
   `Err(NotSupported)`), `eq_gnd` returns `False` — cross-type
   atoms without a common serialization cannot be proven equal.

This rule is REQUIRED for cross-implementation interoperability:
atoms transmitted between MeTTa runners running different host
languages (e.g., the C FFI and the Python FFI) must be comparable
even when their host-language representations differ. HE currently
implements this for `Number` and `Bool` via `ConvertingSerializer`
(§18.5.1); future implementations SHOULD follow this pattern for
all built-in grounded types.

### 18.6.1 Built-in Number equality [N]

The built-in `Number` type is a Rust enum with `Integer(i64)` and
`Float(f64)` variants (`hyperon-atom/src/gnd/number.rs`). Its
`PartialEq::eq` implements **numeric promotion**: an `Integer(n)` is
considered equal to `Float(n as f64)` when `n`'s `f64` representation
is exact. Programs that rely on this cross-variant equality are
portable; conforming implementations MUST respect numeric promotion
for the `Number` type.

```
(== 1 1.0)       ; ⇒ True
(== 1 1)         ; ⇒ True
(== 1.0 1.0)     ; ⇒ True
```

Custom grounded types MAY implement similar cross-representation
equalities. The kernel makes no broader assumption: for types other
than `Number`, `eq_gnd` is whatever the implementor decides.

## 18.7 Construction: `AutoGrounded` vs `CustomGrounded` [N]

### 18.7.1 AutoGrounded

For any host type `T : 'static + PartialEq + Clone + Debug`:

- `type_()`: returns a Symbol atom derived from `T`'s Rust type name.
  Specific well-known mappings: `i64` → `Number`, `f64` → `Number`,
  `bool` → `Bool`, `String` → `String`.
- `match_()`: `match_by_equality`.
- `execute()`: NOT IMPLEMENTED — returns `Err(NoReduce)`.
- `eq_gnd()`: `PartialEq::eq`.

Trivially cheap to construct from any qualifying host type.

### 18.7.2 CustomGrounded

A host type implements the `Grounded` trait (and `Display`) to
override any of the above. Stdlib ops (e.g., `+`, `map-atom`,
`random-int`) are CustomGrounded atoms.

## 18.8 Runtime model [N]

When the kernel's `eval` instruction encounters an expression whose
head is a grounded atom:

1. Check `as_grounded().as_execute()`:
   - If `None` (non-executable): fall back to space query (§06.4.4).
   - If `Some(executable)`: invoke `executable.execute_bindings(args)`.
2. Dispatch on the result per §6.4.1–§6.4.3.

## 18.9 Error atoms produced by the FFI [N]

| Error                       | Source                                                    |
|-----------------------------|-----------------------------------------------------------|
| `(Error call Runtime(msg))` | Grounded op's `Err(Runtime(msg))`                         |
| `NotReducible`              | Grounded op's `Err(NoReduce)` or `Err(IncorrectArgument)` |
| `Empty`                     | Grounded op returned `Ok([])` (legacy)                    |

## 18.10 Bisimilarity requirements for custom grounded atoms [N]

For two implementations to be bisimilar with respect to programs using
custom grounded atoms, the custom atoms MUST be behaviorally equivalent:

- Same `type_()` output.
- Same `match_()` output for same inputs (as BindingsSet, modulo α).
- Same `execute_bindings()` output for same inputs (as a multiset of
  `(Atom, Option<Bindings>)` pairs, modulo α on both components).
- Same `execute()` output for same inputs (as Vec<Atom>, modulo α).
  Per §18.4.4.5 invariant, this is implied by `execute_bindings`
  agreement on the binding-free subset.
- Same `eq_gnd()` output for same inputs.

If a grounded atom embeds host state (e.g., random-generator), the
state must be the same in both implementations for execute output to
agree; see §17.1 determinism discussion.

## 18.11 Construction from MeTTa source [N]

Grounded atoms are NOT constructable from pure MeTTa source text alone
(there is no syntactic form for them outside of tokenizer-produced
literals). To introduce a grounded atom into a program, one must:

1. Register a tokenizer entry whose constructor produces the atom
   (§01.6), OR
2. Use the `(bind! symbol <grounded-value>)` form (§10.7) where
   `<grounded-value>` was produced by a prior grounded operation.

## 18.12 DynSpace and space-wrapping atoms [N]

A **DynSpace** is a grounded atom wrapping a mutable space. Its
canonical type is the reserved symbol `SpaceType` (§8.1b,
`ATOM_TYPE_SPACE`).

### 18.12.1 Representation

```
DynSpace ≡ Rc<RefCell<dyn SpaceMut>>
```

The `Rc` enables cheap cloning (shared ownership); the `RefCell`
permits interior mutability required by `add`, `remove`, and
`query_mut`. Cloning a DynSpace atom shares the backing cell — so
two atoms constructed from the same `Rc::clone(...)` observe the
same space contents.

### 18.12.2 Equality

Two DynSpace atoms are `eq_gnd`-equal **iff** their internal
`Rc`-pointers are identical. Observationally-identical content does
NOT imply equality; equality is **identity**.

### 18.12.3 `match_`

A DynSpace's default `match_` routes to
`self.borrow().query(other)`: matching a space against a pattern
runs that pattern as a query. This is the foundation of
`(match &space pattern template)` (§14.3).

### 18.12.4 Construction from C/Python

- Rust: `Atom::gnd(DynSpace::new(GroundingSpace::new()))`.
- C (hyperonc): `atom_gnd_for_space(space_t*)` returns an atom
  wrapping the C-side space handle (§18.13).
- Python: `G(DynSpace.new())` or the `Space` class wrapper.

Reference: `hyperon-space/src/lib.rs:282-338` —
`DynSpace` type, `PartialEq`, `Grounded`, `match_`.

## 18.13 C FFI (hyperonc) contract [N]

The C FFI is a parallel normative surface. Functions, types, and
macros declared in the `hyperonc` headers (generated from `c/src/`)
are usable from any C-linkable host language (C++, Swift, Go,
Python ctypes, …).

### 18.13.1 `gnd_api_t` vtable

A C-language grounded atom provides a vtable of function pointers.
The exact signatures (as exported by HE `c/src/atom.rs`):

```c
typedef struct gnd_api_t {
    /* Required. */
    bool            (*eq)      (const gnd_t *self, const gnd_t *other);
    gnd_t *         (*clone)   (const gnd_t *self);

    /* Buffer-and-length display convention [N].
       `buf` is a writable byte buffer of `buf_len` bytes. The callee
       writes its Display form into `buf` up to `buf_len` bytes and
       returns the FULL length the full Display form would have
       required. The caller may:
         - Accept truncation (buf_len < returned-len) and use the
           partial write.
         - Re-allocate and call again with a buffer of at least the
           returned length.
       This matches HE's `extern "C" fn(*const gnd_t, *mut c_char,
       usize) -> usize` at `c/src/atom.rs:590`. It is NOT a
       callback-with-ctx pattern (earlier spec drafts mistakenly
       declared one). */
    size_t          (*display) (const gnd_t *self,
                                char *buf, size_t buf_len);

    void            (*free)    (gnd_t *self);

    /* Optional (nullable function pointers). */
    exec_error_t    (*execute) (gnd_t *self, const atom_vec_t *args,
                                atom_vec_t *results);
    bindings_set_t  (*match_)  (const gnd_t *self, const atom_t *other);
    serial_result_t (*serialize)(const gnd_t *self,
                                 const serializer_api_t *sapi,
                                 void *ser_ctx);
} gnd_api_t;
```

### 18.13.2 `gnd_t` header

```c
typedef struct gnd_t {
    const gnd_api_t *api;   /* Pointer to the vtable above. */
    atom_t           typ;   /* Type atom, embedded BY VALUE. */
    /* ...implementor payload follows... */
} gnd_t;
```

The first two fields (in order) are **normative**; the implementor
appends its private data after them. `typ` is embedded **by value**
(not by pointer): the entire `atom_t` struct lives inline inside
`gnd_t`, matching HE's `c/src/atom.rs:609-616` layout. Earlier spec
drafts declared `typ` as `atom_t *typ`; that was an ABI error.
Plugin implementors MUST layout the struct with the inline `atom_t`
to avoid alignment and lifetime mistakes. The runtime reads the
`atom_t` by taking its address (`&gnd->typ`) when an `atom_t *` is
needed.

### 18.13.3 Primitive constructors

| C function               | Produces                           |
|--------------------------|------------------------------------|
| `atom_sym(name)`         | Symbol atom with the given name.   |
| `atom_var(name)`         | Variable atom.                     |
| `atom_expr(children…)`   | Expression atom.                   |
| `atom_bool(b)`           | Grounded `Bool` atom.              |
| `atom_int(i)`            | Grounded `Number::Integer` atom.   |
| `atom_float(f)`          | Grounded `Number::Float` atom.     |
| `atom_string(s)`         | Grounded `String` atom.            |
| `atom_gnd_for_space(sp)` | Grounded atom wrapping a space.    |
| `atom_get_space(a)`      | Accessor: extract space from atom. |

### 18.13.4 `exec_error_t`, `bindings_set_t`, `serializer_api_t`

These are C mirrors of the Rust types:

- `exec_error_t` — discriminated union of `Runtime(String)`,
  `NoReduce`, `IncorrectArgument`.
- `bindings_set_t` — opaque handle; created and iterated via
  `bindings_set_new`, `bindings_set_push`, `bindings_set_size`,
  `bindings_set_get`.
- `serializer_api_t` — vtable for a C-language Serializer
  (`serialize_bool`, `serialize_i64`, `serialize_f64`,
  `serialize_str`).
- `serial_result_t` — `OK` / `NOT_SUPPORTED`.

Reference: `c/src/atom.rs`, `c/src/bindings.rs`, `c/src/serial.rs`.

## 18.14 Python FFI [N]

The Python bindings (`python/hyperon/atoms.py`) expose a mirror API
suitable for authoring grounded atoms directly in Python.

### 18.14.1 Atom constructors

| Python         | Produces                                                                 |
|----------------|--------------------------------------------------------------------------|
| `S("name")`    | Symbol atom.                                                             |
| `V("name")`    | Variable atom.                                                           |
| `E(a, b, c)`   | Expression atom `(a b c)`.                                               |
| `G(obj)`       | Grounded atom wrapping `obj` — `obj` must be a `GroundedObject` subtype. |
| `ValueAtom(v)` | Auto-grounded atom for a Python primitive (int, float, bool, str).       |

### 18.14.2 `OperationObject` / `OperationAtom`

```python
from hyperon import OperationAtom

my_op = OperationAtom("my-op", my_py_callable, unwrap=True)
```

- `unwrap=True` (default): each argument is `.get_object()`-unwrapped
  before being passed to `my_py_callable`. Return value is re-wrapped.
- `unwrap=False`: arguments are passed as raw `Atom` objects; the
  callable returns a list of `Atom`.

### 18.14.3 `MatchableObject`

A Python class subtypes `MatchableObject` to implement custom
matching:

```python
class MySet(MatchableObject):
    def match_(self, pattern: Atom) -> List[Bindings]: ...
```

The returned list becomes the `BindingsSet` on the Rust side.

### 18.14.4 Error mapping

| Python exception         | Rust `ExecError`    |
|--------------------------|---------------------|
| `NoReduceError`          | `NoReduce`          |
| `IncorrectArgumentError` | `IncorrectArgument` |
| `MettaError(msg)`        | `Runtime(msg)`      |

### 18.14.5 Serialization

Python's `SerialResult.NOT_SUPPORTED` maps to Rust's
`serial::Error::NotSupported`. The four primitive methods
`serialize_int`, `serialize_float`, `serialize_bool`, `serialize_str`
correspond directly to the Rust Serializer methods.

### 18.14.6 `Kwargs` atom

Python bindings recognise an expression whose head is the literal
symbol `Kwargs` as carrying keyword arguments; the auto-unwrap logic
converts such expressions to Python kwargs when calling through an
`OperationAtom(unwrap=True)` callable.

Reference: `python/hyperon/atoms.py` lines 331–597.

## 18.15 Source reference [I]

- `hyperon-atom/src/lib.rs` — `Grounded` trait and defaults.
- `hyperon-atom/src/gnd/` — built-in grounded types (number, string,
  function).
- `hyperon-atom/src/serial.rs` — `Serializer`, `Hasher` bridges.
- `hyperon-space/src/lib.rs` — `DynSpace`.
- `c/src/` — C FFI.
- `python/hyperon/atoms.py` — Python FFI.
- `lib/src/metta/runner/stdlib/*.rs` — stdlib grounded ops.

## 18.16 Conformance tests [N]

`conformance/T04-kernel/gnd-*.metta`, `conformance/T06-stdlib/gnd-*.metta`.
