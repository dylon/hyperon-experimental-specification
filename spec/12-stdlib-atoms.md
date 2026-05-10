# §12 — Standard Library: Atom Manipulation

Stdlib operations for constructing, deconstructing, inspecting, and
transforming atoms.

## 12.1 Overview [N]

Atom manipulation ops operate on the abstract atom algebra of §03. They
are the programmer-level interface to expression structure, distinct
from kernel's `cons-atom`/`decons-atom` (§06.8, §06.9) which operate
without the overhead of the top-level interpreter.

## 12.2 Head/tail: `car-atom`, `cdr-atom`

### `car-atom`

**Signature.** `(-> Expression %Undefined%)`
**Arity.** 1
**Kernel elaboration.**
```
(= (car-atom $atom)
  (chain (decons-atom $atom) $ht (unify ($head $_) $ht
    $head
    (Error (car-atom $atom) "car-atom expects a non-empty expression as an argument") )))
```
**Semantics.** Returns the first child of a non-empty expression.
**Errors.** `(Error (car-atom …) "car-atom expects a non-empty expression as an argument")` on empty input.
**Example [N].** `!(car-atom (a b c))` → `a`. `!(car-atom ())` → Error.
**Source reference.** `stdlib.metta` lines 570–579.

### `cdr-atom`

**Signature.** `(-> Expression Expression)`
**Arity.** 1
**Kernel elaboration.**
```
(= (cdr-atom $atom)
  (chain (decons-atom $atom) $ht (unify ($_ $tail) $ht
    $tail
    (Error (cdr-atom $atom) "cdr-atom expects a non-empty expression as an argument") )))
```
**Semantics.** Returns the tail (all children except the first) of a
non-empty expression.
**Errors.** As above on empty input.
**Example [N].** `!(cdr-atom (a b c))` → `(b c)`. `!(cdr-atom (a))` → `()`.
**Source reference.** `stdlib.metta` lines 581–590.

## 12.3 Construct/deconstruct: `cons-atom`, `decons-atom`

These are duplicates of kernel ops (§06.8, §06.9) exposed as stdlib.
Their semantics are identical to the kernel versions.

## 12.4 Size and index: `size-atom`, `index-atom`

### `size-atom`

**Signature.** Grounded: `(-> Expression Number)`
**Arity.** 1
**Semantics.** Returns the number of children in the expression.
**Example [N].** `!(size-atom (a b c))` → `3`. `!(size-atom ())` → `0`.
**Errors.** `(Error (size-atom x) …)` if `x` is not an expression.
**Source reference.** `lib/src/metta/runner/stdlib/atom.rs`, `SizeAtomOp`.

### `index-atom`

**Signature.** Grounded: `(-> Expression Number Atom)`
**Arity.** 2
**Semantics.** Returns the child atom at the given index (0-based).
**Edge cases.**
- Non-negative indices `i` with `i >= len`: returns
  `(Error (index-atom E i) "Index is out of bounds")`.
- **Negative indices are treated as out-of-bounds**, not wrapped. HE
  casts the `Number::Integer` to `usize` via `as usize`, which for a
  negative `i64` yields an extremely large `usize` that fails the
  bounds check. The observable result is
  `(Error (index-atom E i) "Index is out of bounds")` for any
  negative `i`. See T1.6 in the spec-2.2 changelog for the prior
  (incorrect) wrap-around description.
**Example [N].**
```
!(index-atom (a b c) 1)    ; ⇒ b
!(index-atom (a b c) -1)   ; ⇒ Error (out of bounds)
!(index-atom (a b c) 5)    ; ⇒ Error (out of bounds)
```
**Conformance tests.** `T06-stdlib/114-index-atom-negative`.
**Source reference.** `lib/src/metta/runner/stdlib/atom.rs`, `IndexAtomOp`.

## 12.5 Set-like operations: `unique-atom`, `union-atom`, `intersection-atom`, `subtraction-atom`

All four take one or two expressions and treat them as multi-sets of
child atoms.

### `unique-atom`

