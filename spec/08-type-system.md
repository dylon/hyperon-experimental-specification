# §08 — Type System

This section specifies MeTTa's type system. Types are first-class atoms;
typing relations are queries against a space. The system is bidirectional
(synthesize + check) with subtyping and a special top-type `%Undefined%`
that disables most type errors.

## 8.1 Types are atoms [N]

Every type `T` is an atom. There is no distinction at the data level
between types and values; the typing judgment assigns meaning.

Type declarations are space atoms of the form `(: x T)`. The typing
relation is computed by querying the current space for such atoms.

## 8.1a The `Type` kind [N]

`Type` is a distinguished reserved symbol atom (HE:
`ATOM_TYPE_TYPE`, `lib/src/metta/mod.rs:14`). It is the **kind** of
types — i.e., the classifier of type-level terms.

### Well-formedness at the kind level

- A **base type** is a symbol atom with `(: T Type)` in scope (or a
  built-in type as enumerated in §8.1b).
- A **type constructor** is an atom with type
  `(-> K₁ … Kₙ Type)` for some kinds `K₁, …, Kₙ` (themselves `Type`
  or kind expressions).
- A **dependent type constructor** may have ordinary values as
  parameters, e.g. `(: Vec (-> $t Number Type))`.

### Kind semantics

Reading `(get-type <symbol>)` on a type `T` declared `(: T Type)`
returns `Type`. Reading `(get-type Type)` is implementation-defined
(HE treats `Type` as self-classifying for pragmatic reasons; a formal
Type-in-Type or stratified-kind discipline is a future extension and
is not required for conformance).

### Examples

```
(: Either (-> Type Type Type))         ; two-parameter sum type
(: List (-> Type Type))                ; list type constructor
(: Vec (-> $t Number Type))            ; dependent vector type
(: Nat Type)                           ; base type
```

These forms appear in conformance tests under T05-typing and in HE's
test suite at `python/tests/scripts/d1_gadt.metta`,
`d3_deptypes.metta`, `d5_auto_types.metta`.

## 8.1b Reserved type atoms [N]

The following type atoms are reserved. Implementations MUST treat
them with the specified role.

| Atom               | HE constant                                             | Role                                                     |
|--------------------|---------------------------------------------------------|----------------------------------------------------------|
| `%Undefined%`      | `ATOM_TYPE_UNDEFINED`                                   | Top (§8.5) and type-match wildcard (§8.5.1).             |
| `Type`             | `ATOM_TYPE_TYPE`                                        | Kind of types (§8.1a).                                   |
| `Atom`             | `ATOM_TYPE_ATOM`                                        | Universal meta-type (§8.6); meta-type check only.        |
| `Symbol`           | `ATOM_TYPE_SYMBOL`                                      | Meta-type of symbol atoms.                               |
| `Variable`         | `ATOM_TYPE_VARIABLE`                                    | Meta-type of variable atoms.                             |
| `Expression`       | `ATOM_TYPE_EXPRESSION`                                  | Meta-type of expression atoms.                           |
| `Grounded`         | `ATOM_TYPE_GROUNDED`                                    | Meta-type of grounded atoms.                             |
| `Number`           | `ATOM_TYPE_NUMBER`                                      | Grounded type for `Number::Integer` and `Number::Float`. |
| `Bool`             | `ATOM_TYPE_BOOL`                                        | Grounded type; values `True`, `False`.                   |
| `String`           | `ATOM_TYPE_STRING`                                      | Grounded type for the `Str` wrapper.                     |
| `SpaceType`        | `ATOM_TYPE_SPACE`                                       | Grounded type for `DynSpace` atoms.                      |
| `ErrorType`        | stdlib (`stdlib.metta:10`)                              | Type of `(Error …)` expressions (§8.8.1).                |
| `ErrorDescription` | §C.10 (required declaration; HE gap tracked at §E.9.2(K)) | Codomain of error-constructor symbols.                   |
| `StateMonad`       | stdlib (type constructor)                               | `(-> Type Type)`; state-wrapper (§14.5).                 |
| `RandomGenerator`  | builtin (`random.rs`)                                   | Grounded type for RNG atoms (§17.1).                     |
| `FileHandle`       | builtin (`fileio.rs`)                                   | Grounded type for open files (§17.2).                    |
| `ThreadHandle`     | spec §21.13.1 (sub-profile MT)                          | `(-> Type Type)`; parametric thread handle (§21.13.1).   |

Additional reserved type atoms MAY be introduced by built-in modules
(§17) subject to their profile gating.

**Note on the unit type.** There is NO reserved symbol atom named
`Unit`. The unit type is the one-child expression `(->)` — the arrow
symbol alone as the sole child of an expression. Its formal
specification is in §8.1c.

