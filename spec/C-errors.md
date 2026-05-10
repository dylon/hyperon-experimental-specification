# Appendix C — Error Taxonomy

**Normative.** This appendix catalogues every `Error` atom pattern
produced by a conforming implementation. Each entry gives the pattern,
where it is produced, and the section of this spec that defines it.

## C.1 `Error` expression shape [N]

All errors are expressions of one of two shapes:

```
(Error <original-atom> <message-atom>)                    ; 3-element
(Error <original-atom> <code-atom> <message-atom>)         ; 4-element
```

Both shapes have head `Error` (a symbol, §B.3).

`<original-atom>` is the atom that was being evaluated when the error
occurred. `<code-atom>` is a short classifying symbol (see §C.2–§C.9).
`<message-atom>` is a human-readable symbol or string.

### C.1.1 Decision rule: 3-element vs 4-element shape [N]

Conforming implementations SHOULD choose the error shape by the
following rules:

- **4-element form** `(Error <atom> <code> <message>)`. Use when a
  distinct, machine-parseable **code atom** is appropriate:
  - The error is one of the structured kernel errors with an
    established code (`BadType`, `BadArgType`,
    `IncorrectNumberOfArguments`, `StackOverflow`, `NoReturn`).
  - The error is a known runtime error with a stdlib-wide code
    symbol (`DivisionByZero`, `UnsignedIntegerIsExpected`,
    `RangeIsEmpty`, `IncorrectArgument`, `ServiceNotAvailable`,
    `ServiceNotRegistered`).
  - The error is produced by a grounded op that wants to enable
    machine dispatch via `if-error` (§11.7) — the code atom is
    what the branch predicate pattern-matches on.

- **3-element form** `(Error <atom> <message>)`. Use when:
  - The error is an opaque/custom runtime error from a grounded op
    whose message text conveys all the information.
  - The error does not fit an existing code taxonomy and no new
    code is being standardised.

**Code atoms MUST be symbols** (not strings, not expressions).
Message atoms MAY be symbols or strings; implementations SHOULD
prefer symbols for short classifying messages and strings for
human-readable multi-word explanations.

**Consistency [N].** When the same semantic error is produced by
multiple code paths, conforming implementations MUST use a
consistent shape and code across all those paths. Implementations
MUST NOT emit a 3-element form in one code path and a 4-element
form (with the same logical error) in another — that would violate
bisimilarity (§19).

**Historical 3-element runtime errors [I].** HE currently emits
several stdlib errors in 3-element form with string messages
(e.g., file I/O errors — see §C.9 table). These are retained for
backward compatibility; future revisions of this spec may migrate
them to 4-element form with a dedicated code atom. Programs that
pattern-match on error messages SHOULD prefer code atoms over
message text to remain portable across minor revisions.

## C.2 `BadType` [N]

```
(Error <atom> (BadType <expected-type> <actual-type>))
```

Produced by: `type_cast` (§07.3) when the atom's actual type does not
match the expected type.

## C.3 `BadArgType` [N]

```
(Error <atom> (BadArgType <idx> <expected-type> <actual-type>))
```

Produced by:
- `check_argument_type` in `check_if_function_type_is_applicable`
  (§07.9) when argument at position `idx` (0-based) does not match
  the expected type.
- `change-state!` (§14.5) when the new-value argument's type does not
  match the state monad's wrapped type (idx = 2, expected = wrapped
  type, actual = synthesized type).

## C.4 `IncorrectNumberOfArguments` [N]

```
(Error <atom> IncorrectNumberOfArguments)
```

Produced by: `check_if_function_type_is_applicable` (§07.9) when the
expression's arity (excluding the head) does not match the function
type's declared arity.

## C.5 `StackOverflow` [N]

```
(Error <atom> StackOverflow)
```

Produced by: kernel (§06.3.3) when the plan's stack depth at a
`(metta …)` step exceeds the configured `max-stack-depth` pragma.

