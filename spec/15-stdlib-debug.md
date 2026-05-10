# §15 — Standard Library: Debug, Assertions, Documentation

## 15.1 Overview [N]

These operations exist to support debugging, program verification, and
documentation. They have observable side effects (stdout writes) and
are thus crucial for bisimilarity: two implementations must produce the
same ordered stream of side-effect observations (§19.1).

## 15.2 `trace!`

**Signature.** Grounded: `(-> %Undefined% Atom %Undefined%)`
**Arity.** 2. Params: message-atom (evaluated), value-atom (**unevaluated**;
see §8.6.1 — the second argument's type is the meta-type `Atom`, so it is
passed to `trace!` in source form).
**Meta-type classification.** Stateful (stderr side effect).
**Evaluation order.** Applicative on the first argument, normal on the
second.
**Semantics.** Prints the first argument (the message, already evaluated
by the interpreter because its declared type `%Undefined%` permits
evaluation) to stderr via the Rust `eprintln!("{}", msg)` formatter
(which uses the message atom's `Display` form — for a `Str` atom this
produces the **quoted** form `"..."`; contrast with `println!` which
uses `atom_to_string` and strips the quotes). Returns the
**unevaluated** second argument verbatim. The top-level `metta`
interpreter may subsequently evaluate the returned atom per the
ambient continuation.
**Non-determinism.** Deterministic.
**Side effects.** One stderr write per call. Writes are ordered per the
overall side-effect stream (§19.1).
**Errors.** If given fewer than 2 arguments: `ExecError::Runtime("trace!
expects two atoms as arguments")` (propagates as a runtime error atom
per §C.7).
**Example [N].**
```
!(trace! "computing x..." (+ 1 2))
; stderr:   computing x...
; result:   3      (because the returned (+ 1 2) is further evaluated
;                   by the enclosing metta() call)
```
**Conformance tests.** `T06-stdlib/debug-trace-*.metta`.
**Source reference.** `lib/src/metta/runner/stdlib/debug.rs`, `TraceOp`
(lines 47–69). Signature at line 53.

## 15.3 `println!`, `print-alternatives!`

### `println!`

**Signature.** Grounded: `(-> %Undefined% (->))`
**Arity.** 1
**Meta-type classification.** Stateful (stdout side effect).
**Evaluation order.** Applicative — the argument's declared type is
`%Undefined%`, so it is evaluated by the interpreter before being
handed to `println!`.
**Semantics.** Prints the already-evaluated argument's
`atom_to_string` (§16.1.3) form — **not** its `Display` form — to
stdout followed by a newline, then returns `UNIT_ATOM` (`()`). For
`Str` atoms, `atom_to_string` strips the surrounding double quotes;
for all other atoms, `atom_to_string` equals `Display`. Hence
`(println! "Hello")` prints `Hello` (no quotes), while
`(trace! "Hello" $x)` prints `"Hello"` (quoted via Display; see
§15.2). Implementations MUST preserve this asymmetry to bisimulate
HE.
**Non-determinism.** Deterministic.
**Side effects.** One stdout write per call (ordered, observable).
**Errors.** If arity ≠ 1, the interpreter produces
`IncorrectNumberOfArguments` (§C.4) at the type-dispatch layer (§07).
**Example [N].**
```
!(println! "Hello")
; stdout:   Hello
; result:   ()
```
**Conformance tests.** `T06-stdlib/debug-println-*.metta`.
**Source reference.** `lib/src/metta/runner/stdlib/string.rs`, `PrintlnOp`
(lines 11–33). Signature at line 17.

### `print-alternatives!`

**Signature.** Grounded: `(-> Atom Expression (->))`
**Arity.** 2
**Meta-type classification.** Stateful (stdout side effect).
**Evaluation order.** Normal on both arguments (first arg's declared
type is the meta-type `Atom` ⇒ unevaluated per §8.6.1; second arg's
declared type is the meta-type `Expression` ⇒ unevaluated and must be
an Expression).
**Semantics.** Serialises the first argument via the stdlib
`atom_to_string` helper (a normative bisimilarity hook; see §16.1.2).
Serialises each child of the second-argument expression via the same
helper. Prints to stdout, in order:

```
<n> <first-arg-string>:
    <child₁-string>
    <child₂-string>
    ...
```

where `n` is the child count. Returns `UNIT_ATOM`.
**Non-determinism.** Deterministic.
**Side effects.** Multiple stdout writes per call.
**Errors.** If the second argument is not an Expression:
`ExecError::Runtime("print-alternatives! expects format string as a
first argument and expression as a second argument")`.
**Example [N].**
```
!(print-alternatives! "options" (a b c))
; stdout:   3 options:
;               a
;               b
;               c
; result:   ()
```
**Conformance tests.** `T06-stdlib/debug-print-alternatives-*.metta`.
**Source reference.** `PrintAlternativesOp`,
`lib/src/metta/runner/stdlib/debug.rs` (lines 71–98). Signature at
line 78.

## 15.4 `=alpha`

**Signature.** Grounded: `(-> Atom Atom Bool)`
**Arity.** 2
**Semantics.** Returns `True` iff the two atoms are α-equivalent
(§03.12). Distinct from `==` (structural equality).
**Example [N].**
```
!(== $x $y)       ; ⇒ False (different variables)
!(=alpha $x $y)   ; ⇒ True  (α-equivalent)
```
**Source reference.** `AlphaEqOp`.

## 15.5 Assertions

### `assertEqual`

**Signature.** `(-> Atom Atom (->))`
**Arity.** 2. Params: actual expression, expected expression.
**Meta-type classification.** Pure (does not mutate state but
produces error atoms on mismatch).
**Evaluation order.** Normal on both arguments (meta-type `Atom`);
`collapse` inside the elaboration forces evaluation.
**Kernel elaboration.**
```
(= (assertEqual $actual $expected)
   (chain (context-space) $space
     (chain (metta (collapse $actual) %Undefined% $space) $actual-results
       (chain (metta (collapse $expected) %Undefined% $space) $expected-results
         (_assert-results-are-equal $actual-results $expected-results (assertEqual $actual $expected)) ))))
```
**Semantics.** Evaluates both arguments via `collapse`, compares
result multi-sets for structural equality. Returns `()` if the
multi-sets agree. Otherwise returns
`(Error (assertEqual …) "<diff-description>")` where the diff
includes both "Expected: …" and "Got: …" rendered via
`atom_to_string`.
**Non-determinism.** Single result (either `()` or one `Error`).
**Side effects.** None.
**Errors.** On mismatch, the Error atom's message field is the
computed diff.
**Example [N].**
```
!(assertEqual (+ 1 1) 2)   ; ⇒ ()
!(assertEqual (+ 1 1) 3)   ; ⇒ (Error (assertEqual …) "Expected: 3, Got: 2")
```
**Conformance tests.** `T06-stdlib/assert-equal-*.metta`.
**Source reference.** `stdlib.metta` lines 1088–1099.

### `assertEqualToResult`

**Signature.** `(-> Atom Atom (->))`
**Arity.** 2
**Semantics.** Like `assertEqual`, but the second argument is NOT
evaluated; it is taken as the expected literal result set.
**Source reference.** `stdlib.metta` lines 1142–1152.

### `assertEqualMsg`, `assertEqualToResultMsg`

**Signature.** `(-> Atom Atom Atom (->))`
**Arity.** 3
**Semantics.** Like `assertEqual` and `assertEqualToResult` but with a
custom error message.

### `assertAlphaEqual`, `assertAlphaEqualMsg`, `assertAlphaEqualToResult`, `assertAlphaEqualToResultMsg`

**Semantics.** Like the `assertEqual` family but using α-equivalence
(`=alpha`) instead of structural equality.

### `assertIncludes`

**Signature.** `(-> Atom Expression (->))`
**Arity.** 2
**Meta-type classification.** Pure.
**Evaluation order.** Normal (`Atom` / `Expression` meta-types);
`collapse` drives evaluation of the first argument internally.
**Kernel elaboration.**
```
(= (assertIncludes $actual $expected)
   (chain (context-space) $space
     (chain (metta (collapse $actual) %Undefined% $space) $actual-results
       (_assert-includes-all $actual-results $expected
                              (assertIncludes $actual $expected)))))
```
**Semantics.** Evaluates the first argument; returns `()` if the
second argument's children are all included in the result multi-set;
else returns an Error atom with a diff description.
**Errors.** On missing elements:
`(Error (assertIncludes …) "Missing: …")`.
**Conformance tests.** `T06-stdlib/assert-includes-*.metta`.