## 8.1c The unit atom and unit type [N]

### 8.1c.1 The unit atom `()`

The **unit atom** is the zero-child expression atom written `()`. In
HE it is bound to the constant `UNIT_ATOM`
(`lib/src/metta/mod.rs:50`). The unit atom carries no information and
conventionally marks successful completion of a side-effect-only
operation.

### 8.1c.2 The unit type `(->)`

The **unit type** is the one-child expression consisting of just the
arrow symbol, i.e. the atom `(->)`. In HE it is bound to the constant
`UNIT_TYPE` (`lib/src/metta/mod.rs:51`). Because the type is an
expression (not a symbol atom), there is NO reserved symbol `Unit`;
programs MUST NOT assume such a symbol is pre-declared.

### 8.1c.3 Typing rule

```
────────────────── (UNIT-INHAB)
Σ ⊢ ()  ⇐  (->)
```

`()` is the sole canonical inhabitant of `(->)`. Implementations MAY
accept additional expressions at type `(->)` via user `(:
<atom> (->))` declarations, but the canonical inhabitant is `()`.

### 8.1c.4 Unit vs. arrow type

`is_func((->))  = False`: the degenerate one-child expression `(->)`
has no argument types and no return type, so it is **not** a function
type for the purposes of §8.3.1. `is_func((-> A B)) = True` for proper
arrow expressions.

`(->) ≠ ()`: structurally distinct (§3.4). The unit type has one
child (the arrow symbol); the unit atom has no children.

### 8.1c.5 Side-effect-producing operations

Every side-effect-only grounded op MUST declare its function type
with return type `(->)` and MUST return `Ok([UNIT_ATOM])` on
successful execution. The following table lists the canonical cases:

| Operation           | Declared signature                 | Success return |
|---------------------|------------------------------------|----------------|
| `add-atom`          | `(-> SpaceType Atom (->))`         | `[()]`         |
| `remove-atom`       | `(-> SpaceType Atom Bool)` *       | —              |
| `println!`          | `(-> %Undefined% (->))`            | `[()]`         |
| `trace!`            | `(-> Atom Atom (->))`              | `[()]`         |
| `set-random-seed`   | `(-> RandomGenerator Number (->))` | `[()]`         |
| `reset-random-generator` | `(-> RandomGenerator (->))`   | `[()]`         |

\* `remove-atom` returns a `Bool` (success flag), not unit; listed
for contrast.

**Note on the `reset-random-generator` signature discrepancy.** HE
0.2.10's signature for `reset-random-generator` currently uses
`UNIT_ATOM` where `UNIT_TYPE` is intended (§E.9.2 item C). The spec
requires `UNIT_TYPE`; HE's gap is tracked.

### 8.1c.6 Equality and identity

Structural equality (§3.4):

- `() = ()`.
- `(->) = (->)`.
- `(->) ≠ ()`.

The unit type is not a subtype of any other type nor a supertype of
any type other than itself; the subtype lattice around it is trivial
(SUB-DECL, §8.4, applies only if a user declares `(:< (->)
<super>)`). However, SUB-ATOM-META (§8.4) still classifies `()` as an
expression atom, so `(: () Atom)` type-checks liberally as a
meta-type assertion.

## 8.2 Judgments [N]

Five judgments constitute the type system.

### 8.2.1 Synthesize: `Σ ⊢ a ⇒ T`

"In space `Σ`, atom `a` synthesizes type `T`." This is a **relation**:
an atom may synthesize multiple types (when multiple `(: a T)` atoms
exist), or no types (when none exist).

### 8.2.2 Check: `Σ ⊢ a ⇐ T`

"In space `Σ`, atom `a` is checkable against type `T`." Implemented as
synthesize + subtype.

### 8.2.3 Subtype: `Σ ⊢ T₁ <: T₂`

"In space `Σ`, `T₁` is a subtype of `T₂`." Includes meta-type subsumption
(e.g., `Symbol <: Atom`) and %Undefined% as top.

### 8.2.4 Type match: `Σ ⊢ T₁ ≈ᵀ T₂ ⊣ θ`

"Types `T₁` and `T₂` match with bindings `θ`." Lifted from the atom
matching relation (§04.3) with special handling of `%Undefined%` and
meta-types.

### 8.2.5 Meta-type: `MT(a) = m`

Pure function, defined in §03.7. Returns one of `Symbol`, `Variable`,
`Expression`, `Grounded`.

## 8.3 Function types (arrow) [N]

A **function type** has the concrete form

```
(-> A₁ A₂ … Aₙ R)
```