## C.6 `NoReturn` [N]

```
(Error <enclosing-call-atom> NoReturn)
```

Produced by: kernel's `function_ret` (§06.10.2) when a `function`'s
body produces a non-`return` terminal value.

## C.7 Runtime errors [N]

```
(Error <call-atom> <message-symbol>)
```

Produced by: kernel's `eval` (§06.4.2) when a grounded op returns
`Err(ExecError::Runtime(msg))`. The message is the symbol form of the
grounded op's error message.

## C.7a `DivisionByZero` [N]

```
(Error (/ a 0) DivisionByZero)
(Error (% a 0) DivisionByZero)
```

Produced by: `/` (§13.2) and `%` (§13.2) when the divisor is the
`Number::Integer(0)` atom. The code atom is the symbol `DivisionByZero`.

**Float divisor.** `Float / 0.0` does NOT raise this error; it returns
the IEEE 754 result (`+∞`, `-∞`, or `NaN` for `0.0 / 0.0`) as a
`Number::Float` atom per §13.2.

**Source reference.** `lib/src/metta/runner/stdlib/arithmetics.rs`,
`DivOp`.

## C.7b `UnsignedIntegerIsExpected` [N]

```
(Error (pow-math a e) UnsignedIntegerIsExpected)
(Error (pragma! max-stack-depth n) UnsignedIntegerIsExpected)
```

Produced by: (1) `pow-math` (§13.5) when both arguments are `Integer`
but the exponent does not fit in `u32` (i.e., is negative or exceeds
`u32::MAX`); (2) `pragma!` (§9.8.1) when the `max-stack-depth` key is
given a negative `Number` value.

**Note.** HE's `pow-math` message text at runtime is the string
`"power argument is too big, try using float value"` rather than the
symbolic code `UnsignedIntegerIsExpected`; the code-atom form in the
spec is the **normative** shape. Programs that pattern-match on the
raw message text are not portable (see §13.5 and §E.9).

**Source reference.** `lib/src/metta/runner/stdlib/math.rs`, `PowMathOp`
and `lib/src/metta/runner/stdlib/core.rs`, `PragmaOp`.

## C.7c `RangeIsEmpty` [N]

```
(Error (random-int rng s e) RangeIsEmpty)
(Error (random-float rng s e) RangeIsEmpty)
```

Produced by: `random-int` and `random-float` (§17.1) when the
half-open interval `[start, end)` is empty (`start ≥ end`).

**Source reference.** `lib/src/metta/runner/builtin_mods/random.rs`.

## C.7d `IncorrectArgument` [N]

Two distinct but related uses:

1. **As an `ExecError` variant.** A grounded op's `execute` method
   returning `Err(ExecError::IncorrectArgument)` is kernel-mapped to
   `NotReducible` (§06.4.3), NOT to an `Error` atom. The call site is
   preserved as-is for another reduction attempt.

2. **As an error-code atom.** Several stdlib ops and the kernel shape
   checks produce an error expression of the form

   ```
   (Error <call-atom> IncorrectArgument)
   ```

   after the call fails to match its declared shape or its argument
   types. Examples: `+`, `-`, `*`, `/`, `<`, `>`, `and`, `or`, `not`,
   `sort-strings`, `format-args`, space operations with non-`SpaceType`
   first arguments, `sealed` with non-`Expression` first argument,
   `superpose` with non-`Expression` argument.

Both uses share the symbol `IncorrectArgument` as the code atom; they
differ only in whether the call resolves to `NotReducible` (case 1) or
to an `Error` atom (case 2). Implementations SHOULD choose case 2 when
the shape failure is clearly user-facing, and case 1 when the op
simply does not apply to the given arguments (e.g., because of a
custom matcher deciding).

**Source reference.** `hyperon-atom/src/lib.rs` — `ExecError` enum.
Representative stdlib producers: `lib/src/metta/runner/stdlib/` —
grounded op implementations.

## C.7e `ServiceNotAvailable` [N]

