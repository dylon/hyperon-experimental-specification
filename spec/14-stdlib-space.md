# §14 — Standard Library: Space Operations

Stdlib operations for manipulating atomspaces.

## 14.1 `new-space`

**Signature.** `(-> SpaceType)`
**Arity.** 0
**Semantics.** Creates a fresh, empty GroundingSpace (or equivalent)
and returns a grounded atom wrapping it.
**Errors.** None (implementation-dependent allocation errors).
**Example [N].**
```
!(bind! &my-space (new-space))
```
**Source reference.** `lib/src/metta/runner/stdlib/space.rs`, `NewSpaceOp`.

## 14.2 `add-atom`, `remove-atom`

### `add-atom`

**Signature.** `(-> SpaceType Atom (->))`
**Arity.** 2
**Meta-type classification.** Stateful.
**Evaluation order.** Normal on the second argument (`Atom` meta-type).
**Semantics.** Adds `atom` to `space`. Returns unit `()`. Multiple
adds of the same atom are distinct (default space allows duplicates).
**Non-determinism.** Deterministic.
**Side effects.** Mutates the space.
**Errors.** If the first argument is not a `SpaceType` atom:
`(Error (add-atom …) IncorrectArgument)` → `NotReducible`.
**Example [N].**
```
!(add-atom &my-space (foo 1 2))
```
**Conformance tests.** `T06-stdlib/space-add-atom-*.metta`.
**Source reference.** `AddAtomOp`.

### `remove-atom`

**Signature.** `(-> SpaceType Atom (->))`
**Arity.** 2
**Meta-type classification.** Stateful.
**Semantics.** Removes one occurrence of `atom` from `space`. Returns
unit. If the atom does not exist in the space, no change is made and
unit is still returned (no error).
**Side effects.** Mutates the space (when a matching atom exists).
**Errors.** As for `add-atom`.
**Conformance tests.** `T06-stdlib/space-remove-atom-*.metta`.
**Source reference.** `RemoveAtomOp`.

## 14.3 `match`

**Signature.** `(-> SpaceType Atom Atom %Undefined%)`
**Arity.** 3
**Meta-type classification.** Non-deterministic.
**Evaluation order.** Normal on pattern and template (meta-type
`Atom`); applicative on space.
**Semantics.** Query `space` for atoms matching `pattern`. For each
matching binding, substitute into `template` and produce one result.
Non-deterministic: multiple matching atoms produce multiple results.
**Non-determinism.** Yes — one result per unique binding produced by
the space's `query`.
**Side effects.** None (read-only space access).
**Errors.** If the first argument is not a `SpaceType` atom:
`(Error (match …) IncorrectArgument)` → `NotReducible`. Empty result
set produces an empty non-deterministic result (no alternatives).
**Example [N].**
```
(add-atom &s (= (foo 1) a))
(add-atom &s (= (foo 2) b))
!(match &s (= (foo $x) $y) ($x $y))  ; ⇒ (1 a), (2 b)
```
**Conformance tests.** `T06-stdlib/space-match-*.metta`.
**Source reference.** `MatchOp`.

## 14.4 `get-atoms`

**Signature.** `(-> SpaceType Atom)`
**Arity.** 1
**Meta-type classification.** Stateful-read.
**Evaluation order.** Applicative.
**Semantics.** Returns an expression containing all atoms currently
in `space`. The declared return type is the meta-type `Atom` (not
`Expression`); the returned value is always an Expression atom in
practice, but the declared signature uses `Atom` to suppress the
type-check short-circuit that a declared `Expression` return would
trigger (see §7.2 clause P2 / §7.4 return-type handling). Programs
that pattern-match on the declared signature MUST use `Atom`.
**Non-determinism.** The result is a single expression per call (not
non-deterministic), but its **child order** is implementation-defined.
Conformance tests comparing `get-atoms` output MUST sort or otherwise
normalise the expression first. `(size-atom (get-atoms S))` is a
reliable, order-insensitive cardinality test.
**Side effects.** None.
**Errors.** If the argument is not a space:
`(Error (get-atoms …) IncorrectArgument)` → `NotReducible`. If the
underlying space does not implement `visit` (e.g., a DistributedSpace
that cannot enumerate): `ExecError::Runtime("Unsupported Operation.
Can't traverse atoms in this space")` — a 3-element Error with Str
message.
**Example [N].**
```
!(get-atoms &my-space)   ; ⇒ expression of all atoms
```
**Conformance tests.** `T06-stdlib/space-get-atoms-*.metta`.
**Source reference.** `GetAtomsOp` — `lib/src/metta/runner/stdlib/space.rs:131`.

## 14.5 `add-reduct`, `add-reducts`, `add-atoms`

### `add-reduct`

**Signature.** `(-> SpaceType %Undefined% (->))`
**Arity.** 2
**Meta-type classification.** Stateful.
**Evaluation order.** Applicative on `$atom` (type `%Undefined%`).
**Kernel elaboration.**
```
(: add-reduct (-> SpaceType %Undefined% (->)))
(= (add-reduct $dst $atom) (add-atom $dst $atom))
```
**Semantics.** Evaluates `$atom` (via the `%Undefined%` argument type)
and adds the evaluated result to `$dst`. The suffix-less name
`add-reduct` contrasts with the plural `add-reducts` (which adds each
child of an evaluated tuple) and with `add-atom` (which adds
unevaluated).
**Non-determinism.** If `$atom` evaluates non-deterministically to
multiple results, each is added separately (via `add-atom` non-
determinism).
**Side effects.** Mutates `$dst`.
**Errors.** Same as `add-atom` (type error if `$dst` is not a space).
**Source reference.** `stdlib.metta` lines 561–568.