where `A₁, …, Aₙ` are argument types and `R` is the return type. It is
an expression whose head is the symbol `->`. The arity of the function
(as a user-callable atom) is `n` (not `n+1`).

### 8.3.1 Arrow recognition predicate [N]

```
is_func(T) ⟺ T is an Expression atom with
             head = `->` AND |children(T)| ≥ 2
```

Equivalently: `T = (-> A₁ … Aₙ R)` with `n ≥ 0` and exactly
`n + 2` children total (the arrow head, `n` argument types, and
one return type).

**Normative lemma — minimum arity [N].** A well-formed arrow type
MUST have at least two children of the expression (the arrow symbol
`->` and the return type `R`). The degenerate form `(->)` (the arrow
symbol alone, exactly one child) is NOT an arrow type under
`is_func`; it is classified as the **unit type** (cf. `()` as the
unit atom). Implementations MUST reject `(->)` as an arrow type when
asked `is_func((->))`; returning `false` conforms to HE's
`lib/src/metta/types.rs:127-134`:

```rust
pub fn is_func(typ: &Atom) -> bool {
    match typ {
        Atom::Expression(expr) => {
            (expr.children().first() == Some(&ARROW_SYMBOL))
                && (expr.children().len() > 1)
        },
        _ => false,
    }
}
```

**Rationale.** The `is_func` predicate partitions type atoms into
"callable" and "non-callable" classes. A zero-element arrow would
be ambiguous (no return type), so it is explicitly excluded. The
one-element arrow `(->)` carries no type information and is
conventionally treated as the unit type for side-effecting
operations that have no meaningful result.

### 8.3.2 Arguments and return of an arrow type [N]

```
arg_types((-> A₁ … Aₙ R)) = (A₁, …, Aₙ)
ret_type((-> A₁ … Aₙ R)) = R
```

Undefined on non-arrow types.

## 8.4 Subtype `<:` [N]

Subtyping rules:

```
────────────────────  (SUB-REFL)
   Σ ⊢ T <: T

Σ ⊢ T₁ <: T₂    Σ ⊢ T₂ <: T₃
────────────────────────────  (SUB-TRANS)
      Σ ⊢ T₁ <: T₃

       T₁ ≠ %Undefined%
────────────────────────────  (SUB-UNDEF-TOP)
   Σ ⊢ T₁ <: %Undefined%

       T₂ ≠ %Undefined%
────────────────────────────  (SUB-UNDEF-BOT)
   Σ ⊢ %Undefined% <: T₂
   (follows from SUB-UNDEF-SYMM)

  MT(a) ∈ {Symbol, Variable, Expression, Grounded}
         no rule above applies
────────────────────────────────────────────────  (SUB-ATOM-META)
            Σ ⊢ a : Atom
(The meta-type Atom accepts any atom whose meta-type projection
 §03.7 is well-defined; i.e. Atom functions as the universal
 meta-type. This rule is a *type-check* rule (see §8.10.1), not a
 subtyping declaration: there is no transitive `T <: Atom` chain
 through (:<) declarations in HE.)

   (:< T₁ T₂) ∈ Σ
────────────────────────────  (SUB-DECL)
    Σ ⊢ T₁ <: T₂

   Σ ⊢ A₁' <: A₁  …  Σ ⊢ Aₙ' <: Aₙ   Σ ⊢ R <: R'
  ─────────────────────────────────────────────── (SUB-ARROW)
   Σ ⊢ (-> A₁ … Aₙ R) <: (-> A₁' … Aₙ' R')
```

**SUB-ATOM-META** is a **meta-type check**, matching HE's
`check_meta_type` (`lib/src/metta/types.rs:615`). It does NOT assert
that `Atom` is the least upper bound of all `T` under `<:`. In
particular, a user-declared `(:< UserType Atom)` is redundant (the
meta-check succeeds without it) but harmless.

**SUB-DECL** is the authoritative subtyping declaration: HE's
`query_super_types` (`types.rs:41–47`) explicitly queries `(:< X Y)`
atoms and computes their transitive closure via `add_super_types`
(`types.rs:49+`). An implementation that ignores `(:<)` declarations is
**non-conforming**.

**SUB-ARROW** conformance disposition [N]:

- **Kernel and Core profile**: SUB-ARROW is **optional**. Conforming
  implementations MAY use nominal `match_types` on each argument
  independently (as HE does), without recursive contravariant /
  covariant checking. HE's current behaviour is Kernel/Core-conforming.