```
Preferred (4-element, spec):
  (Error (<das-op> …) ServiceNotAvailable)

HE 0.2.10 (3-element, message-prefix — §E.9.2):
  (Error (<das-op> …) "ServiceNotAvailable: <service-name>")
```

Produced by: DAS module operations (§17.4) when the target DAS
service has been registered but is not currently reachable (e.g.,
the network connection to the service is down, the service process
is not running, or a handshake has failed).

Conforming implementations SHOULD emit the 4-element code-atom form,
in which case `ServiceNotAvailable` is a symbol atom of type
`ErrorDescription` (§C.10.1). HE 0.2.10 emits the 3-element form
with the code name as a string prefix inside the message; this is a
tracked bug (§E.9.2 item N) and may be fixed in a later HE release.
Portable code matching on this error SHOULD use `if-error` for
existence detection and match the message text only as a fallback.

**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs:306`.

## C.7f `ServiceNotRegistered` [N]

```
Preferred (4-element, spec):
  (Error (<das-op> …) ServiceNotRegistered)

HE 0.2.10 (3-element, message-prefix — §E.9.2):
  (Error (<das-op> …) "ServiceNotRegistered: <service-name>")
```

Produced by: DAS module operations (§17.4) when the target DAS
service has NOT been registered (e.g., the caller invoked a DAS
operation before calling `new-das!` or before completing service
registration).

Conforming implementations SHOULD emit the 4-element code-atom form.
HE 0.2.10 emits the 3-element form with a string-prefix; same
tracked bug as `ServiceNotAvailable` above (§E.9.2 item N).

**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs:312`.

## C.7g Integer overflow disposition [N]

Integer arithmetic operations on the `Number::Integer(i64)` variant
(`+`, `-`, `*`) that overflow or underflow the `i64` range MUST
produce a silent **two's-complement wrap-around result**. No Error
atom is produced.

Formally, for each of `+`, `-`, `*`:

```
Integer(a) <op> Integer(b)  →  Integer((a as wrapping_i64) <op>
                                        (b as wrapping_i64))
```

Examples:

- `(+ 9223372036854775807 1)` → `-9223372036854775808` (wraps).
- `(- -9223372036854775808 1)` → `9223372036854775807` (wraps).
- `(* 10000000000 10000000000)` → wraps to a large negative number.

**Rationale [I].** Silent wrapping matches Rust's `i64`
default-arithmetic behaviour (`std::ops::Add`, `::Sub`, `::Mul`)
and HE's implementation. Programs requiring overflow detection
SHOULD work in `Float` (which underflows to `±Inf`) or implement
explicit saturating/checked arithmetic at the MeTTa level.

**Non-integer operands.** When one or both operands are `Float`,
the operation promotes to `Float` (§13.2 promotion rules) and
IEEE 754 semantics apply; overflow yields `Inf` or `-Inf` rather
than wrapping.

**Source reference.** `lib/src/metta/runner/stdlib/arithmetics.rs`,
`SumOp::execute`, `SubOp::execute`, `MulOp::execute`.

## C.7h `SubProfileManifestConflict` [N]

```
(Error (pragma! sub-profile <value>) SubProfileManifestConflict)
```

Produced by: `pragma!` (§9.8.1) when a setter form
`(pragma! sub-profile <value>)` is given a `<value>` that does not
match the conformance-manifest-declared sub-profile (§21.14 Q1,
§20.4). The read-only form `(pragma! sub-profile)` (no `<value>`)
never produces this error; it always succeeds and returns the
declared sub-profile symbol.

**Rationale [I].** The sub-profile is declared by the conformance
manifest before any program executes (§21.14 Q1 resolution). A
program attempting to change the declared sub-profile at runtime
is a manifest/program disagreement and MUST be refused. The
read-only form exists so programs can query their runtime
sub-profile for behavioural adaptation.

## C.7i `CircularImport` [N]

```
(Error (import! <target> <name>) CircularImport)
```

