# §03 — Atoms: The Data Model

## 3.1 Overview [N]

Atoms are the sole data values of MeTTa. Every value, pattern, expression,
and program fragment is an atom. Atoms are classified into four **kinds**,
also called **meta-types**:

- **Symbol** — an identifier.
- **Variable** — a pattern-matching placeholder.
- **Expression** — a tuple of child atoms.
- **Grounded** — an opaque host-value with custom behaviour.

## 3.2 Symbol atoms [N]

A **symbol atom** carries a single piece of information: its **name**, an
arbitrary finite Unicode string. Two symbol atoms `s₁` and `s₂` are equal
(by `eq`) iff their names are equal as Unicode strings.

Symbol atoms have no mutable state, no hidden identity, and no internal
structure beyond their name.

**Syntactic representation.** A WORD token with no matching tokenizer
entry produces a symbol. Its name is the token text verbatim.

**Meta-type.** `Symbol` (§08.6).

## 3.3 Variable atoms [N]

A **variable atom** carries a **name** and an **internal ID**, a
nonnegative integer. Variables participate in pattern matching (§04) and
are bound to values via `Bindings`.

Two variable atoms are equal iff both their names and their IDs are equal.

**Freshness.** New variables introduced at runtime by renaming operations
(e.g. during match-preparation or across stack frames) receive a unique,
previously unused ID. HE's reference mechanism is a process-wide
`AtomicUsize` counter starting at **1** (not 0) with `Ordering::Relaxed`
increments (`hyperon-atom/src/lib.rs:222`). Implementations MAY use any
scheme that guarantees freshness within a single program execution; the
observable quotient of behaviour modulo α-renaming MUST NOT depend on
specific ID numbers.

**Variable ID contract [N].** The following are normative:

- **ID domain.** Variable IDs are non-negative integers drawn from a
  monotonically advancing counter or any scheme that produces
  pairwise-distinct values within a single program execution.
- **Parser-produced IDs.** All variables produced by the parser from
  source text have ID = 0. ID = 0 is reserved for parser output; the
  freshening operator (`make_variables_unique`) MUST NOT return ID = 0.
- **Fresh ID positivity.** Every ID produced by freshening MUST be
  strictly positive (`> 0`). Programs MUST NOT rely on a specific
  value; conformance compares output modulo α (§04.8).
- **Scope of freshness.** "Previously unused" applies within a
  single program execution (a single MeTTa runner session). IDs are
  NOT required to be fresh across program executions or across
  multiple simultaneous runners sharing a process (though HE's
  `AtomicUsize` counter happens to provide this stronger guarantee;
  informative).
- **Shared-ID preservation during rename.** See below.

**Shared-ID preservation during rename.** When a compound atom is
re-freshened (e.g. via `make_variables_unique`), all occurrences of the
**same** variable within the atom MUST map to the **same** new ID. HE
uses a `CachingMapper` to enforce this (`hyperon-atom/src/lib.rs:342`).
Consequence: `((foo $x) (bar $x))` rewritten through `make_unique`
yields `((foo $x#42) (bar $x#42))` with a single fresh ID shared across
occurrences, not two distinct IDs.

**Normative algorithm [N].** The `make_variables_unique` operation
MUST implement shared-ID preservation as follows:

```
fn make_variables_unique(a: Atom) -> Atom:
    let mut mapper: Map<(Name, ID), ID> = empty
    rec recurse(atom):
        match atom:
            Variable(name, old_id) =>
                let new_id = mapper.get_or_insert(
                    (name, old_id),
                    || fresh_id())
                Variable(name, new_id)
            Expression(children) =>
                Expression(children.map(recurse))
            _ =>
                atom  // Symbol, Grounded: unchanged
    return recurse(a)
```

The map key `(Name, ID)` ensures that:

- Two variables with the same name but different IDs receive
  different fresh IDs.
- Two variables with the same name AND the same ID (i.e., the same
  variable atom) receive the same fresh ID.
- Variables with distinct names never collide, regardless of ID.

Implementations MAY inline this behaviour (e.g., via a
`CachingMapper` object as HE does) but the observable output MUST
match this algorithm.