**Signature.** Grounded: `(-> Expression Expression)`
**Arity.** 1
**Semantics.** Returns an expression with duplicates removed.
Uniqueness is by structural equality (`eq`, not α-equivalence).
**Example [N].** `!(unique-atom (a b c d d))` → `(a b c d)`.
**Source reference.** `lib/src/metta/runner/stdlib/atom.rs`, `UniqueAtomOp`.

### `union-atom`

**Signature.** Grounded: `(-> Expression Expression Expression)`
**Arity.** 2
**Semantics.** Concatenates the two expressions (multi-set union with
**preserved multiplicity** — duplicates sum). Operationally this is
a simple `lhs.extend(rhs)` at the children level; no de-duplication
occurs. Callers wanting set-union semantics should compose with
`unique-atom`: `(unique-atom (union-atom X Y))`.
**Example [N].** `!(union-atom (a b b c) (b c c d))` → `(a b b c b c c d)`
(multiplicity of `b` is 2+1=3; of `c` is 1+2=3).
**Source reference.** `lib/src/metta/runner/stdlib/atom.rs`, `UnionAtomOp`.

### `intersection-atom`

**Signature.** Grounded: `(-> Expression Expression Expression)`
**Arity.** 2
**Semantics.** Multi-set intersection: each element appears min(count
in expr1, count in expr2) times in the result.
**Example [N].** `!(intersection-atom (a b c c) (b c c c d))` → `(b c c)`.
**Source reference.** `lib/src/metta/runner/stdlib/atom.rs`, `IntersectionAtomOp`.

### `subtraction-atom`

**Signature.** Grounded: `(-> Expression Expression Expression)`
**Arity.** 2
**Semantics.** Multi-set difference: each element appears max(0, count
in expr1 − count in expr2) times in the result.
**Example [N].** `!(subtraction-atom (a b b c) (b c c d))` → `(a b)`.
**Source reference.** `lib/src/metta/runner/stdlib/atom.rs`, `SubtractionAtomOp`.

## 12.6 Higher-order: `map-atom`, `filter-atom`

### `map-atom`

**Signature.** `(-> Expression Variable Atom Expression)`
**Arity.** 3. Params: list, variable, template.
**Kernel elaboration.** See `stdlib.metta` lines 467–483. In brief:
recursively iterate the list, substituting each element for the
variable in the template, and `eval` the result.
**Semantics.** Apply `(eval template[x := aᵢ])` to each element of
the input list.
**Example [N].** `!(map-atom (1 2 3 4) $v (eval (+ $v 1)))` → `(2 3 4 5)`.
**Source reference.** `stdlib.metta` lines 467–483.

### `filter-atom`

**Signature.** `(-> Expression Variable Atom Expression)`
**Arity.** 3. Params: list, variable, predicate.
**Kernel elaboration.** See `stdlib.metta` lines 447–465.
**Semantics.** Keep each element `aᵢ` for which the predicate evaluated
with `x := aᵢ` returns `True`.
**Example [N].** `!(filter-atom (1 2 3 4) $v (eval (> $v 2)))` → `(3 4)`.
**Source reference.** `stdlib.metta` lines 447–465.

## 12.7 Fold: `foldl-atom`

### `foldl-atom`

**Signature.** `(-> Expression Atom Variable Variable Atom %Undefined%)`
**Arity.** 5. Params: list, init, var-acc, var-elem, op.
**Kernel elaboration.**
```
(= (foldl-atom $list $init $a $b $op)
  (function
    (chain (context-space) $space
      (eval (_minimal-foldl-atom $list $init $a $b $op $space)))))
```
where `_minimal-foldl-atom` is a grounded op (see source).
**Semantics.** Left fold: `op(op(op(init, l₀), l₁), …)`.
**Example [N].**
```
!(foldl-atom (1 2 3 4) 0 $a $b (+ $a $b))   ; ⇒ 10
```
**Source reference.** `stdlib.metta` lines 485–498 and grounded
`_minimal-foldl-atom` in `core.rs`.

## 12.8 Min and max: `min-atom`, `max-atom`

### `min-atom`

