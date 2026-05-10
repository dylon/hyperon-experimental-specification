# §13 — Standard Library: Arithmetic and Math

Arithmetic, Boolean logic, comparisons, and math-library functions.

## 13.1 The `Number` type [N]

MeTTa numbers are represented by a sum type:

```
Number ::= Integer(i64) | Float(f64)
```

- **Integer**: 64-bit two's complement signed.
- **Float**: IEEE 754 double precision (binary64).

The type atom is `Number`. Both integers and floats are `Number`.
Implementations MAY internally subdivide but MUST expose `Number` as
the common type.

Tokenizer registration (§01.6.4):
- `[\-\+]?\d+` → Integer
- `[\-\+]?\d+\.\d+` → Float
- `[\-\+]?\d+(\.\d+)?[eE][\-\+]?\d+` → Float (scientific)

## 13.2 Binary arithmetic: `+`, `-`, `*`, `/`, `%`

Each takes two `Number` arguments and returns a `Number`. When one
argument is Float and the other Integer, the Integer is promoted to
Float. All are applicative (§13.8).

### `+`

**Signature.** `(-> Number Number Number)`
**Arity.** 2
**Meta-type classification.** Pure.
**Evaluation order.** Applicative.
**Kernel elaboration.** Grounded — no MeTTa elaboration.
**Semantics.** Standard addition. Integer+Integer → Integer with
**two's-complement wrapping on overflow** (see §C.7g). When either
operand is Float, the result is Float per IEEE 754 (§13.5.1).
**Non-determinism.** Deterministic.
**Side effects.** None.
**Errors.** Non-`Number` argument →
`(Error (+ a b) IncorrectArgument)` → `NotReducible` after §06.4.3.
**Example [N].** `!(+ 2 3)` → `5`. `!(+ 2 3.5)` → `5.5`.
**Overflow example [N].** `!(+ 9223372036854775807 1)` →
`-9223372036854775808` (silent wrap).
**Conformance tests.** `T06-stdlib/arith-add-*.metta`,
`T06-stdlib/106-integer-overflow-wraps.metta`.
**Source reference.** `lib/src/metta/runner/stdlib/arithmetics.rs`,
`SumOp`.

### `-`

**Signature.** `(-> Number Number Number)`
**Arity.** 2
**Evaluation order.** Applicative.
**Semantics.** Subtraction with same type-promotion rules as `+`.
Integer−Integer: two's-complement **underflow wrap** (see §C.7g).
Float subtraction follows IEEE 754 (including `Inf`, `-Inf`, `NaN`
handling — see §13.5.1).
**Errors.** As for `+`.
**Underflow example [N].** `!(- -9223372036854775808 1)` →
`9223372036854775807` (silent wrap).
**Conformance tests.** `T06-stdlib/arith-sub-*.metta`.

### `*`

**Signature.** `(-> Number Number Number)`
**Arity.** 2
**Evaluation order.** Applicative.
**Semantics.** Multiplication; promotion as for `+`.
Integer*Integer: two's-complement **overflow wrap** (see §C.7g).
Float multiplication follows IEEE 754.
**Errors.** As for `+`.
**Conformance tests.** `T06-stdlib/arith-mul-*.metta`.

### `/`

**Signature.** `(-> Number Number Number)`
**Arity.** 2
**Evaluation order.** Applicative.
**Semantics.** Division.
**Special cases.**
- Integer / 0: `(Error (/ a 0) DivisionByZero)`.
- Float / 0.0: per IEEE 754: `+∞`, `−∞`, or `NaN` (for 0.0/0.0).
- Integer / Integer with non-integer result: truncated toward zero.
**Errors.** `DivisionByZero` on integer divisor zero;
`IncorrectArgument` on non-Number argument.
**Conformance tests.** `T06-stdlib/arith-div-*.metta`.

### `%`

