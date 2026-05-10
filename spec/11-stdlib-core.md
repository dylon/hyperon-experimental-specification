# §11 — Standard Library: Core Control Flow

This section specifies stdlib operations for control flow, quoting,
sealing, and meta-operations. Every operation follows the per-op
template defined in §00.11.

Unless otherwise noted, these operations are defined in MeTTa itself
in `lib/src/metta/runner/stdlib/stdlib.metta`. Their definitions are
**normative**: conforming implementations MUST provide equivalent
operational behaviour.

## 11.0 Kernel operations exposed in stdlib [N]

In addition to the kernel semantics of §06, HE's `stdlib.metta` re-
declares each of the 13 minimal-MeTTa kernel instructions as a stdlib
operation with an explicit type signature. Their runtime behaviour is
**identical** to the kernel rules of §06; the re-declaration makes them
user-callable as ordinary grounded or MeTTa-defined atoms. Signatures:

| Op               | Signature                              | Kernel § | Notes                                                                                                                                 |
|------------------|----------------------------------------|----------|---------------------------------------------------------------------------------------------------------------------------------------|
| `eval`           | `(-> Atom Atom)`                       | §06.4    | Normal-order; one-step.                                                                                                               |
| `evalc`          | `(-> Atom SpaceType Atom)`             | §06.5    | Like `eval`, in a given space.                                                                                                        |
| `chain`          | `(-> Atom Variable Atom %Undefined%)`  | §06.6    | Sequencing / applicative boundary.                                                                                                    |
| `unify`          | `(-> Atom Atom Atom Atom %Undefined%)` | §06.7    | 4-ary branching on match/no-match.                                                                                                    |
| `function`       | `(-> Atom Atom)`                       | §06.10   | Body evaluates to `(return r)`.                                                                                                       |
| `return`         | `(-> $t $t)`                           | §06.10   | Terminates a `function` body.                                                                                                         |
| `cons-atom`      | `(-> Atom Expression Atom)`            | §06.8    | Prepend head to tail. Return type is `Atom` (not `Expression`) because `Empty`-producing forms compose; see §06.8 and footnote below. |
| `decons-atom`    | `(-> Expression Expression)`           | §06.9    | Split into (head tail-expr).                                                                                                          |
| `context-space`  | `(-> SpaceType)`                       | §06.15   | Nullary; reifies the current space.                                                                                                   |
| `metta`          | `(-> Atom Type SpaceType Atom)`        | §06.13   | Full type-driven top-level evaluator.                                                                                                 |
| `collapse-bind`  | `(-> Atom Expression)`                 | §06.11   | Collects alternatives with bindings.                                                                                                  |
| `superpose-bind` | `(-> Expression Atom)`                 | §06.12   | Expands collapse-bind result.                                                                                                         |
| `call-native`    | (no user signature)                    | §06.14   | Not callable from MeTTa source (no function-ptr atom).                                                                                |

**Normative note [N].** The stdlib re-declarations exist so that a
MeTTa-defined operation can reference the kernel ops by name and have
them typecheck. Their operational semantics is **unchanged** from §06:
a conforming implementation MUST NOT give these ops a different
definition in stdlib.

**Source reference.** `lib/src/metta/runner/stdlib/stdlib.metta` lines
42–109 (kernel-op signatures and `@doc` annotations) and
`lib/src/metta/runner/stdlib/stdlib.metta` lines 234–255 (`metta`,
`collapse-bind`, `superpose-bind` re-declarations).

**Footnote on `cons-atom` return type [N].** The return type is `Atom`,
not `Expression`, because `cons-atom` operates by structural prepend and
propagates the tail's identity: if the tail is itself `Empty` or any
non-expression atom under a permissive-matching regime, the compound
result is also non-expression. Declaring the return as `Expression`
would invalidate applicative-order compositions like
`(cons-atom $h (foo …))` where `(foo …)` evaluates to `Empty`. HE's
implementation (`lib/src/metta/runner/stdlib/stdlib.metta` and kernel
`cons-atom` in §06.8) treats the result atom opaquely and MUST be
reflected here.

## 11.0.1 Internal stdlib helpers (underscore convention) [N]