**Signature.** Grounded: `(-> %Undefined% Number)`
**Arity.** 1
**Semantics.** Returns the smallest number in the expression. All
children MUST be numbers; else Error. The declared signature uses
`%Undefined%` (not `Expression`) — `min-atom` is dispatched
internally; consult `atom.rs:175` for the exact registration.
**Return-variant note [N].** The result is always a `Number::Float`
because HE uses `f64::min`/`f64::max` internally
(`atom.rs` `MinAtomOp::execute`). Cross-variant equality (§18.6.1)
means `(== (min-atom (1 2)) 1)` still returns `True`, but
`(get-metatype (min-atom (1 2)))` returns `Grounded` with a Float
value rather than Integer. Programs that pattern-match on the
Integer/Float variant via Display or `get-metatype` will observe the
widening.
**Errors.** `(Error (min-atom expr) "Only numbers are allowed in
expression: <expr>")` when any child is non-numeric;
`(Error (min-atom ()) "Empty expression")` on empty input.
**Example [N].** `!(min-atom (3 1 4 1 5))` → `1` (rendered as
`1` via Display; internally a Float).
**Source reference.** `lib/src/metta/runner/stdlib/atom.rs`, `MinAtomOp`.

### `max-atom`

**Signature.** Grounded: `(-> %Undefined% Number)`
**Arity.** 1
**Semantics.** Returns the largest number. Same return-variant
widening to Float as `min-atom`.
**Errors.** As for `min-atom`.
**Example [N].** `!(max-atom (3 1 4 1 5))` → `5` (Float internally).
**Source reference.** `MaxAtomOp`.

## 12.9 Substitution: `atom-subst`

### `atom-subst`

**Signature.** `(-> Atom Variable Atom Atom)`
**Arity.** 3. Params: value, variable, template.
**Kernel elaboration.**
```
(= (atom-subst $atom $var $templ)
  (function (chain (eval (noeval $atom)) $var (return $templ))) )
```
**Semantics.** Substitutes `value` for `var` in `templ` using the
kernel `chain` mechanism.
**Example [N].** `!(atom-subst 5 $x (+ $x 1))` → `(+ 5 1)`.
**Source reference.** `stdlib.metta` lines 273–282.

## 12.9a Helper: `first-from-pair`

### `first-from-pair`

**Signature.** `(-> Expression Atom)`
**Arity.** 1. Param: a two-element expression (a "pair").
**Meta-type classification.** Pure, partial on malformed input.
**Evaluation order.** The argument's declared type is `Expression`
(meta-type) ⇒ passed unevaluated.
**Kernel elaboration.**
```
(= (first-from-pair $pair)
  (function
    (unify $pair ($first $second)
      (return $first)
      (return (Error (first-from-pair $pair) "incorrect pair format")))))
```
**Semantics.** Given a pair `($first $second)`, returns `$first`. On any
other shape (arity ≠ 2), returns an `Error` atom.
**Non-determinism.** Deterministic (the internal `unify` on a fixed
two-element pattern produces at most one binding).
**Side effects.** None.
**Errors.** `(Error (first-from-pair …) "incorrect pair format")` on
non-pair input.
**Example [N].**
```
!(first-from-pair (a b))    ; ⇒ a
!(first-from-pair (a b c))  ; ⇒ (Error … "incorrect pair format")
```
**Conformance tests.** `T06-stdlib/first-from-pair-*.metta`.
**Source reference.** `stdlib.metta` lines 424–433.

## 12.10 Type queries: `get-type`, `get-metatype`, `get-type-space`

### `get-type`