**Signature.** `(-> Number Number Number)`
**Arity.** 2
**Evaluation order.** Applicative.
**Semantics.** Modulo / remainder. For Integer operands, Rust `%`
semantics: truncated division remainder with the **sign of the
dividend** (e.g., `(% -7 3)` → `-1`). For Float operands, Rust `%`
semantics: also truncated remainder with the sign of the dividend
(implemented via `f64::%`, which delegates to `fmod`). This is NOT
IEEE 754 `remainder` — that function uses banker's (even) rounding.
Programs that require IEEE `remainder` semantics must implement
them via `(- a (* b (round-math (/ a b))))` or similar.
**Errors.** Integer `% 0` → `DivisionByZero`.
**Conformance tests.** `T06-stdlib/arith-mod-*.metta`.

## 13.3 Comparison: `<`, `>`, `<=`, `>=`

Each takes two `Number` arguments and returns `Bool`. Mixed-type
comparisons promote Integer to Float.

### `<`, `>`, `<=`, `>=`

**Signature.** `(-> Number Number Bool)`
**Arity.** 2
**Meta-type classification.** Pure.
**Evaluation order.** Applicative.
**Semantics.** Standard IEEE 754 comparison for Float, two's complement
for Integer.
**NaN.** Comparisons involving `NaN` return `False` (per IEEE 754
`unordered` semantics). See §13.5.2 for the normative NaN/Inf
comparison table.

**NaN under `match_atoms_recursively` [N, V6/HE-AUDIT-015].** Pattern matching against an atom containing `NaN` follows IEEE 754: `NaN ≠ NaN` under `eq_gnd`. Therefore a query for an atom containing `NaN` does **not** match its own copy in the space, even via structural equality. This is a behaviour-defining edge case; programs that need to match-by-NaN-bit-pattern must use `is-nan?` predicates rather than direct atom matching. Bisim claims modulo IEEE 754 must quantify away NaN-containing atoms, or restrict to NaN-free domains.
**Errors.** Non-`Number` argument →
`(Error (< a b) IncorrectArgument)` → `NotReducible`.
**Conformance tests.** `T06-stdlib/arith-cmp-*.metta`.
**Source reference.** `arithmetics.rs`, `LessOp`, `GreaterOp`,
`LessEqOp`, `GreaterEqOp`.

## 13.4 Boolean logic: `and`, `or`, `not`, `xor`

All Boolean logic ops are applicative, pure, deterministic, grounded
(no MeTTa kernel elaboration).

### `and`

**Signature.** `(-> Bool Bool Bool)`
**Arity.** 2
**Evaluation order.** Applicative.
**Semantics.** Logical AND: True iff both arguments are True.
**Errors.** If either argument is not Bool:
`(Error (and …) IncorrectArgument)` → `NotReducible`.
**Conformance tests.** `T06-stdlib/bool-and-*.metta`.

### `or`

**Signature.** `(-> Bool Bool Bool)`
**Arity.** 2
**Semantics.** Logical OR: True iff at least one argument is True.
**Conformance tests.** `T06-stdlib/bool-or-*.metta`.

### `not`

**Signature.** `(-> Bool Bool)`
**Arity.** 1
**Semantics.** Logical NOT.
**Conformance tests.** `T06-stdlib/bool-not-*.metta`.

### `xor`

**Signature.** `(-> Bool Bool Bool)`
**Arity.** 2
**Semantics.** Exclusive OR: True iff exactly one argument is True.
**Conformance tests.** `T06-stdlib/bool-xor-*.metta`.

**Source reference.** `arithmetics.rs`, `AndOp`, `OrOp`, `NotOp`, `XorOp`.

## 13.5 Math library

All math-library operations take `Number` arguments. Their behaviour
follows IEEE 754 / `libm` conventions.

### 13.5.1 NaN and infinity in arithmetic [N]

The following table enumerates the normative behaviour of `+`, `-`,
`*`, `/`, `%`, and the math library on `Float` operands involving
`NaN` and `±Inf`. Results are specified up to IEEE 754 exceptions
(which MeTTa does NOT surface as errors — the IEEE result is
returned as a `Number::Float` atom).