Stdlib identifiers whose first non-operator character is `_`
(underscore) are **private implementation helpers**. Examples from
HE 0.2.10 include `_minimal-foldl-atom`, `_new-state`,
`_match-types`, `_first-from-pair`, `_assert-results-are-equal`,
`_assert-results-are-alpha-equal`, `_assert-results-are-equal-msg`,
`_assert-results-are-alpha-equal-msg`, and
`_collapse-add-next-atom-from-collapse-bind-result`.

The convention was introduced retroactively; two historical
pre-convention helpers — `switch-internal` and `switch-minimal`
(§11.3) — lack the `_` prefix but are governed by the same rules
below. Future HE revisions may rename them.

**Normative rules:**

1. Underscore-prefixed stdlib symbols are **reserved**: user
   programs MUST NOT define or redefine them, and MUST NOT rely on
   their specific behaviour beyond what their public wrappers
   expose.
2. An implementation's set of underscore-prefixed helpers is **NOT
   part of the public API surface**. A conforming implementation
   MAY rename, remove, or add helpers provided its *public-facing*
   stdlib ops retain the semantics specified in §11–§16.
3. **Conformance tests MUST NOT** directly invoke
   underscore-prefixed symbols; they may only be reached through
   their public wrappers. Tests that do so are non-portable (see
   §20.2 test-authoring requirements).
4. Documentation attached to underscore-prefixed helpers via
   `@doc` MAY exist but is informative only.

**Informative catalogue.** Appendix B §B.5.1 lists the
underscore-prefixed helpers used by HE 0.2.10 as an informative
courtesy. That catalogue is non-normative and may lag HE without a
spec version bump, provided public-facing semantics are unchanged.

**Rationale [I].** The underscore convention insulates the stdlib's
public API from its implementation details. An implementer
simplifying `switch` (for instance) by inlining its helper needs no
spec change, and a user writing `(= (_my-helper) 42)` should not be
affected by a future stdlib refactor renaming an internal helper of
the same name.

## 11.1 Evaluation directive short-hand: `=`

### `=`

**Signature.** `(-> $t $t %Undefined%)`
**Arity.** 2 (as a function; when added as a top-level atom, it is an
equation declaration with arity 2).
**Meta-type classification.** Pure at type level; the runner treats it
specially (§02.6).
**Evaluation order.** Not directly evaluated (data).
**Kernel elaboration.** None — `=` is a symbol that appears inside
equations. Equations are consulted by `eval` (§06.4.4).
**Semantics.** When a directive `(= head body)` is added at the top
level, the `eval` kernel instruction on any atom matching `head`
produces `body` with bindings from the match.
**Side effects.** Add-atom directive causes space mutation.
**Errors.** None.
**Example [N].** See §02.10.
**Source reference.** `stdlib.metta` line 7.

## 11.2 Boolean branching: `if`

### `if`

**Signature.** `(-> Bool Atom Atom $t)`
**Arity.** 3
**Meta-type classification.** Pure, partial on non-Boolean first argument.
**Evaluation order.** First argument evaluated; second and third are
atoms of type `Atom` so they are passed unevaluated until the branch is
selected. (This is applicative at the condition, normal at the branches,
achieved via the meta-type arg `Atom`.)
**Kernel elaboration.**
```
(= (if True $then $else) $then)
(= (if False $then $else) $else)
```
**Semantics rule.** Single-step reduction via the two equations.
**Non-determinism.** Deterministic.
**Side effects.** None by `if` itself (but the chosen branch may have).
**Errors.** If condition is neither `True` nor `False`: `NotReducible`.
**Example [N].** `!(if True 1 2)` → `1`. `!(if False 1 2)` → `2`.
**Conformance tests.** `T06-stdlib/if-true`, `T06-stdlib/if-false`,
`T06-stdlib/if-non-bool`.
**Source reference.** `stdlib.metta` lines 504–513.

## 11.3 Pattern matching: `let`, `let*`, `switch`, `case`

### `let`

**Signature.** `(-> Atom %Undefined% Atom %Undefined%)`
**Arity.** 3. Params: pattern, value, body.
**Meta-type classification.** Pure. Partial when unification fails.
**Evaluation order.** Value (second arg) evaluated before unification.
Pattern and body passed unevaluated.
**Kernel elaboration.**
```
(= (let $pattern $atom $template)
   (unify $atom $pattern $template Empty))
```
**Semantics.** Unifies `atom` with `pattern`; if successful returns
`template` with the resulting bindings; else returns `Empty`.
**Non-determinism.** If `unify` produces multiple bindings, one result
per binding.
**Side effects.** None.
**Errors.** None directly; if the template itself errors, that
propagates.
**Example [N].**
```
!(let $x 5 (+ $x 1))   ; ⇒ 6
!(let (Pair $x $y) (Pair 1 2) $x)  ; ⇒ 1
```
**Source reference.** `stdlib.metta` lines 535–544.