- **Full profile**: SUB-ARROW is **required**. Full-profile
  implementations MUST check contravariant argument subtyping
  (`A₁' <: A₁`, …) and covariant return subtyping (`R <: R'`) for
  arrow-to-arrow subtyping judgments. HE does not currently implement
  this fully (see Appendix E.9); a Full-profile implementation must
  therefore extend HE's `match_reducted_types` with recursive arrow
  handling.
- **Mechanised proofs** that require SUB-ARROW may appeal to it as a
  conservative extension; its presence or absence does not change
  Kernel/Core conformance.

## 8.5 `%Undefined%` [N]

`%Undefined%` is a distinguished type with dual behaviour:

- **Top**: every `T <: %Undefined%` (by SUB-UNDEF-TOP).
- **Bottom** (in type-matching contexts): `%Undefined%` matches any type
  under `≈ᵀ`. This is what HE's `match_types` implements.
- **Default type**: an atom whose type cannot be synthesized has type
  `%Undefined%` by convention.

This dual role is intentional: an unknown type should not trigger a
type-error cascade; instead, it should permit flow-through. The price is
that `%Undefined%` is outside the standard Church subtyping lattice.

### 8.5.0 The `match_types` algorithm [N]

MeTTa has **two distinct type-matching code paths**, both observable
and both normative, which differ in their treatment of the type atom
`Atom`:

(a) **Atom-level matcher path: `match_reducted_types`** (reference:
    HE `lib/src/metta/types.rs:557-578`). Used internally by the
    type-synthesis machinery (`check_arg_types`, `query_super_types`)
    when matching one type term against another at the **atom-matching
    level** (§4). This path recognises only `%Undefined%` as a
    wildcard; `Atom` is matched structurally. See §8.5.0a.

(b) **Interpreter-level matcher path: `match_types`** (reference: HE
    `lib/src/metta/interpreter.rs:1053-1077`). Used by the top-level
    interpreter (§7) — specifically by `type_cast`,
    `check_argument_type`, and `check_if_function_type_is_applicable`
    — when comparing an expected type against a synthesized type.
    This path recognises **both** `%Undefined%` and `Atom` as
    wildcards. See §8.5.0b.

The split is intentional: type-synthesis queries operate on type
terms as data, where `Atom` is an ordinary symbol; the interpreter's
argument type-check is the user-facing dispatch mechanism, where
`Atom` has the additional role of "accepts any actual argument type".
Implementations MUST match both paths to bisimulate HE. Alternative
implementations MAY merge the paths iff they give every atom-matching
call site the interpreter-level `Atom`-wildcard behaviour; this does
not break observability but may reject fewer programs.

#### 8.5.0a `match_reducted_types` (atom-level) [N]

The atom-level type-matching relation `Σ ⊢ T₁ ≈ᵀ T₂ ⊣ θ` is
implemented by a two-phase procedure:

```
fn match_reducted_types(T₁: Atom, T₂: Atom) -> BindingsSet:
    let T₁' = replace_undefined_wildcard(T₁)
    let T₂' = replace_undefined_wildcard(T₂)
    return match_atoms(T₁', T₂')

where replace_undefined_wildcard(T) recursively replaces every
occurrence of the symbol atom `%Undefined%` in T with a distinguished
grounded "wildcard" atom W. W has the following properties:
  - W.type_() = %Undefined%  (self-identification)
  - W has a custom matcher (as_match().is_some())
  - W's custom_match(_, b) returns the singleton BindingsSet { empty }
    for every b, i.e., W matches anything without introducing bindings.
```

Implementations MAY use any mechanism that yields the same
observable `BindingsSet` on every input pair. In particular, the
"replace then match" structure is NOT normative — only the observable
result is. Here `Atom` is NOT a wildcard: it is matched structurally
like any other symbol. Its role as universal meta-type is enforced
at type-check time via SUB-ATOM-META (§8.4), not at type-match time.

**Rationale.** Embedding `%Undefined%` as a grounded wildcard —
rather than adding special-case rules to the atom-matching relation
— lets the atom-level `match_reducted_types` reuse the atom-matching
machinery of §4.3.1 without introducing type-specific judgments.

#### 8.5.0b `match_types` (interpreter-level) [N]

The interpreter-level type-matching relation `Σ ⊢ᴵ T₁ ≈ᵀ T₂ ⊣ θ` is a
strict superset of the atom-level relation. It succeeds unconditionally
when either operand is `%Undefined%` OR `Atom`:

```
fn match_types(T₁: Atom, T₂: Atom, θ: Bindings) -> BindingsSet:
    if T₁ = %Undefined% or T₂ = %Undefined% or T₁ = Atom or T₂ = Atom:
        return { θ }                            (singleton, caller's bindings)
    else:
        return match_reducted_types(T₁, T₂) ⊕ θ  (atom-level, merged)
```