| Expression            | Result | Notes                          |
|-----------------------|--------|--------------------------------|
| `(+ Inf Inf)`         | `Inf`  |                                |
| `(+ Inf -Inf)`        | `NaN`  | Indeterminate form             |
| `(+ NaN x)`           | `NaN`  | NaN propagates through all ops |
| `(- Inf Inf)`         | `NaN`  | Indeterminate form             |
| `(- -Inf Inf)`        | `-Inf` |                                |
| `(* Inf 0.0)`         | `NaN`  | Indeterminate form             |
| `(* Inf 2.0)`         | `Inf`  |                                |
| `(* -Inf 2.0)`        | `-Inf` |                                |
| `(/ 1.0 0.0)`         | `Inf`  | Positive Float div by zero     |
| `(/ -1.0 0.0)`        | `-Inf` | Negative Float div by zero     |
| `(/ 0.0 0.0)`         | `NaN`  | 0/0 indeterminate              |
| `(/ Inf Inf)`         | `NaN`  |                                |
| `(sqrt-math -1.0)`    | `NaN`  | Domain error                   |
| `(log-math -1.0)`     | `NaN`  | Domain error                   |
| `(log-math 0.0)`      | `-Inf` |                                |
| `(pow-math 0.0 0.0)`  | `1.0`  | IEEE 754 convention            |
| `(pow-math 0.0 -1.0)` | `Inf`  | Pole                           |

**Programs requiring IEEE 754 exception signaling MUST check with
`isnan-math` and `isinf-math` (§13.5).** The runtime does NOT raise
`Error` atoms for these cases; they are simply returned as `Float`
atoms.

### 13.5.2 NaN and infinity in comparisons [N]

For `<`, `>`, `<=`, `>=`, `==`:

| Comparison                                              | Result  |
|---------------------------------------------------------|---------|
| `(== NaN NaN)`                                          | `False` |
| `(< NaN x)` / `(> NaN x)` / `(<= NaN x)` / `(>= NaN x)` | `False` |
| `(< x NaN)` / `(> x NaN)` / `(<= x NaN)` / `(>= x NaN)` | `False` |
| `(== Inf Inf)`                                          | `True`  |
| `(== -Inf -Inf)`                                        | `True`  |
| `(< -Inf Inf)`                                          | `True`  |
| `(< x Inf)` for finite `x`                              | `True`  |
| `(> x -Inf)` for finite `x`                             | `True`  |

**NaN equality caveat [N].** Because `(== NaN NaN)` returns `False`,
a variable bound to `NaN` cannot be "found again" by `==`-based
equality queries. This is a direct IEEE 754 consequence and is NOT
considered a bug. Programs that need to compare NaN-containing
values for structural identity should use the stdlib `=alpha`
(§15.4) or direct atom equality via pattern-matching.

**Source display of `NaN`/`Inf`.** See §1.6.5 for the note that
`NaN`, `Inf`, `-Inf` do not have source-level syntax. They are
Display'd (§18.4.5) by the grounded `Number` atom as **`NaN`**
(capital `N`, capital `N`), `inf`, and `-inf` — the exact Display
form produced by HE is obtained via Rust's `{:?}` (Debug)
formatter applied to `f64`. Earlier drafts of this spec incorrectly
listed the NaN form as `"nan"` (lowercase). Bisimilarity tests that
compare stdout/stderr byte-for-byte must use the capital form.
These strings do NOT round-trip through the parser — attempting
to parse them yields a symbol, not a `Number`. Programs that print
and re-parse numeric values must handle this discrepancy.

### `pow-math`

**Signature.** `(-> Number Number Number)`
**Arity.** 2
**Evaluation order.** Applicative.
**Semantics.** `base^exponent`, IEEE 754. The result is **always
Float**, regardless of input variants — both arguments are promoted
to f64 and `f64::powf` is invoked. (spec-3.0.4: Aligned with MeTTa
HE's actual implementation which converts to f64 universally. An
earlier spec draft proposed Integer preservation when both inputs
were Integer with a small exponent, but this was not implemented in
HE and overcomplicated the semantics relative to IEEE 754
conventions.) Programs that need integer exponentiation should
either accept the Float result and round, or use a custom op.
**Errors.** `pow-math` does not raise integer-specific errors;
overflow is signaled per IEEE 754 (returns Inf or -Inf).
**Conformance tests.** `T06-stdlib/math-pow-*.metta`.