### `let*`

**Signature.** `(-> Expression Atom %Undefined%)`
**Arity.** 2. Params: list of (pattern, value) pairs, body.
**Semantics.** Sequential `let`. Each binding extends the context for
the next.
**Kernel elaboration.**
```
(= (let* $pairs $template)
  (chain (decons-atom $pairs) $ht
    (unify ($head $tail) $ht
      (unify ($pattern $atom) $head
        (let $pattern $atom (let* $tail $template))
        (Error (let* $pairs $template) "List of (<pattern> <atom>) pairs is expected as a second argument"))
      $template )))
```
**Errors.** `(Error (let* …) "List of (<pattern> <atom>) pairs is expected …")` on malformed input.
**Example [N].**
```
!(let* (($x 1) ($y 2)) (+ $x $y))   ; ⇒ 3
```
**Source reference.** `stdlib.metta` lines 546–559.

### `switch`

**Signature.** `(-> %Undefined% Expression %Undefined%)`
**Arity.** 2. Params: atom to match, list of (pattern, result) pairs.
**Evaluation order.** The first argument is **evaluated** by the top-
level interpreter before being passed in (%Undefined% type triggers
evaluation).
**Kernel elaboration.**
```
(= (switch $atom $cases) (id (switch-minimal $atom $cases)))

(= (switch-minimal $atom $cases)
  (function (chain (decons-atom $cases) $list
    (chain (eval (switch-internal $atom $list)) $res
      (chain (eval (if-equal $res NotReducible Empty $res)) $x (return $x)) ))))
```
**Semantics.** Iterates through cases; the first matching case's
template is returned.
**Non-determinism.** `unify` in switch-internal may produce multiple
matches for custom-grounded atoms.
**Special behavior.** If NO case matches, returns `Empty`.
**Errors.** None (non-matching input produces Empty).
**Example [N].**
```
!(switch x (
   ((1 a))
   ((2 b))
   ((3 c)) ))
   ; returns Empty if x ∉ {1, 2, 3}
```
**Source reference.** `stdlib.metta` lines 339–365.

### `case`

**Signature.** `(-> Atom Expression %Undefined%)`
**Arity.** 2. Similar to `switch`, but different handling of `Empty`.
**Evaluation order.** The first argument is passed unevaluated (type
`Atom`) and then `collapse-bind`ed internally.
**Kernel elaboration.**
```
(= (case $atom $cases)
  (function
    (chain (context-space) $space
    (chain (collapse-bind (metta $atom %Undefined% $space)) $c
    (chain (eval (== $c ())) $is_empty
    (unify $is_empty True
      (chain (eval (switch-minimal Empty $cases)) $r (return $r))
      (chain (superpose-bind $c) $e
        (chain (eval (switch-minimal $e $cases)) $r (return $r)) )))))))
```
**Semantics.** Collapse the evaluations of `$atom`; if none, run the
cases with `Empty`; else superpose each result and run the cases.
**Difference from `switch`.** `case` explicitly handles the situation
where the evaluation of `$atom` produces NO results: instead of
propagating Empty, it runs the cases with `Empty` as the value (allowing
patterns to match `Empty`). `switch` passes the result of evaluation
directly.
**Source reference.** `stdlib.metta` lines 1218–1233.

## 11.4 Boolean values

`True` and `False` are symbol atoms of type `Bool`. They are the
canonical Boolean values. Comparisons (`<`, `>`, `<=`, `>=`, `==`) and
logical ops (`and`, `or`, `not`, `xor`) return these.

### `True`

**Signature.** `(: True Bool)`
**Representation.** Grounded atom wrapping a host Boolean `true` value,
OR a symbol atom with name `"True"` — implementations may use either;
they are structurally equal via grounded equality.
**Source reference.** `stdlib.rs` — default tokenizer entry registers
`"True"` and `"False"` patterns.

### `False`

**Signature.** `(: False Bool)`
**Representation.** As above, with Boolean `false`.

## 11.5 Quoting: `quote`, `unquote`, `sealed`

### `quote`