### `add-reducts`

**Signature.** `(-> SpaceType %Undefined% (->))`
**Arity.** 2
**Kernel elaboration.**
```
(= (add-reducts $space $tuple)
    (foldl-atom $tuple () $a $b (add-atom $space $b)))
```
**Semantics.** Evaluates `$tuple` (normally to an Expression) and
adds each child to `$space` via `add-atom` (so the children
themselves are NOT re-evaluated — only the tuple is).
**Source reference.** `stdlib.metta` lines 665–673.

### `add-atoms`

**Signature.** `(-> SpaceType Expression (->))`
**Arity.** 2
**Meta-type classification.** Stateful.
**Evaluation order.** Normal — the `Expression` meta-type second
argument is passed unevaluated.
**Kernel elaboration.**
```
(: add-atoms (-> SpaceType Expression (->)))
(= (add-atoms $space $tuple)
    (foldl-atom $tuple () $a $b (add-atom $space $b)))
```
**Semantics.** Adds each child of the (unevaluated) expression to
`$space` verbatim. Complements `add-atom` (single) and `add-reducts`
(reduced).
**Source reference.** `stdlib.metta` lines 675–683.

### `new-state`

**Signature.** `(-> $t (StateMonad $t))`
**Arity.** 1. Param: the initial wrapped value.
**Meta-type classification.** Stateful (allocates a fresh StateAtom).
**Evaluation order.** Applicative on the argument.
**Kernel elaboration.**
```
(: new-state (-> $t (StateMonad $t)))
(= (new-state $x)
   (chain (context-space) $space
     (let $t (collapse (get-type-space $space $x))
       (_new-state $x $t))))
```
**Semantics.** Wraps `$x` in a fresh state atom whose declared type
is `(StateMonad $type-of-x)`. The type is derived by `get-type-space`
in the current context space.
**Non-determinism.** Deterministic in `$x`; however `get-type-space`
may synthesise multiple types, each yielding a separate state atom.
**Source reference.** `stdlib.metta` lines 1026–1035.

### `change-state!`

**Signature.** `(-> (StateMonad $t) $t (StateMonad $t))`
**Arity.** 2. Params: state atom, new wrapped value.
**Meta-type classification.** Stateful (mutates the wrapped state).
**Semantics.** Replaces the wrapped atom inside the state-monad
grounded atom with the second argument. The second argument's type
must match the state monad's type parameter; otherwise produces
`(Error (change-state! <state> <new>) (BadArgType 2 <expected> <actual>))`.
**Side effects.** Mutates the state atom's interior cell.
**Source reference.** `lib/src/metta/runner/stdlib/space.rs`,
`ChangeStateOp` (lines 99–131).

### `get-state`

**Signature.** `(-> (StateMonad $t) $t)`
**Arity.** 1
**Meta-type classification.** Pure (reads but does not mutate).
**Semantics.** Returns the wrapped atom inside a state-monad grounded
atom. Type-parameter `$t` is inferred from the monad argument.
**Source reference.** `lib/src/metta/runner/stdlib/space.rs`,
`GetStateOp` (lines 75–97).

### `_new-state`

**Signature.** `(-> $t Expression (StateMonad $t))`
**Arity.** 2. Params: wrapped value, list of permitted types.
**Meta-type classification.** Stateful (allocates).
**Semantics.** Internal helper used by `new-state`. The second
argument is a list of types (produced by `(collapse (get-type-space
…))`); the wrapper is constructed with that type metadata.
**Source reference.** `lib/src/metta/runner/stdlib/space.rs` (lines
60–72) and registration at lines 213–216.

### `StateMonad` type [N]

`StateMonad` is a parametric type constructor of kind `(-> Type Type)`.
For any type `T`, `(StateMonad T)` is the type of a mutable cell
wrapping an atom of type `T`. `new-state`, `change-state!`, and
`get-state` are the canonical introducer, mutator, and eliminator.

The runtime representation is a grounded atom backed by a
`RefCell<StateAtom>` in HE. Multiple `change-state!` calls on the same
state atom mutate it in place; it is NOT a persistent data structure.

### Concurrency [N]

Under sub-profile MT-Shared, `change-state!` and `get-state` are
atomic per §21.5 (rules S-WRITE, S-RMW, S-TYPE-IMMUT). Programs
requiring atomic read-modify-write MUST use `compare-and-swap-state!`
(§21.13.4). Under sub-profile ST these rules are vacuous.

## 14.6 `&self` [N]

A distinguished grounded atom denoting the current module's primary
space.

**Type annotation.** `(: &self SpaceType)` is implicitly in scope in
every module (registered by the tokenizer's default entry). Programs
may reference `&self` wherever a `SpaceType`-typed atom is expected.

**Evaluation.** `&self` is an atom, not an operation: it evaluates to
itself (a grounded atom wrapping the current module's space).

**Context dependence.** The referent depends on the *parsing* module
— each module's tokenizer binds `&self` to that module's space.
Cross-module space references require `(mod-space! modname)`
(§9.14).

**Source reference.** Default tokenizer entry registered in
`lib/src/metta/runner/modules/mod.rs` during `MettaMod::new*`.

## 14.7 Conjunctive queries [N]

When a pattern passed to `match` (or raw `query`) has head `,` (comma)
and arity ≥ 1, it is treated as a conjunctive query: each sub-pattern
is matched in turn with accumulated bindings. See §05.3.2.

## 14.8 Conformance tests [N]

`conformance/T06-stdlib/space-*.metta`.