This is the function called from `type_cast` (§7.3),
`check_argument_type` (§7.10), and
`check_if_function_type_is_applicable` (§7.9). It is why a function
declared `(: f (-> Atom Number))` accepts any argument regardless of
that argument's synthesized type — the argument-type check uses
`match_types`, which bypasses structural comparison when either side
is `Atom`.

**Observability.** Conformance tests `T05-typing/052-atom-as-wildcard`
exercise this behaviour directly: a function with an `Atom`-typed
argument must accept values of any synthesized type without producing
`BadArgType`.

### 8.5.1 Matching with `%Undefined%` [N]

Atom-level rules (both §8.5.0a and §8.5.0b paths):

```
────────────────────────────────  (TMATCH-UNDEF-LEFT)
 Σ ⊢ %Undefined% ≈ᵀ T ⊣ empty

────────────────────────────────  (TMATCH-UNDEF-RIGHT)
 Σ ⊢ T ≈ᵀ %Undefined% ⊣ empty
```

Interpreter-level-only rules (applicable only in §8.5.0b path):

```
────────────────────────────────  (TMATCH-ATOM-LEFT)
 Σ ⊢ᴵ Atom ≈ᵀ T ⊣ empty

────────────────────────────────  (TMATCH-ATOM-RIGHT)
 Σ ⊢ᴵ T ≈ᵀ Atom ⊣ empty
```

(The superscript `ᴵ` distinguishes the interpreter-level judgment from
the atom-level one.) TMATCH-ATOM-LEFT / TMATCH-ATOM-RIGHT do NOT apply
to the atom-level path: `Σ ⊢ Atom ≈ᵀ Number ⊣ θ` fails (structural
symbol mismatch) whereas `Σ ⊢ᴵ Atom ≈ᵀ Number ⊣ θ` succeeds with `θ`.

**Implementation note [I].** HE's `replace_undefined_types`
(`types.rs:569`) implements the `%Undefined%` wildcard for the
atom-level path (§8.5.0a). HE's interpreter-level `match_types`
(`interpreter.rs:1053-1077`) implements the additional `Atom`
wildcard for the interpreter path (§8.5.0b). An earlier draft of
this spec attempted to remove TMATCH-ATOM / TMATCH-ATOM-R rules
on the grounds that "HE does not implement them"; that draft was
incorrect (HE implements them on the interpreter path but not on the
atom-level path). The rules are reinstated here as TMATCH-ATOM-LEFT
and TMATCH-ATOM-RIGHT, scoped to the interpreter judgment. See
Appendix E.9.1 for the correction history.

## 8.6 Meta-types [N]

Meta-types form a distinguished vocabulary:

- `Atom` — meta-type of all atoms (the top of the meta-type lattice).
- `Symbol` — meta-type of symbol atoms.
- `Variable` — meta-type of variable atoms.
- `Expression` — meta-type of expression atoms.
- `Grounded` — meta-type of grounded atoms.

```
───────────────────────────────────────  (MTS-LAT-1)
  Σ ⊢ Symbol <: Atom,  Variable <: Atom,
       Expression <: Atom,  Grounded <: Atom
```

The meta-type of an atom is given by the meta-type projection
function `MT(·)` of §3.7.

### 8.6.1 Meta-types as argument types control evaluation [N]

When a function argument type is a meta-type, the argument is passed
**unevaluated**:

- If `Aᵢ = Atom`: the argument is passed in its source form, skipping
  evaluation of the argument.
- If `Aᵢ = Symbol` / `Variable` / `Expression` / `Grounded`: the argument
  is passed if its meta-type matches `Aᵢ`, skipping evaluation; otherwise
  a `BadArgType` error.

This gives the programmer a way to control evaluation order per
argument. It is the top-level (§07) interpreter's mechanism for
implementing lazy arguments; the kernel (§06) is always normal-order.

## 8.7 `get_atom_types` — type synthesis [N]

The synthesis judgment `Σ ⊢ a ⇒ T` is computed by the function
`get_atom_types(Σ, a) → [T]` (returning a list of type atoms). The
function is defined by cases on `a`:

### 8.7.1 Variable: no types

```
────────────────────────────────  (TSYN-VAR)
   get_atom_types(Σ, Variable(_)) = []
```

Variables do not have synthesized types; they are typed by context
(i.e. by the argument position they occupy).

### 8.7.2 Grounded: the grounded atom's declared type

```
g.type_() = T      T ≠ %Undefined%
────────────────────────────────────  (TSYN-GND)
  get_atom_types(Σ, Grounded(g)) = [make_variables_unique(T)]

  g.type_() = %Undefined%
────────────────────────────────────  (TSYN-GND-UNDEF)
  get_atom_types(Σ, Grounded(g)) = []
```