**Signature.** `(-> Atom Atom)`
**Arity.** 1
**Meta-type classification.** Pure, prevents reduction.
**Evaluation order.** Argument not evaluated.
**Kernel elaboration.**
```
(= (quote $atom) NotReducible)
```
**Semantics.** Returns `NotReducible`, which causes the evaluator to
keep the `(quote $atom)` expression as-is.
**Consequence.** `(quote X)` evaluates to itself; the wrapped atom is
not reduced.
**Source reference.** `stdlib.metta` lines 592–598.

### `unquote`

**Signature.** `(-> %Undefined% %Undefined%)`
**Arity.** 1
**Kernel elaboration.**
```
(= (unquote (quote $atom)) $atom)
```
**Semantics.** Matches the `quote` wrapper and returns the wrapped
atom.
**Source reference.** `stdlib.metta` lines 600–606.

### `sealed`

**Signature.** `(-> Expression Atom %Undefined%)`
**Arity.** 2. Params: list of variables to exclude, body atom.
**Meta-type classification.** Pure (α-renames).
**Evaluation order.** Normal on both arguments (the vars list is
`Expression` meta-type; the body is `Atom` meta-type).
**Semantics.** Replaces every variable occurrence inside the body with
a freshly-renamed variable, **except** the variables in the first argument
(which are left unchanged). Useful for defining locally-scoped
variables without capture.
**Non-determinism.** None.
**Side effects.** None.
**Errors.** If the first argument is not an Expression:
`(Error (sealed …) IncorrectArgument)` → `NotReducible`.
**Example [N].**
```
!(sealed ($x) (= $x $y))   ; renames $y but keeps $x
```
**Conformance tests.** `T06-stdlib/sealed-*.metta`.
**Source reference.** Grounded op in `lib/src/metta/runner/stdlib/core.rs`, `SealedOp`.

## 11.6 Equality: `==`

### `==`

**Signature.** `(-> $t $t Bool)` (polymorphic in first two args)
**Arity.** 2
**Evaluation order.** Applicative (both arguments evaluated).
**Semantics.** Returns `True` if the two arguments are structurally
equal (§03.8); `False` otherwise. `==` does NOT produce an Error atom
for cross-type comparisons: it consults structural equality and
returns `False` silently when the two arguments have incompatible
types. The sole exception is `Number` cross-variant equality, where
`Integer(n) == Float(n as f64)` returns `True` when the values are
exactly representable in both variants (§18.6.1).
**Side effects.** None.
**Errors.** None. The implementation MUST NOT produce
`(Error … (BadType …))` for cross-type arguments; it returns `False`.
**Example [N].**
```
!(== 1 1)      ; ⇒ True
!(== 1 2)      ; ⇒ False
!(== A A)      ; ⇒ True
!(== A B)      ; ⇒ False
!(== 1 "1")    ; ⇒ False  (not Error)
!(== 1 1.0)    ; ⇒ True   (Number cross-variant, §18.6.1)
```
**Conformance tests.** `T06-stdlib/116-equal-cross-type`.
**Source reference.** Grounded op in `lib/src/metta/runner/stdlib/core.rs`, `EqualOp`.

## 11.7 Structural branching: `if-equal`, `if-decons-expr`, `if-error`, `return-on-error`

### `if-equal`

**Signature.** `(-> Atom Atom Atom Atom %Undefined%)`
**Arity.** 4
**Semantics.** Tests structural equality (not full evaluation) of the
first two arguments; returns the third if equal, the fourth otherwise.
Different from `if` + `==` because it tests equality without re-
evaluation. (It is a grounded op.)
**Source reference.** Grounded op in `lib/src/metta/runner/stdlib/core.rs`, `IfEqualOp`.

### `if-decons-expr`

**Signature.** `(-> Expression Variable Variable Atom Atom %Undefined%)`
**Arity.** 5
**Kernel elaboration.**
```
(= (if-decons-expr $atom $head $tail $then $else)
  (function (eval (if-equal $atom ()
    (return $else)
    (chain (decons-atom $atom) $list
      (unify $list ($head $tail) (return $then) (return $else)) )))))
```
**Semantics.** If input expression is non-empty, decons into head/tail
and return `$then` (under bindings from head/tail); else return `$else`.
**Source reference.** `stdlib.metta` lines 284–298.

### `if-error`