**Name restrictions.** A variable name MUST NOT contain `#` as parsed
input. The sequence `name#ID` is the canonical display form for a
variable with ID > 0; it is not parser-producible for user source.

**Name parsing via `parse_name`.** HE exposes
`VariableAtom::parse_name("name#ID")` to construct a variable with a
specific name/ID pair round-tripped from display form (used internally
by the C API for atom serialisation). Error cases that `parse_name`
rejects:
- Empty name.
- `#` without a trailing digit sequence.
- Two or more `#` characters.

A freshly-parsed source variable has ID = 0.

**Syntactic representation.** A token `$foo` produces a variable with
name `foo` and ID 0. The token `$` produces a variable with empty name
and ID 0.

**Meta-type.** `Variable` (§08.6).

### 3.3.1 ID counter domain and exhaustion [N]

The ID counter is a non-negative integer domain of implementation-defined
width, subject to the following normative constraints:

- **[N] Minimum width.** The ID domain MUST be at least 64-bit unsigned
  (or an equivalent ordinal scheme capable of producing at least
  2^64 distinct values).
- **[N] Distinctness within a program execution.** Every ID produced
  by freshening within a single program execution MUST be distinct
  from every other ID produced by freshening in the same execution.
  Parser-produced ID = 0 is shared by construction and is NOT part of
  "produced by freshening".
- **[N] Exhaustion behaviour.** On counter saturation (e.g., 64-bit
  counter wrap), an implementation MUST either:
  1. **Abort.** Raise an implementation-defined error aborting the
     runner with diagnostic `"variable ID counter exhausted"` or
     equivalent; OR
  2. **Widen.** Transparently switch to an extended-width scheme
     (e.g., a `u128` tail, or a secondary generation counter) that
     preserves pairwise distinctness with every previously emitted
     ID.

  An implementation MUST NOT silently return a previously-used ID.

**Rationale [I].** Bisimilarity depends on *fresh* meaning *distinct*.
Two conforming implementations with different exhaustion policies
remain observationally equivalent under `≡α` on any realizable
workload (2^64 allocations per program execution is unreachable in
practice), so the normative ban on silent collision is what matters.

**Source reference [I].** HE uses a process-wide `AtomicUsize`
counter at `hyperon-atom/src/lib.rs:222` that wraps on saturation
per Rust reference; HE does not currently detect this condition.
Tracked as §E.9.2(T) — low-severity open bug; unreachable in
practice but MUST be fixed for strict conformance.

### 3.3.2 Fresh-variable counter discipline [N, spec-3.0]

The fresh-variable counter is a single allocator shared across all
interpretation activity within a single runner instance.