### `sqrt-math`

**Signature.** `(-> Number Number)`
**Semantics.** Square root. Result is always `Number::Float`
(computed via `f64::sqrt`), even for Integer inputs. `sqrt(-x) = NaN`
for `x > 0`.

### `abs-math`

**Signature.** `(-> Number Number)`
**Semantics.** Absolute value. Preserves Integer/Float variant.

### `log-math`

**Signature.** `(-> Number Number Number)`
**Semantics.** `log_base(input)`. Result is always `Number::Float`
(computed via `f64::log`).

### `trunc-math`, `ceil-math`, `floor-math`, `round-math`

**Signature.** `(-> Number Number)`
**Semantics.** Standard IEEE 754 rounding. Result variant tracks
input: Integer input → Integer output (no-op); Float input → Float
output with the selected rounding applied.

### `sin-math`, `cos-math`, `tan-math`

**Signature.** `(-> Number Number)`
**Semantics.** Standard trig; argument in radians. Result is always
`Number::Float`.

### `asin-math`, `acos-math`, `atan-math`

**Signature.** `(-> Number Number)`
**Semantics.** Standard inverse trig. Result is always
`Number::Float`. Out-of-domain inputs (e.g. `asin(2.0)`) yield `NaN`.

**Note on return types [N].** Earlier spec drafts declared the above
math operations with return type `Float`. HE's actual declared return
type is `Number`; the result *value* is a `Number::Float` for all
transcendental functions (`sqrt-math`, `log-math`, `sin-math`,
`cos-math`, `tan-math`, `asin-math`, `acos-math`, `atan-math`) and
preserves the input variant for `abs-math`, `trunc-math`,
`ceil-math`, `floor-math`, `round-math`. Programs that rely on
declared signature matching against `Float` will fail; use `Number`
with a runtime `isnan-math` / `isinf-math` / explicit cast for
finer-grained checks.

### `isnan-math`, `isinf-math`

**Signature.** `(-> Number Bool)`
**Semantics.** Test for NaN or Infinity. For Integer arguments always
`False`.

### `PI`

**Signature.** `(-> Number)`
**Arity.** 0 (nullary grounded constant).
**Kernel elaboration.** Grounded constant; returns `Number::Float(f64::consts::PI)`.
**Value.** `3.14159265358979323846…` (machine precision `f64`).
**Conformance tests.** `T06-stdlib/math-pi.metta`.

### `EXP`

**Signature.** `(-> Number)`
**Arity.** 0 (nullary grounded constant).
**Kernel elaboration.** Grounded constant; returns `Number::Float(f64::consts::E)`.
**Value.** `2.71828182845904523536…`.
**Conformance tests.** `T06-stdlib/math-exp.metta`.

**Source reference.** `lib/src/metta/runner/stdlib/math.rs`.

## 13.6 Numeric equality via `==` [N]

`==` on two `Number`s returns `True` iff both represent the same
numeric value (with integer/float coercion). Specifically:

- `(== 1 1)` → `True`
- `(== 1.0 1)` → `True` (Integer promoted to Float for comparison)
- `(== NaN NaN)` → `False` (per IEEE 754)

## 13.7 Error atoms [N]

| Error                                              | Produced by              |
|----------------------------------------------------|--------------------------|
| `(Error (/ a 0) DivisionByZero)`                   | Integer division by zero |
| `(Error (% a 0) DivisionByZero)`                   | Integer modulo zero      |
| `(Error (+ a b) IncorrectArgument)`                | Argument type not Number |
| `(Error (and …) IncorrectArgument)`                | Argument type not Bool   |
| `(Error (pow-math a e) UnsignedIntegerIsExpected)` | Int exp too large        |

## 13.8 Evaluation order [N]

All arithmetic and math ops are applicative: they evaluate both
arguments before computing. (The top-level interpreter evaluates
arguments before calling the grounded op; §07.5.)

## 13.9 Conformance tests [N]

`conformance/T06-stdlib/arith-*.metta`, `math-*.metta`.