**Signature.** `(-> Atom Atom Atom %Undefined%)`
**Arity.** 3
**Kernel elaboration.**
```
(= (if-error $atom $then $else)
  (function (chain (eval (get-metatype $atom)) $meta
    …determines if $atom is an expression starting with `Error`;
    returns $then if so, $else otherwise …)))
```
**Semantics.** True branch iff `$atom` is `(Error …)` expression.
**Source reference.** `stdlib.metta` lines 300–317.

### `return-on-error`

**Signature.** `(-> Atom Atom %Undefined%)`
**Arity.** 2
**Kernel elaboration.**
```
(= (return-on-error $atom $then)
  (function (eval (if-equal $atom Empty (return (return Empty))
    (eval (if-error $atom (return (return $atom))
      (return $then) ))))))
```
**Semantics.** Returns `Empty` if `$atom` is `Empty`; returns `$atom`
if it is an error; else returns `$then`. The double `return` is
intentional: this function is used inside `function`/`return` scopes.
**Source reference.** `stdlib.metta` lines 319–329.

**Note on `if-empty` [N].** Earlier spec drafts listed `if-empty` as
a structural-branching operation. It is NOT present in HE's stdlib
(no grounded-op registration, no equation definition). Programs
MUST use `(if-equal $atom Empty $then $else)` directly; invoking a
hypothetical `(if-empty …)` yields `NotReducible`. The name
`if-empty` is unreserved and implementations MAY introduce it, but
no conforming implementation is required to.

## 11.8 No-op and identity: `nop`, `id`, `noeval`, `is-function`, `type-cast`

### `nop`

**Signature.** `(-> … (->))`  (variadic; accepts zero or one argument)
**Arity.** 0 or 1
**Kernel elaboration.**
```
(= (nop) ())
(= (nop $x) ())
```
**Semantics.** Returns `()` (unit) regardless of arguments.
**Source reference.** `stdlib.metta` lines 610–615.

### `id`

**Signature.** `(-> $t $t)`
**Arity.** 1
**Kernel elaboration.**
```
(= (id $x) $x)
```
**Semantics.** Identity function; returns its argument unchanged.
**Source reference.** `stdlib.metta` line 263.

### `noeval`

**Signature.** `(-> Atom Atom)`
**Arity.** 1
**Kernel elaboration.**
```
(= (noeval $x) $x)
```
**Semantics.** Identity, but declared to take an `Atom` meta-type
argument, meaning the argument is NOT evaluated when `noeval` is called.
Useful for defeating evaluation of a sub-expression.
**Source reference.** `stdlib.metta` line 271.

### `is-function`

**Signature.** `(-> Type Bool)`
**Arity.** 1
**Kernel elaboration.**
```
(= (is-function $type)
    (let $mtype (get-metatype $type)
        (unify $mtype Expression
        (let $size (size-atom $type)
            (unify $size 0
                False
                (let ($h $t) (decons-atom $type)
                    (unify $h -> True False))))
        False)))
```
**Semantics.** `True` iff the argument is a function type
`(-> A₁ … Aₙ R)` (head is `->`); `False` otherwise.
**Source reference.** `stdlib.metta` lines 377–385.

### `type-cast`

**Signature.** `(-> Atom Type SpaceType Atom)`
**Arity.** 3
**Semantics.** Casts the first argument to the type specified by the
second, in the context of the space given by the third. Returns the
atom unchanged if cast succeeds; returns `(Error atom BadType)`
otherwise.
**Source reference.** `stdlib.metta` lines 394–403.

## 11.9 Non-determinism: `superpose`, `collapse`, `capture`

### `superpose`

**Signature.** Grounded: `(-> Expression %Undefined%)`
**Arity.** 1 (an expression whose children are the alternatives).
**Meta-type classification.** Non-deterministic.
**Evaluation order.** Normal — the first argument is an `Expression`
(meta-type), passed unevaluated; its children are released as
alternatives without evaluation.
**Kernel elaboration.** Grounded — no MeTTa elaboration.
**Semantics.** Given an expression `(a₁ a₂ … aₙ)`, produces `n`
alternative results `a₁`, `a₂`, …, `aₙ` in the enclosing
interpretation context. Each alternative inherits the caller's
bindings.
**Non-determinism.** Yes — the canonical multi-result producer.
**Side effects.** None.
**Errors.** If the argument is not an Expression:
`(Error (superpose …) IncorrectArgument)` → `NotReducible`.
**Example [N].** `!(superpose (1 2 3))` → three alternative results,
`1`, `2`, `3`.
**Conformance tests.** `T06-stdlib/superpose-*.metta`.
**Source reference.** `lib/src/metta/runner/stdlib/core.rs`, `SuperposeOp`.