- **[N] Per-runner uniqueness.** All variable IDs allocated by a runner
  during the lifetime of a single program execution are pairwise
  distinct (subject to §3.3.1's exhaustion policy).
- **[N] Monotonic allocation.** Successive allocations from the
  counter return strictly-increasing values. Implementations MAY
  re-use the IDs of variables that have become unreachable (e.g., via
  garbage collection) iff the re-used IDs are still distinct from any
  ID currently in scope; the simpler implementation is to never re-use.
- **[N] Multi-threaded allocation.** Under sub-profile MT-Shared and
  MT-Partitioned, the counter MUST be atomic (e.g., a compare-and-swap
  loop, a lock-free monotonic counter, or a per-thread chunked
  allocator with a global reservation step). The **order** of
  allocation across threads is **non-observable** (§19.2 item 1):
  variable IDs do not appear in observable atoms because
  α-equivalence (§3.12, §19.3) quotients them out.
- **[N] Counter scope.** The counter is scoped to a single runner
  instance. Two runners (created via separate `Metta::new()` calls) MAY
  use independent counters; cross-runner ID collision is permitted
  because cross-runner atom transfer requires explicit serialization
  (§18.5), which strips IDs.

**Bisimilarity implication [N].** Two implementations differing in
their counter allocation order are bisimilar iff observable atoms
remain α-equivalent. Implementations that emit variable IDs in error
atoms (e.g., `(Error $_42 BadType)`) MUST satisfy §4.10 (freshening in
error atoms), which requires α-normalization at the observation
boundary.

**HE compatibility [I].** HE's `AtomicUsize` counter
(`hyperon-atom/src/lib.rs:222`) increments with `Ordering::Relaxed`,
which under MT may produce non-deterministic allocation orders across
threads. Per the rules above, this is conforming because the IDs are
not observable.

## 3.4 Expression atoms [N]

An **expression atom** is an ordered, finite list of **child atoms**. The
list may have any length n ≥ 0. An expression with n = 0 is the **unit
atom** `()` (§03.5).

Two expressions are equal iff they have the same number of children and
each pair of same-position children is equal.

**Convention.** For an expression `(a₁ … aₙ)` with n ≥ 1, the first child
`a₁` is informally called the **head**; the sublist `(a₂ … aₙ)` is
informally called the **tail**. This is purely convention; the data model
treats all children uniformly.

**Optimization flag.** Internally, an expression may carry an "evaluated"
flag used by the top-level interpreter to short-circuit re-evaluation
of already-reduced atoms (see `ExpressionAtom::set_evaluated`). This flag
is **not observable** externally (it is never exposed by `match`, by
`get-metatype`, by serialization, or by printing). Implementations MAY
omit it; the spec treats it as an implementation optimisation with no
semantic consequence.

**Syntactic representation.** `OPEN-PAREN` followed by children, separated
by whitespace/comments, followed by `CLOSE-PAREN`.

**Meta-type.** `Expression` (§08.6).

## 3.5 The unit atom [N]

The **unit atom**, written `()`, is the expression with zero children. It
is the canonical value returned by operations with no meaningful result
(e.g., side-effect-only operations like `println!`).

The unit type is written `(->)` (the arrow symbol alone, which is a
one-element expression). This is the conventional type of side-effect
operations; see §08 and §11.8 (`nop`).

## 3.6 Grounded atoms [N]

A **grounded atom** wraps a host-language (Rust) value. It exposes a
fixed **interface** via the `Grounded` trait. The full normative
trait surface is specified in §18.1; the following summary suffices
for the atom-algebra level:

- `type_() → Atom` — the type atom of the grounded value.
- `eq_gnd(other) → bool` — default is by equality of underlying values
  (§18.6 for cross-type-equality rules).
- `match_(other) → BindingsSet` — optional custom matcher; default is:
  if `eq_gnd(other)`, produce a single empty-binding set; else, the
  empty set. Full contract in §4.1.1 and §18.1.
- `execute(args) → Result<Vec<Atom>, ExecError>` — optional executable
  behaviour; default is "not executable". §06.4, §18.3.
- `serialize(serializer) → Result<(), Error>` — optional
  serialization hook. Default returns `Err(NotSupported)`. Full
  serialization protocol in §18.5.
- `Display`/`Debug` — MUST be implemented by every concrete Grounded
  type (via supertrait bounds); see §18.4.4 for the display
  round-trip contract.

The above five methods collectively form the **Grounded interface**.
Implementations MUST treat any atom satisfying this interface as a
Grounded atom in all kernel and type rules.

### 3.6.1 AutoGrounded atoms [N]

An **AutoGrounded** atom is the default wrapping of a Rust type `T` that
implements `'static + PartialEq + Clone + Debug`. It has:

- Type: the atom `(sym T_name)` where `T_name` is a canonical Rust type
  name. For built-in numeric types, the type atoms are `Number` (for
  integers and floats alike via the `Number` sum type; see §13).
- Matching: equality (`PartialEq::eq` on the underlying values).
- Not executable.
- Serialization: returns `Err(NotSupported)` by default. The
  AutoGrounded wrapping does not override `serialize()`.

AutoGrounded is the mechanism through which host values flow into MeTTa.

**Example (normative shape) [N].** An AutoGrounded wrapper's method
surface is equivalent to:

```rust
impl Grounded for AutoGroundedWrapper<T> {
    fn type_(&self) -> Atom { Atom::sym(rust_type_name::<T>()) }
    fn as_execute(&self) -> Option<&dyn CustomExecute> { None }
    fn as_match(&self) -> Option<&dyn CustomMatch> { None }
    fn serialize(&self, _serializer: &mut dyn Serializer)
        -> serial::Result {
        Err(serial::Error::NotSupported)
    }
}
```

Implementations MAY omit the `serialize` stub if they provide a
default implementation returning `Err(NotSupported)` in a
supertrait or blanket impl; the observable behaviour is the same.

### 3.6.2 CustomGrounded atoms [N]

A **CustomGrounded** atom implements the `Grounded` trait to override one
or more default aspects. A Custom grounded may:

- Declare a parameterised type (e.g. `(List Number)` via a dependent
  type atom).
- Implement a custom matching procedure, producing non-trivial
  `BindingsSet` values (including non-deterministic splits). §04.3.
- Implement an executable behaviour, making the atom directly invocable
  by `eval`. §06.4.

All stdlib operations are CustomGrounded executable atoms, with the
`execute` method carrying their operational definitions.

### 3.6.3 Grounded atom equality [N]

Two grounded atoms are equal iff one of the following holds:

- Both are AutoGrounded wrapping values of the same Rust type, and those
  values are equal by `PartialEq::eq`.
- One is CustomGrounded and its `eq_gnd` returns true for the other.

**Symmetry.** Custom `eq_gnd` implementations SHOULD be symmetric
(`eq_gnd(a,b) = eq_gnd(b,a)`) and MUST be deterministic (repeated calls
with the same arguments return the same result). Implementations that
violate these properties are non-conforming.

### 3.6.4 Grounded atom meta-type [N]

`Grounded` (§08.6). The meta-type is determined structurally by the
atom being a Grounded variant, independently of the wrapped value's type.

## 3.7 Meta-type classification [N]

The total function `metatype : Atom → MetaType`:

```
metatype(Symbol(_))     = Symbol
metatype(Variable(_))   = Variable
metatype(Expression(_)) = Expression
metatype(Grounded(_))   = Grounded
```

Meta-types form a partition of atoms: every atom has exactly one
meta-type. See §08.6 for the type-theoretic consequences.

## 3.8 Structural equality `eq` [N]

Structural equality is defined by the following congruence:

```
eq(Symbol(n₁), Symbol(n₂))        = (n₁ = n₂)
eq(Variable(n₁,i₁), Variable(n₂,i₂)) = (n₁ = n₂) ∧ (i₁ = i₂)
eq(Expression(⟨a₁,…⟩), Expression(⟨b₁,…⟩)) =
     |⟨a₁,…⟩| = |⟨b₁,…⟩| ∧ ∀k. eq(aₖ, bₖ)
eq(Grounded(g₁), Grounded(g₂))    = (g₁.eq_gnd(g₂))
eq(_, _)                          = false    (different kinds)
```

Note that structural equality is **not** α-equivalence (see §04.8). `$x`
and `$y` are structurally distinct even though they may be α-equivalent
in a larger context. Structural equality is what `==` (§11.6) tests.

## 3.9 Free variables `fv` [N]

```
fv(Symbol(_))                 = ∅
fv(Variable(x))               = { x }
fv(Expression(⟨a₁,…,aₙ⟩))     = ⋃ᵢ fv(aᵢ)
fv(Grounded(g))               = fv_gnd(g)    (see below)
```

For AutoGrounded atoms, `fv_gnd = ∅` (host values contain no MeTTa
variables). For CustomGrounded atoms, `fv_gnd` is implementation-defined
but SHOULD be `∅` unless the atom intentionally embeds MeTTa variables
(e.g., a `Bindings`-as-atom for `collapse-bind`, §06.11).

## 3.10 Substitution `a[b/x]` [N]

Capture-avoiding substitution is defined as follows:

```
Symbol(n)[b/x]        = Symbol(n)
Variable(y)[b/x]      = b    if y = x
                      = Variable(y)   otherwise
Expression(⟨a₁,…,aₙ⟩)[b/x] = Expression(⟨a₁[b/x], …, aₙ[b/x]⟩)
Grounded(g)[b/x]      = Grounded(g[b/x])   (custom; default identity)
```

Capture avoidance is trivially satisfied because MeTTa has no lexical
binding constructs; no sub-atom shadows the variable `x` over which the
substitution is performed. Variable freshness at the kernel level (§06)
ensures `b`'s own free variables do not collide with names used
elsewhere.

## 3.11 Application of bindings `θ · a` [N]

Applying bindings `θ` to atom `a`:

```
θ · Symbol(n)               = Symbol(n)
θ · Variable(x)             = θ · (θ.resolve(x))   if θ.resolve(x) = Some(v)
                            = Variable(x)           if unbound
θ · Expression(⟨a₁,…,aₙ⟩)   = Expression(⟨θ·a₁, …, θ·aₙ⟩)
θ · Grounded(g)             = Grounded(θ·g)   (custom; default identity)
```

Where `θ.resolve(x)` is defined as:

1. If `x` is bound to a value `v` in `θ` (through any equality chain),
   return `Some(v)`.
2. Otherwise, if `x` is in `θ` only as part of variable-equality
   equivalence classes, return `Some(Variable(repr))` where `repr` is a
   canonical representative of `x`'s class.
3. Otherwise (not in `θ` at all), return `None`.

Implementations MUST detect cyclic resolution chains and treat a cycle as
`None` (an unresolved variable), preventing infinite recursion. §04.6.

## 3.12 α-equivalence `a ≡α b` [N]

Two atoms are α-equivalent iff they are structurally equal up to a
bijective renaming of their free variables.

Formally, `a ≡α b` iff there exists a bijection `ρ : fv(a) → fv(b)` such
that the atom obtained by replacing each free `x ∈ fv(a)` with `ρ(x)`
is structurally equal to `b`.

α-equivalence is used in observational equivalence (§19) because internal
variable IDs are not observable.

## 3.13 Atom constructors [N]

The Rust API exposes five atom constructor functions on `Atom` that
are normative for spec-level understanding (the user-facing MeTTa
surface uses these implicitly through the parser and the FFI):

| Constructor                                     | Produces                            | Notes                                                                                                  |
|-------------------------------------------------|-------------------------------------|--------------------------------------------------------------------------------------------------------|
| `Atom::sym<T: Into<UniqueString>>(name)`        | `SymbolAtom`                        | `UniqueString` permits interned static symbols via the `sym!` macro.                                   |
| `Atom::var<T: Into<UniqueString>>(name)`        | `VariableAtom` with ID 0            | Fresh ID via `make_unique`; see §3.3.                                                                  |
| `Atom::expr<T: Into<CowArray<Atom>>>(children)` | `ExpressionAtom`                    | `CowArray` enables both shared and owned child arrays.                                                 |
| `Atom::gnd<T: CustomGroundedType>(val)`         | `CustomGroundedAtom` wrapping `val` | Used for Grounded atoms that override any of the `Grounded` trait methods (e.g. stdlib ops, DynSpace). |
| `Atom::value<T: AutoGroundedType>(val)`         | `AutoGroundedAtom` wrapping `val`   | Used for primitive wrappers (`i64`, `f64`, `bool`, `String`).                                          |

The `gnd` vs. `value` split is **load-bearing** for FFI authors:
- `Atom::gnd` → type implements `Grounded` trait (§18.2–§18.6).
- `Atom::value` → type implements only `'static + PartialEq +
  Clone + Debug`; grounded methods derive defaults.

Reference: `hyperon-atom/src/lib.rs:851–935`.

## 3.14 Source reference [I]

- HE atom algebra: `hyperon-atom/src/lib.rs`.
- `SymbolAtom` at lines 131–153.
- `VariableAtom` at lines 229–346.
- `ExpressionAtom` at lines 158–215.
- Grounded trait: `hyperon-atom/src/lib.rs` in the module header (lines 25–42)
  and in the `Grounded` trait implementation sections.

## 3.15 Conformance tests [N]

See `conformance/T03-matching/` for matching and bindings tests,
`conformance/T02-parsing/` for structural equality tests.

- Atoms with identical names are equal (symbol equality).
- Atoms with same name but different IDs are distinct (variable
  equality).
- Expressions are equal iff children are pointwise equal.
- `==` on structurally unequal atoms returns `False`.
- `get-metatype` returns the correct meta-type for each of the four kinds.