Variables inside a grounded atom's type (e.g., a parameterised type
`(List $t)`) are freshened to avoid collision with other types already
in scope.

**Type-variable freshness contract [N].** Each call to
`get_atom_types` that returns a type containing free variables MUST
freshen those variables via `make_variables_unique` (or an equivalent
mechanism). Within a single returned type expression, all
textually-equal free variables MUST receive the **same** fresh ID
(shared-ID preservation — §3.3 via `CachingMapper` or equivalent).
Across separate calls, fresh IDs are independent.

Example: if `g.type_() = (-> $t $t Bool)` (the type of a homogeneous
equality function), a single call to `get_atom_types` on `g` returns
`[(-> $t#k $t#k Bool)]` for a single fresh `k`. Two separate calls
return `[(-> $t#k₁ $t#k₁ Bool)]` and `[(-> $t#k₂ $t#k₂ Bool)]` with
`k₁ ≠ k₂`. An implementation that uses a fresh ID **per occurrence**
(rather than per returned type) violates this contract and is
non-conforming.

**Idempotence [N].** Calling `make_variables_unique` on a type that
has already been freshened (all free variables have ID > 0) is NOT
required to be a no-op; implementations MAY refresh again. Programs
MUST NOT rely on stability of specific ID values across freshening
calls; only the shared-ID-preservation structure is observable.

### 8.7.3 Symbol: query the space

```
types = query(Σ, (: a T))   with T free
──────────────────────────────────────  (TSYN-SYM)
  get_atom_types(Σ, Symbol(s)) = [t.resolve(T) | t ∈ types]
```

Any type declarations for `s` in `Σ` contribute synthesized types. If
no `(: s T)` declarations exist, the synthesized type list is empty.

### 8.7.4 Expression — two cases [N]

An expression has two possible typing interpretations, which are tried
in parallel and their results unioned.

#### Tuple-typing

Each child's synthesized types are collected independently, and the
expression is typed as the tuple of those types:

```
 for each i. get_atom_types(Σ, children[i]) = Tsᵢ
 types = ⟦ (t₁ … tₙ) | tᵢ ∈ Tsᵢ ⟧
──────────────────────────────────────  (TSYN-EXPR-TUPLE)
   get_atom_types(Σ, Expression(c₁ … cₙ)) ⊇ types
```

#### Function application

The head is looked up; if it has function types, check each argument
against its expected type, producing the return type on success:

```
get_atom_types(Σ, head) = Ts_head
for each T_f ∈ Ts_head with is_func(T_f):
  expected_args = arg_types(T_f)
  if len(expected_args) = n-1:
    for each arg i: check_argument_type(children[i], expected_args[i-1], Σ)
    if all succeed: add ret_type(T_f) to result types
────────────────────────────────────── (TSYN-EXPR-APP)
   get_atom_types(Σ, Expression((head c₁ … cₙ))) ⊇ {application result types}
```

### 8.7.5 Combined [N]

```
get_atom_types(Σ, a) = (tuple types) ∪ (application types) for expressions
```

Both interpretations contribute. A specific test can then check whether
*any* synthesized type matches an expected type.

### 8.7.6 Multi-alternative type synthesis [N, tightened in spec-3.0]

When `get_atom_types` returns `N > 1` type candidates for an atom
(whether from multiple `(: a T)` declarations, multiple function-type
alternatives, or combined tuple + application typings), type-check
and type-synthesis of containing expressions MUST **enumerate all
combinations** of candidate types in the **normative order** specified
in §8.7.6a:

- **Function application**: For `(head arg₁ … argₙ)`, if `head` has
  candidate types `H₁, …, Hₘ` and each `argᵢ` has candidate types
  `Aᵢ₁, …, Aᵢₖᵢ`, the resulting expression's candidate types are
  the union over every combination (`H_j, A_{1,k_1}, …, A_{n,k_n}`)
  such that the combination type-checks.
- **Tuple typing**: For `(c₁ … cₙ)` without a function-type head,
  the candidate types of the expression are the product space
  `{(t₁ … tₙ) | tᵢ ∈ candidate_types(cᵢ)}`.
- **Error preference**: Errors from failing combinations are
  **suppressed** if at least one combination succeeds. Errors are
  surfaced only when NO combination of candidate types results in
  a successful type-check (HE `interpret_expression`'s
  error-preferring resolution, §07.5.3).
- **Result collection**: The final synthesized type list contains
  every successful combination's result type. Duplicate results
  (structurally equal) are NOT required to be deduplicated; the
  multi-set contract of §4.5.3 applies.