Produced by: `import!` (§9.6) when loading `<name>` would form a
cycle in the module dependency graph — i.e., `<name>` is already
in the ancestor chain of the current module (§9.2.1b, §9.3).

Conforming implementations MUST emit this 4-element form when
cycle detection triggers. Previously, some implementations emitted
a 3-element form with a human-readable message; the 4-element
form with the code atom `CircularImport` is now normative to
enable programmatic cycle-detection via pattern matching.

**Source reference.** `lib/src/metta/runner/pkg_mgmt/catalog.rs:35`
(HE TODO, see §E.9.2 item G).

## C.7j `NetworkUnreachable` [N, spec-3.0]

```
Preferred (4-element, spec):
  (Error (<das-op> …) NetworkUnreachable)

Optional (4-element with details):
  (Error (<das-op> …) NetworkUnreachable <details-atom>)
```

Produced by: DAS module operations (§17.4) and the `das-barrier!`
primitive (§21.13.5) when the local replica cannot reach one or more
peers within the implementation-defined timeout. Distinguishes
**reachability** failures (covered by `NetworkUnreachable`) from
**registration** failures (covered by `ServiceNotRegistered`, §C.7f)
and **service-state** failures (covered by `ServiceNotAvailable`,
§C.7e).

Conforming implementations MUST emit the 4-element code-atom form
when the failure is genuinely a network-level reachability problem
(timeout, unreachable host, broken connection, peer set
incomplete). The optional `<details-atom>` MAY carry a string with
an implementation-specific diagnostic (e.g., the unreachable peer's
endpoint string); programs SHOULD NOT depend on the details
content.

The code atom `NetworkUnreachable` is a symbol of type
`ErrorDescription` (§C.10.1).

**Distinction from `ServiceNotAvailable`.** `ServiceNotAvailable`
(§C.7e) is produced when the **service** is registered but
not currently operational at the protocol level (e.g., service
shutdown, handshake failure). `NetworkUnreachable` is produced
when the **transport** itself fails (e.g., TCP timeout, no route
to host). A spec-conformant DAS implementation MUST distinguish
these conditions; emitting `NetworkUnreachable` for a service-level
failure is a conformance bug.

**Source reference.** Spec-3.0 introduces this error code alongside
the `das-barrier!` primitive (§21.13.5). HE 0.2.10 does not implement
DAS-MT and therefore cannot produce this error. A future HE release
implementing the `das-mt` Cargo feature MUST produce this code per
the rules above.

## C.7k `BadDasParam` [N, spec-3.0.5]

```
Preferred (4-element, spec):
  (Error (das-set-param! …) BadDasParam <key-symbol>)
```

Produced by: `das-set-param!` (§17.4) when `<key-symbol>` is not a
recognized DAS parameter key. The `<key-symbol>` MUST be the exact
key symbol the caller supplied, so introspection can trivially
recover it.

Conforming implementations SHOULD emit the 4-element form. HE 0.2.10
emits a 3-element message-prefix form
`(Error (das-set-param! …) "DAS Param '<name>' does not exist")`;
this divergence is tracked at §E.9.2(Y) and is permitted under §C.1.1
because the program-observable error semantics are equivalent (both
forms terminate the directive with an Error atom citing the offending
key).

The code atom `BadDasParam` is a symbol of type `ErrorDescription`
(§C.10.1).