**Signature.** `(-> Atom %Undefined%)`
**Arity.** 1.
**Variants.** The arity-1 `get-type` consults the **context space**
(the space passed via the `RunContext` when the op is instantiated);
the arity-2 `get-type-space` (§12.10 below) accepts an explicit space
argument.
**Meta-type classification.** Pure (reads the space, no mutation).
**Evaluation order.** Applicative on the argument.
**Semantics.** Returns the synthesized valid types of the atom in the
context space, per §8.7. Non-deterministic if multiple valid types
are synthesized.
**Non-determinism.** Yes — one alternative per valid synthesized
type. When every synthesized type is an error type (e.g. the atom
is ill-typed and `get_atom_types` returns only `AtomType::error(…)`
entries), `get-type` returns the **symbol `Empty`** (§6.2) —
signalling "no valid type available". When the atom has no type
declarations at all, `get_atom_types` returns `[%Undefined%]` and
`get-type` returns `%Undefined%` (per §8.7).
**Errors.** None directly; the returned `Empty` is the "no valid
type" signal, not an error. (Earlier drafts specified `()` for
this case; this was an oversight — HE returns `EMPTY_SYMBOL`.)
**Example [N].**
```
; Suppose space contains (: foo Bar)
!(get-type foo)         ; ⇒ Bar
!(get-type (+ 5 "4"))   ; ⇒ Empty       (ill-typed; no valid type)
!(get-type unknown-sym) ; ⇒ %Undefined% (no type declaration)
```
**Conformance tests.** `T06-stdlib/113-get-type-no-type`,
`T06-stdlib/atom-get-type-*.metta`.
**Source reference.** `lib/src/metta/runner/stdlib/atom.rs`, `GetTypeOp`.

### `get-metatype`

**Signature.** `(-> Atom Atom)`
**Arity.** 1
**Semantics.** Returns the meta-type of the argument: one of `Symbol`,
`Variable`, `Expression`, `Grounded`. Deterministic.
**Example [N].**
```
!(get-metatype 5)            ; ⇒ Grounded
!(get-metatype foo)          ; ⇒ Symbol
!(get-metatype $x)           ; ⇒ Variable
!(get-metatype (a b))        ; ⇒ Expression
```
**Source reference.** `lib/src/metta/runner/stdlib/atom.rs`, `GetMetaTypeOp`.

### `get-type-space`

**Signature.** `(-> SpaceType Atom %Undefined%)`
**Arity.** 2
**Semantics.** Like `get-type`, but uses the provided space instead of
the context. The same "no valid type ⇒ `Empty`" rule applies (see
`get-type` above).
**Source reference.** `lib/src/metta/runner/stdlib/atom.rs`, `GetTypeSpaceOp`.

### `match-types`

**Signature.** `(-> Atom Atom Atom Atom %Undefined%)`
**Arity.** 4. Params: first type, second type, "then" atom, "else" atom.
**Meta-type classification.** Pure. The two type arguments are
treated as types (atom-level), the then/else are returned as-is on
the selected branch.
**Evaluation order.** All four arguments' declared types are the
meta-type `Atom` ⇒ passed unevaluated; the internal `unify` drives
structural matching.
**Kernel elaboration.**
```
(= (match-types $type1 $type2 $then $else)
  (function (eval (if-equal $type1 %Undefined%
    (return $then)
    (eval (if-equal $type2 %Undefined%
      (return $then)
      (eval (if-equal $type1 Atom
        (return $then)
        (eval (if-equal $type2 Atom
          (return $then)
          (unify $type1 $type2 (return $then) (return $else)) ))))))))))
```
**Semantics.** Returns `$then` if the two types "can be unified",
`$else` otherwise. Two types are considered unifiable when any of:
- either side is `%Undefined%` (§8.5.1 wildcard at the type-match
  level);
- either side is the meta-type `Atom` (§8.6 universal meta-type);
- they `unify` (§06.7) structurally under the kernel's matcher.

The three wildcard cases are checked first, in the order given;
structural `unify` is the last resort.
**Non-determinism.** Deterministic in the wildcard cases;
non-deterministic when the underlying `unify` produces multiple
matches (e.g., via custom-grounded matchers, §4.3.1).
**Side effects.** None.
**Errors.** None directly; errors from argument evaluation propagate.
**Example [N].**
```
!(match-types Number Number Yes No)      ; ⇒ Yes
!(match-types Number String Yes No)      ; ⇒ No
!(match-types %Undefined% Foo Yes No)    ; ⇒ Yes (wildcard)
!(match-types Atom Foo Yes No)           ; ⇒ Yes (meta-type wildcard)
```
**Conformance tests.** `T05-typing/match-types-*.metta`.
**Source reference.** `stdlib.metta` lines 405–422.