### `collapse`

**Signature.** `(-> Atom Atom)`
**Arity.** 1
**Kernel elaboration.**
```
(= (collapse $atom)
  (function
    (chain (context-space) $space
      (chain (collapse-bind (metta $atom %Undefined% $space)) $eval
        (chain (eval (foldl-atom $eval () $res $item
                     (_collapse-add-next-atom-from-collapse-bind-result $res $item))) $result
          (return $result) )))))
```
**Semantics.** Evaluates `$atom` completely, gathers all alternative
results into a single expression, strips bindings. Inverse of
`superpose` for atom-level data.
**Example [N].** `!(collapse (superpose (1 2 3)))` → `(1 2 3)` (as a
single atom).
**Source reference.** `stdlib.metta` lines 1203–1209.

### `capture`

**Signature.** Grounded.
**Arity.** 1
**Semantics.** Evaluates the argument in the current space, returning
the evaluated result. Effectively a handle on `metta()`.
**Source reference.** `lib/src/metta/runner/stdlib/core.rs`, `CaptureOp`.

## 11.10 `empty` [legacy]

### `empty`

**Kernel elaboration.** `(= (empty) Empty)`
**Semantics.** Returns `Empty`. Legacy operation, kept for
compatibility; new code should return `Empty` directly.
**Source reference.** `stdlib.metta` lines 618–622.

## 11.11 Relationships and algebraic identities [N]

- `(if True t e)` ≅ `t`; `(if False t e)` ≅ `e`.
- `(let p v b)` ≅ `(unify v p b Empty)`.
- `(quote x)` never reduces (always returns `NotReducible`).
- `(unquote (quote x))` ≅ `x`.
- `(id x)` ≅ `x`.
- `(nop …)` ≅ `()`.
- `(collapse (superpose l))` ≅ `l` (modulo ordering).
- `(superpose (collapse x))` ≅ `x` (modulo ordering).
- `(if-empty Empty t e)` ≅ `t`; `(if-empty x t e)` ≅ `e` for `x ≠ Empty`.

## 11.12 Runtime configuration: `pragma!`

### `pragma!`

**Signature.** Grounded: `(-> Atom Atom (->))`
**Arity.** 2. Params: key symbol, value atom.
**Meta-type classification.** Stateful (mutates runner settings).
**Evaluation order.** Both arguments meta-typed `Atom` ⇒ passed
unevaluated.
**Kernel elaboration.** Grounded op — no MeTTa elaboration.
**Semantics rule.** Sets the runner-wide settings entry
`<key-symbol> := <value-atom>`. The listed keys have observable
effects; unknown keys are stored silently with no effect.

Recognised keys (authoritative list in §9.8.1):

- `max-stack-depth` with a non-negative `Number` value: sets the
  `(metta …)` stack-depth ceiling (§6.3.3). A negative value produces
  `(Error (pragma! max-stack-depth <n>) UnsignedIntegerIsExpected)`.
- `interpreter` with symbol value `bare-minimal`: switches the runner
  to dispatch eval directives directly through the kernel `eval`
  instruction, bypassing type-driven top-level dispatch (§07).
- `type-check` with symbol value `auto`: enables runtime type checking
  so that ill-typed expressions produce `Error` atoms (§08.14).

**Non-determinism.** Deterministic.
**Side effects.** Mutates the runner's settings map.
**Errors.**
- `"pragma! expects key and value as arguments"` on arity < 2.
- `"pragma! expects symbol atom as a key"` if the first argument is not
  a `Symbol` meta-type atom.
- `UnsignedIntegerIsExpected` for negative `max-stack-depth` values.

**Example [N].**
```
!(pragma! max-stack-depth 100)
!(pragma! interpreter bare-minimal)
!(pragma! type-check auto)
```
**Conformance tests.** `T06-stdlib/pragma-*.metta`.
**Source reference.** `lib/src/metta/runner/stdlib/core.rs`, `PragmaOp`
(lines 17–57).

## 11.13 Conformance tests [N]

`conformance/T06-stdlib/core-*.metta` — at least one test per operation
above.