**Source reference [I].** HE's `check_arg_types_internal` in
`lib/src/metta/types.rs:65-112` performs this enumeration
recursively across argument positions.

### 8.7.6a Enumeration order [N, spec-3.0]

The enumeration of combinations is **left-to-right over alternatives,
depth-first over sub-terms**, matching HE's `get_atom_types` traversal:

1. **Outer iteration**: alternatives `H_j` of the head are tried in
   the order returned by `get_atom_types(Σ, head)` (insertion order
   per §05.10).
2. **Inner iteration**: for each `H_j`, the argument candidates are
   enumerated as `(A_{1,1}, …, A_{1,k_1}) × (A_{2,1}, …, A_{2,k_2}) × …`
   in lexicographic order (depth-first), where each factor's elements
   are themselves enumerated in `get_atom_types`-returned order.
3. **Sub-term recursion**: for each combination, the recursive
   type-synthesis of `argᵢ` is performed before the next argument is
   enumerated (depth-first over sub-terms).

### 8.7.6b Observable enumeration order [N, spec-3.0]

The enumeration order is normative **only insofar as it affects the
observable error stream**. Implementations MAY use parallel
synthesis (e.g., concurrent type-checking of independent argument
positions) iff:

- The final BindingsSet (multi-set of successful synthesized types)
  is identical to the sequential enumeration's output, modulo §4.5.3
  multi-set order; AND
- Intermediate observable errors from failed branches are
  **suppressed** until the entire synthesis completes — only errors
  surfaced via §8.7.6's error-preference rule (no successful
  combination) are observable.

Implementations satisfying these conditions are conformant.

**Bisimilarity implication [N, spec-3.0].** Spec-2.x left the
enumeration order implementation-defined, which permitted observable
divergence in error streams (e.g., one implementation emitting `BadType`
errors for branches that another implementation pruned earlier).
Spec-3.0 closes this gap: either implementations match HE's order, or
they suppress intermediate errors per §8.7.6b. HE 0.2.10 satisfies the
former (sequential left-to-right enumeration).

## 8.8 Error types [N]

### 8.8.1 The `Error` meta-atom

`(Error a msg)` or `(Error a code msg)` expressions have type
`ErrorType` (a reserved type atom). When an atom is an `Error`
expression, it is excluded from most type-checking considerations
(top-level interpreters propagate `Error` atoms unchanged — see §07.4).

### 8.8.2 Error codes as types

The error codes `BadType`, `BadArgType`, `IncorrectNumberOfArguments`,
`StackOverflow`, `NoReturn` are ordinary symbol atoms. Their use in
error expressions is by convention; they have no special typing beyond
being symbols.

## 8.9 Parametric and dependent types [N]

Type atoms may contain variables. These are **type variables**; they
are unified at type-matching time:

```
(: = (-> $t $t Prop))
(: f (-> Number Bool))
(: g (-> Number Bool))
```

Here `$t` is a type variable. The expression `(= f g)` type-checks
because both `f` and `g` have type `(-> Number Bool)`, which can be
unified with `(-> $t $t Prop)` under `$t := (-> Number Bool)`.

**Dependent types** arise when a type atom contains a non-type value:

```
(: Vec (-> $t Number Type))
(: v (Vec Int 3))
(: cons (-> $t (Vec $t $n) (Vec $t (+ $n 1))))
```

The type `(Vec $t $n)` is dependent: its arguments are ordinary values.
The type system handles this via atom matching (§4.3) during
`match_types`; no special dependent-type algorithm is required beyond
the generic matching.

## 8.10 Type checking algorithm [N]

### 8.10.1 `check_type(Σ, a, T) : Bool`

```
if T = %Undefined%:  true
elif T = Atom:       true
elif T = MT(a):      true  (e.g., T=Symbol ∧ a is a symbol atom)
else:
  types = get_atom_types(Σ, a)
  if types = []:  true  (cannot prove, don't reject — %Undefined% default)
  else:
    any(match_types(Σ, t, T) ≠ [] for t in types)
```

This is a "principled liberal" type-check: missing type declarations
do NOT cause failure.

### 8.10.2 `validate_atom(Σ, a) : Bool`

Validates that NO synthesized type for `a` (at any depth) is an
error type. Equivalently: `validate_atom(Σ, a)` iff
`get_atom_types_internal(Σ, a).iter().all(AtomType::is_valid)`.

This is a **universal** check, not existential: if even one
type-synthesis alternative yields an error-typed result, the atom
is rejected. For example, `(+ 5 "hello")` with
`(: + (-> Number Number Number))` synthesizes the error type
`(Error … (BadArgType 2 Number String))`, so `validate_atom` returns
`False` even though the tuple-typing alternative (interpreting the
same expression as a 3-element tuple) might succeed.