**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs:357-361`.

## C.8 Shape errors [N]

For each kernel instruction, when its argument count or shape is
wrong, an error of the form

```
(Error <whole-atom> <msg-symbol>)
```

is produced. The message text follows a consistent template per
instruction:

| Instruction      | Message template                                                    |
|------------------|---------------------------------------------------------------------|
| `eval`           | `"expected: (eval <atom>), found: …"`                               |
| `evalc`          | `"expected: (evalc <atom> <space>), found: …"`                      |
| `chain`          | `"expected: (chain <nested> (: <var> Variable) <templ>), found: …"` |
| `unify`          | `"expected: (unify <atom> <pattern> <then> <else>), found: …"`      |
| `cons-atom`      | `"expected: (cons-atom <head> (: <tail> Expression)), found: …"`    |
| `decons-atom`    | `"expected: (decons-atom (: <expr> Expression)), found: …"`         |
| `function`       | `"expected: (function (: <body> Expression)), found: …"`            |
| `collapse-bind`  | `"expected: (collapse-bind <atom>), found: …"`                      |
| `superpose-bind` | `"expected: (superpose-bind (: <collapsed> Expression)), found: …"` |
| `metta`          | `"expected: (metta atom type space), found: …"`                     |
| `context-space`  | `"expected: (context-space), found: …"`                             |
| `call-native`    | `"expected: (call-native func args), found: …"`                     |

The actual surfaced atom `<whole-atom>` is the offending expression;
the `…` is replaced by its pretty-printed form.

Implementations SHOULD produce messages matching these templates to
maximize bisimilarity. Implementations MAY vary the wording; conformance
tests MUST NOT depend on specific message text unless marked
`implementation-specific`.

## C.9 Stdlib-generated errors [N]

| Error pattern                                                                          | Produced by                                 |
|----------------------------------------------------------------------------------------|---------------------------------------------|
| `(Error (car-atom …) "car-atom expects a non-empty expression as an argument")`        | §12.2 `car-atom` on empty input             |
| `(Error (cdr-atom …) "cdr-atom expects a non-empty expression as an argument")`        | §12.2 `cdr-atom` on empty input             |
| `(Error (let* …) "List of (<pattern> <atom>) pairs is expected as a second argument")` | §11.3 `let*` on malformed input             |
| `(Error (atom …) <BadArgType…>)`                                                       | Various type-checks by grounded ops         |
| `(Error (/ a 0) DivisionByZero)`                                                       | §13.2 integer division by zero              |
| `(Error (% a 0) DivisionByZero)`                                                       | §13.2 integer modulo zero                   |
| `(Error (random-int …) RangeIsEmpty)`                                                  | §17.1 RNG with empty range                  |
| `(Error (random-float …) RangeIsEmpty)`                                                | §17.1 RNG with empty range                  |
| `(Error (pow-math …) UnsignedIntegerIsExpected)`                                       | §13.5 `pow-math` with out-of-range exponent |
| `(Error (pragma! max-stack-depth <n>) UnsignedIntegerIsExpected)`                      | §9.8 `pragma!` with negative stack depth    |
| `(Error (assertEqual …) <diff-description>)`                                           | §15.5 assertion failure                     |
| `(Error (assertEqualToResult …) <diff-description>)`                                   | §15.5 assertion failure                     |
| `(Error (assertAlphaEqual …) <diff-description>)`                                      | §15.5 α-assertion failure                   |
| `(Error (assertIncludes …) <diff-description>)`                                        | §15.5 inclusion assertion failure           |
| `(Error (first-from-pair …) "incorrect pair format")`                                  | §11 helper on non-pair input                |
| `(Error (let* …) "<text>")`                                                            | §11.3 malformed let*                        |
| `(Error (size-atom …) <text>)`                                                         | §12.4 on non-expression                     |
| `(Error (index-atom …) "Index is out of bounds")`                                      | §12.4 out-of-bounds index                   |
| `(Error (min-atom …) "<text>")`                                                        | §12.8 on empty or non-numeric               |
| `(Error (max-atom …) "<text>")`                                                        | §12.8 on empty or non-numeric               |
| `(Error (file-open! …) "Failed to open file with provided path=… and options=…")`      | §17.2 `file-open!` on OS error              |
| `(Error (file-read-to-string! …) "Failed to read file contents: …")`                   | §17.2 `file-read-to-string!`                |
| `(Error (file-read-exact! …) "Read exact failed: …")`                                  | §17.2 `file-read-exact!`                    |
| `(Error (file-get-size! …) "Get size failed: …")`                                      | §17.2 `file-get-size!`                      |
| `(Error (new-das! …) "ServiceNotAvailable: <msg>")`                                    | §17.4 DAS on unreachable service (3-elem, message-prefixed) |
| `(Error (das-service-status! …) "ServiceNotRegistered: <name>")`                       | §17.4 DAS op on unknown service (3-elem, message-prefixed)  |
| `(Error (das-set-param! …) "DAS Param '<name>' does not exist")`                       | §17.4 `das-set-param!` on unknown key (HE 3-elem; spec-3.0.5 §C.7k prefers 4-elem `BadDasParam`) |
| `(Error (das-set-param! …) BadDasParam <key-symbol>)`                                  | §17.4 `das-set-param!` on unknown key (preferred 4-element form, §C.7k) |
| `(Error (das-set-param! …) "das-set-param! expects an expression with two arguments: key and value …")` | §17.4 `das-set-param!` malformed pair |
| `(Error (das-helpers! …) "Helper function <name> not found")`                          | §17.4 `das-helpers!` unknown sub-op (spec-3.0.5 corrects earlier "NotReducible" claim) |
| `(Error (das-set-param! …) "BadDasParam value: <parse-error>")`                        | §17.4 `das-set-param!` unparseable value (spec-3.0.6 normative; HE 0.2.10 panics — see §E.9.2(CC)) |
| `(Error (das-get-params! <args…>) "das-get-params! expects no arguments")`             | §17.4 `das-get-params!` strict-arity rejection (spec-3.0.6) |
| `(Error (git-module! …) "git-module! expects a URL; use quotes if needed")`            | §9.13 `git-module!` non-string first arg    |
| `(Error (import! …) "import! destination argument must be a symbol atom naming a new space, or &self. Found: …")` | §9.6 `import!` invalid destination |
| `(Error (catalog-list! …) "no catalog(s) identified by \"<name>\"")`                   | §17.5 `catalog-list!` unknown catalog       |
| `(Error (register-module! …) "register-module! expects a file system path; …")`        | §9.12 `register-module!` on non-string      |
| `(Error (git-module! …) "git-module! error extracting module name from URL")`          | §9.13 `git-module!` on malformed URL        |
| `(Error (import! …) "import! expects a destination &space and a module name …")`       | §9.6 `import!` on malformed arguments       |
| `(Error (pragma! …) "pragma! expects key and value as arguments")`                     | §9.8 `pragma!` arity error                  |
| `(Error (pragma! …) "pragma! expects symbol atom as a key")`                           | §9.8 `pragma!` non-symbol key               |
| `(Error (trace! …) "trace! expects two atoms as arguments")`                           | §15.2 `trace!` arity error                  |
| `(Error (=alpha …) "=alpha expects two atoms as arguments: actual and expected")`      | §15.4 `=alpha` arity error                  |

## C.10 `ErrorType` and `ErrorDescription` [N]

Two stdlib-declared type atoms are associated with errors.

**`ErrorType`.** An atom of the form `(Error …)` has type
`ErrorType`. This is a declared type via `(: ErrorType Type)` at
`stdlib.metta:10`. The type does not appear in function
signatures typically; it's a marker for introspection.

**`ErrorDescription`.** The type of error-code constructors that
produce the middle slot of a 4-element `Error` expression.
Conforming implementations MUST ensure the declaration
`(: ErrorDescription Type)` is in scope after stdlib import. The
built-in error-code constructors have declared codomain
`ErrorDescription`:

```
(: BadType                     (-> Type Type ErrorDescription))
(: BadArgType                  (-> Number Type Type ErrorDescription))
(: IncorrectNumberOfArguments  ErrorDescription)
```

**Relationship.** `ErrorType` is the type of a complete `(Error …)`
expression; `ErrorDescription` is the type of its code sub-atom.
The kind-level declaration `(: ErrorDescription Type)` MUST appear
in the module initialisation so that the constructor signatures
type-check. A future consolidation MAY make `ErrorDescription <:
ErrorType` or merge the two; the current spec keeps them distinct
because the built-in constructors' signatures keep them distinct.

### C.10.1 Complete roster of error-code declarations [N]

The following error-code atoms appear in 4-element Error forms
throughout the spec and MUST be declared with codomain
`ErrorDescription` in stdlib. Conforming implementations MUST
provide these declarations so that programs which type-check error
constructors succeed:

```
; Top-level interpreter (§07, §C.2–C.4)
(: BadType                       (-> Type Type ErrorDescription))
(: BadArgType                    (-> Number Type Type ErrorDescription))
(: IncorrectNumberOfArguments    ErrorDescription)