### `match-type-or`

**Signature.** `(-> Bool Atom Atom Bool)`
**Arity.** 3. Params: accumulator boolean, next type, target type.
**Meta-type classification.** Pure.
**Evaluation order.** First argument (`Bool`) is applicative; second
and third (`Atom` meta-type) are passed unevaluated.
**Kernel elaboration.**
```
(= (match-type-or $folded $next $type)
  (function
    (chain (eval (match-types $next $type True False)) $matched
      (chain (eval (or $folded $matched)) $or (return $or)) )))
```
**Semantics.** Computes `$folded ∨ match-types($next, $type, True,
False)`. Intended as the step function in a fold over a list of
candidate types: the accumulator becomes `True` as soon as any
candidate matches the target, and remains `True` thereafter.
**Non-determinism.** Deterministic (given deterministic
`match-types`).
**Side effects.** None.
**Errors.** None directly; propagated from `match-types`.
**Example [N].**
```
!(match-type-or False Number Number)    ; ⇒ True
!(match-type-or False String Number)    ; ⇒ False
!(match-type-or True  String Number)    ; ⇒ True  (accumulator sticks)
```
**Use pattern.** Typically called by `foldl-atom` to fold a list of
types against a target type; returns `True` iff any list element
matches the target under `match-types`. See the
`check_if_function_type_is_applicable` path in §07.9 and HE
`stdlib.metta` lines 392–404 (where the fold is constructed).
**Conformance tests.** `T05-typing/match-type-or-*.metta`.
**Source reference.** `stdlib.metta` lines 435–445.

## 12.11 Non-deterministic unique/union/intersection/subtraction

These are the non-determinism-aware counterparts of §12.5. They
collapse the non-deterministic results of their argument(s),
perform the multi-set operation, and superpose the result back.

### `unique`

**Signature.** `(-> Atom %Undefined%)`
**Arity.** 1
**Meta-type classification.** Non-deterministic.
**Evaluation order.** Normal (the argument's `Atom` meta-type
indicates it is passed unevaluated; `collapse` drives the evaluation
inside).
**Kernel elaboration.**
```
(= (unique $arg)
   (let $c (collapse $arg)
     (let $u (unique-atom $c)
       (superpose $u))))
```
**Semantics.** Collapse the non-deterministic results of `$arg` into
an expression; remove duplicates; superpose the deduplicated result.
**Non-determinism.** One result per distinct value of `$arg`.
**Errors.** None directly; errors from `$arg` evaluation propagate.
**Example [N].**
```
!(unique (superpose (a b a c)))  ; ⇒ a, b, c (in some order)
```
**Conformance tests.** `T06-stdlib/atom-unique-*.metta`.

### `union`

**Signature.** `(-> Atom Atom %Undefined%)`
**Arity.** 2
**Meta-type classification.** Non-deterministic.
**Semantics.** Collapse both; multi-set union; superpose.
**Non-determinism.** One result per element across the two
collapsed multi-sets.
**Errors.** As for `unique`.
**Conformance tests.** `T06-stdlib/atom-union-*.metta`.

### `intersection`

**Signature.** `(-> Atom Atom %Undefined%)`
**Arity.** 2
**Meta-type classification.** Non-deterministic.
**Semantics.** Collapse both; multi-set intersection; superpose.
**Non-determinism.** One result per element in the intersection
(with multiplicity).
**Errors.** As for `unique`.
**Conformance tests.** `T06-stdlib/atom-intersection-*.metta`.

### `subtraction`

**Signature.** `(-> Atom Atom %Undefined%)`
**Arity.** 2
**Meta-type classification.** Non-deterministic.
**Semantics.** Collapse both; multi-set difference; superpose.
**Non-determinism.** One result per element remaining after
subtraction.
**Errors.** As for `unique`.
**Conformance tests.** `T06-stdlib/atom-subtraction-*.metta`.

**Source reference.** `stdlib.metta` lines 624–663.

## 12.12 Conformance tests [N]

`conformance/T06-stdlib/atom-*.metta` — one per op above.