**Historical note [I].** An earlier spec draft described this check
as existential ("at least one well-typed interpretation"). That
reading was incorrect; HE's implementation (`types.rs:637-639`) is
universal. Programs using `pragma! type-check auto` observe the
universal rule.

## 8.11 Type errors [N]

| Error code                   | Message template                                 | When produced                                                                    |
|------------------------------|--------------------------------------------------|----------------------------------------------------------------------------------|
| `BadType`                    | `(Error a (BadType T_expected T_actual))`        | `check_type(Σ, a, T_expected)` fails with `T_actual` a specific synthesized type |
| `BadArgType`                 | `(Error a (BadArgType idx T_expected T_actual))` | Argument at position `idx` doesn't match expected type                           |
| `IncorrectNumberOfArguments` | `(Error a IncorrectNumberOfArguments)`           | Applied function has wrong arity                                                 |

Errors are produced by the top-level interpreter (§07), not by the kernel.

## 8.12 Type declarations [N]

Users add type declarations via top-level directives of shape
`(: a T)`. When parsed at the top level, this directive causes the atom
`(: a T)` to be added to the current module's space (§10.3).

Multiple declarations of the same atom are additive (each contributes a
synthesized type alternative).

## 8.13 `get-type` vs `get-metatype` [N]

Two stdlib ops expose typing information at runtime (§12.10):

- `(get-type a)` → the synthesized type(s) of `a` in the current space
  (as a non-deterministic result). Queries the space.
- `(get-metatype a)` → `Symbol` / `Variable` / `Expression` / `Grounded`,
  the meta-type of `a`. Deterministic, no space query.

## 8.14 Evaluation interactions [N]

The kernel (§06) does not consult types. The top-level interpreter
`metta()` (§07) does:

- On each call, the expected return type is propagated as the `T`
  argument to `metta`.
- Arguments are either evaluated (default) or passed unevaluated
  (when their declared argument type is a meta-type).
- Errors (`BadType`, `BadArgType`, `IncorrectNumberOfArguments`) are
  produced at the top-level interpreter level, not in the kernel.

Consequently, well-typed programs and ill-typed programs execute under
the same kernel transitions; ill-typing introduces `Error` atoms that
propagate as data.

### 8.14.1 Auto-typing via `(pragma! type-check auto)` [N]

Unless the runner has the pragma `type-check = auto` set (§9.8),
**ill-typed expressions execute without producing type errors**: they
simply reduce as data (or fail to reduce, per the kernel's equation-
matching). The type system is advisory.

With `(pragma! type-check auto)` set:

- When the top-level interpreter is about to dispatch an
  `(eval …)`-like call, it first runs `validate_atom` (§8.10.2) on
  the call expression.
- If validation fails, the interpreter emits an appropriate `Error`
  atom (§8.11) **in place of** the normal reduction and halts that
  branch.
- `validate_atom` failures that correspond to `%Undefined%`
  types (no synthesized type) are treated as success (liberal
  default).

This is the mechanism exercised by HE's test suite in
`python/tests/scripts/d5_auto_types.metta`.

Implementations that do not support the `type-check auto` pragma are
non-conforming for Full profile; Kernel profile does not require it.

### 8.14.2 Bottom type [N]

MeTTa has **no distinct bottom type** in the type lattice. The
`Empty` atom is a **result-level** marker (see §06.2 and §06.3.5)
signalling "drop this branch"; it is not a type and does not
inhabit a "bottom" position in `<:`. When code needs a "no possible
value" marker at the type level, the idiom is to leave the function
return type as `%Undefined%` (which is both top and wildcard) or
declare an uninhabited user type with no data constructors.

## 8.15 Source reference [I]

- `lib/src/metta/types.rs`:
  - `get_atom_types` lines 327–410.
  - `check_type` lines 602+.
  - `validate_atom` line 637+.
  - `match_reducted_types` line 563+.
  - `match_types` (delegating to match_atoms) line 313 of `docs/metta.md`.
- `lib/src/metta/mod.rs`:
  - Meta-type constants lines 13–19.
  - Type-system constants lines 21–31.

## 8.16 Conformance tests [N]

`conformance/T05-typing/`:

- 001-008: meta-type projection.
- 009-015: type declarations and synthesis.
- 016-025: function types and application.
- 026-030: `%Undefined%` behaviour.
- 031-040: parametric and dependent types.
- 041-045: type errors (`BadType`, `BadArgType`,
  `IncorrectNumberOfArguments`).