### `assert`

**Signature.** `(-> Atom (->))`
**Arity.** 1
**Meta-type classification.** Pure.
**Evaluation order.** Applicative (implicit via `collapse` inside
the assert machinery).
**Semantics.** Evaluates the argument; returns `()` if the result is
`True`; returns `(Error (assert …) "Assertion failed: expected True,
got: <result>")` otherwise.
**Conformance tests.** `T06-stdlib/assert-basic-*.metta`.

**Helper ops.** `_assert-results-are-equal`, `_assert-results-are-alpha-equal`,
`_assert-results-are-equal-msg`, `_assert-results-are-alpha-equal-msg` are
internal grounded helpers used by the assert* operations. They are
not intended for direct user use but MUST be present for stdlib
implementations that use the MeTTa elaborations above.

## 15.6 Documentation metadata

MeTTa source code can carry documentation via `@doc`-style metadata
atoms. The `@` prefix character marks every documentation constructor
(see Appendix B.8 entry `` `@` `` for the index of `@`-prefixed
symbols); the constructors themselves are listed in §15.6.1. These
atoms are **inert at evaluation time**: they are added to the space
but have no execution effect. The `get-doc` operation (§15.7)
consults them.

### 15.6.1 Constructor reference table [N]

| Constructor   | Signature                                                                               | Arity | Purpose                                                      |
|---------------|-----------------------------------------------------------------------------------------|-------|--------------------------------------------------------------|
| `@doc`        | `(-> Atom DocDescription DocInformal)`                                                  | 2     | Bind atom documentation (short form).                        |
| `@doc`        | `(-> Atom DocDescription DocParameters DocReturnInformal DocInformal)`                  | 4     | Bind atom documentation (full form).                         |
| `@doc-formal` | `(-> DocItem DocKindFunction DocType DocDescription DocParameters DocReturn DocFormal)` | 6     | Normative serialized form for function docs.                 |
| `@doc-formal` | `(-> DocItem DocKindAtom DocType DocDescription DocFormal)`                             | 4     | Normative serialized form for atom docs.                     |
| `@doc-formal` | `(-> DocItem DocKindFunction DocType DocDescription DocFormal)`                         | 4     | Normative serialized form (short function).                  |
| `@desc`       | `(-> String DocDescription)`                                                            | 1     | Wrap a description string.                                   |
| `@param`      | `(-> String DocParameterInformal)`                                                      | 1     | Informal parameter (string only).                            |
| `@param`      | `(-> DocType DocDescription DocParameter)`                                              | 2     | Typed + described parameter.                                 |
| `@params`     | `(-> Expression DocParameters)`                                                         | 1     | Wraps a list of `@param` atoms.                              |
| `@return`     | `(-> String DocReturnInformal)`                                                         | 1     | Informal return description.                                 |
| `@return`     | `(-> DocType DocDescription DocReturn)`                                                 | 2     | Typed + described return.                                    |
| `@item`       | `(-> Atom DocItem)`                                                                     | 1     | Wraps the atom-being-documented.                             |
| `@type`       | `(-> Type DocType)`                                                                     | 1     | Wraps a type inside `DocParameter` / `DocReturn`.            |
| `@kind`       | (internal tag)                                                                          | —     | Marker distinguishing function- vs. atom-kind documentation. |

All constructors are **grounded data**: their evaluation is inert;
they are added to the module's space as structured atoms that
`get-doc` queries. The `@doc` 4-argument form and `@doc-formal`
family are the two arities in HE's source (`stdlib.metta` lines
717–755).

#### Wrapper-type reference [N]

The wrapper types in the table above are themselves reserved type
atoms (Appendix B.2). They have no normative behaviour beyond
serving as constructors / destructors for the documentation DSL:

- `DocDescription` — wraps a description string (produced by `@desc`).
- `DocParameters` — wraps an `Expression` of parameter atoms (produced by `@params`).
- `DocParameter` — wraps a typed-and-described parameter atom (produced by binary `@param`).
- `DocParameterInformal` — wraps an informal (string-only) parameter (produced by unary `@param`).
- `DocReturn` — wraps a typed-and-described return atom (produced by binary `@return`).
- `DocReturnInformal` — wraps an informal return string (produced by unary `@return`).
- `DocType` — wraps a `Type` atom for use in `DocParameter` / `DocReturn` (produced by `@type`).
- `DocItem` — wraps the atom whose documentation is being built (produced by `@item`).
- `DocFormal` — top-level container for formal (typed) documentation (produced by `@doc-formal`).
- `DocInformal` — top-level container for informal (string-only) documentation (produced by `@doc`).
- `DocKindFunction` — kind tag distinguishing function-style documentation; constructed as `(@kind function)`.
- `DocKindAtom` — kind tag distinguishing atom-style documentation; constructed as `(@kind atom)`.

These wrapper-type atoms MAY be inspected by user code that wishes to
process documentation programmatically (e.g., to render to HTML), but
implementations MUST NOT redefine them or alter their constructor
signatures.

### 15.6.2 Example [N]

```
(@doc map-atom
  (@desc "Applies a function to each element of an expression")
  (@params (
    (@param (@type Expression) (@desc "Input expression"))
    (@param (@type %Undefined%) (@desc "Variable pattern"))
    (@param (@type %Undefined%) (@desc "Body template"))))
  (@return (@type Expression) (@desc "Mapped expression")))
```

### 15.6.3 Source reference [I]

`lib/src/metta/runner/stdlib/stdlib.metta` lines 717–787 (doc-type
declarations and constructor signatures).

## 15.7 Documentation retrieval

### `get-doc`

**Signature.** `(-> SpaceType Atom %Undefined%)`
**Arity.** 2
**Semantics.** Returns a `@doc-formal` atom containing the documentation
of the target atom, queried from the space.
**Source reference.** `stdlib.metta` lines 789–800.

### `get-doc-single-atom`, `get-doc-atom`, `get-doc-function`

**Semantics.** Internal helpers used by `get-doc` to decompose the
three documentation shapes (atom-only, function, MeTTa-defined
function). Each takes a target atom and returns the appropriate
`@doc-formal` wrapper. Defined in `stdlib.metta` lines 802–882.

### `get-doc-params`

**Signature.** `(-> Expression Expression Expression (Expression Atom))`
**Arity.** 3. Params: params-list, return-description, params-types.
**Semantics.** Constructs the (params, return) tuple used inside
`@doc-formal`. Internal helper.
**Source reference.** `stdlib.metta` lines 842–860.

### `undefined-doc-function-type`

**Signature.** `(-> Expression Expression)`
**Arity.** 1
**Semantics.** Generates a list of `%Undefined%` placeholder types
for a function whose type is unknown. Internal helper.
**Source reference.** `stdlib.metta` lines 830–840.

### `help!`

**Signature.** Two overloads: `(-> (->))` (nullary) and
`(-> Atom (->))` (unary).
**Arity.** 0 or 1.
**Semantics.** Nullary form: prints documentation for all atoms in
the current module with registered docs. Unary form: prints the
documentation of the specified atom.
**Source reference.** `stdlib.metta` lines 884–931.

### `help-internal!`

**Signature.** Two overloads: `(-> Atom (->))` and
`(-> Symbol (->))`.
**Arity.** 1.
**Semantics.** Private helper used by `help!` to print one entry; the
`Symbol` overload accepts the name form, the `Atom` overload accepts
the atom form.
**Source reference.** `stdlib.metta` lines 891–916.

### `help-space!`, `help-param!`, `for-each-in-atom`, `noreduce-eq`

**Semantics.** Additional helpers used by the `help!` / `get-doc`
pipeline. `for-each-in-atom` iterates a list applying a callback
side-effectively; `noreduce-eq` is a non-reducing equality test.
Defined in `stdlib.metta` lines 932–967.

## 15.8 Conformance tests [N]

`conformance/T06-stdlib/debug-*.metta`, `assert-*.metta`.