; Kernel (§06.3.3, §06.10.2, §C.5, §C.6)
(: StackOverflow                 ErrorDescription)
(: NoReturn                      ErrorDescription)

; Runtime errors (§C.7)
(: DivisionByZero                ErrorDescription)
(: UnsignedIntegerIsExpected     ErrorDescription)
(: RangeIsEmpty                  ErrorDescription)
(: IncorrectArgument             ErrorDescription)

; Module / concurrency errors (§C.7h, §C.7i)
(: CircularImport                ErrorDescription)
(: SubProfileManifestConflict    ErrorDescription)

; DAS errors — per §17.4 and T3.44, HE emits these as message
; prefixes in 3-element Errors rather than 4-element code atoms.
; Implementations promoting DAS errors to 4-element form SHOULD also
; declare these:
(: ServiceNotAvailable           ErrorDescription)
(: ServiceNotRegistered          ErrorDescription)

; DAS transport-level errors (spec-3.0, §C.7j) — required for
; conformant implementations of das-barrier! (§21.13.5):
(: NetworkUnreachable            ErrorDescription)

; DAS parameter errors (spec-3.0.5, §C.7k) — required when
; das-set-param! emits the preferred 4-element BadDasParam form:
(: BadDasParam                   ErrorDescription)
```

HE 0.2.10 omits several of these declarations (only the top-level
interpreter codes are currently declared). This is tracked as
§E.9.2(K), which is broadened in spec-2.2 to cover the complete
roster above. Implementations deriving from HE's stdlib SHOULD add
the missing declarations near the `(: ErrorType Type)` entry.

**Implementation note — HE gap [I].** HE `0.2.10`'s
`stdlib.metta` does NOT currently contain
`(: ErrorDescription Type)`; its error-constructor signatures
therefore reference an undeclared type. The spec is authoritative:
conforming implementations MUST provide the declaration. HE's
discrepancy is tracked at §E.9.2(K). Implementors deriving from
HE's stdlib MUST add the declaration (typically next to
`(: SpaceType Type)` at `stdlib.metta:13`).

## C.11 Error propagation semantics [N]

- In the kernel (§06), error atoms are propagated as **data**: they
  reach the finished list as-is.
- In the top-level interpreter (§07), error-propagation is nuanced:
  - An error in a sub-evaluation may be short-circuited if the caller
    offers an alternative interpretation (error-preferring semantics,
    §07.4.1).
  - `if-error` (§11.7) can be used to branch on error presence.
  - `return-on-error` (§11.7) propagates errors through `chain`-based
    sequencing.

## C.12 Non-error special atoms [N]

- `Empty` — not an error; indicates "drop this branch". §06.2.
- `NotReducible` — not an error; indicates "cannot reduce further,
  return unchanged". §06.2.
- `()` — the unit atom; not an error; the canonical result of
  side-effect-only operations. Its type is the one-child expression
  `(->)` (the unit type). See §03.5, §8.1c.

None of these have `ErrorType` and none of them propagate as errors
do.

## C.13 Conformance tests [N]

Every entry in this catalogue has a corresponding test under
`conformance/T04-kernel/` (for kernel errors) or
`conformance/T06-stdlib/` (for stdlib errors).
