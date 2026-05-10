# Appendix B — Reserved Symbols

This appendix is **normative**. Every symbol listed here MUST have the
semantics specified in the cited section of this document. Implementations
MAY register additional symbols through the tokenizer / module mechanism,
but MUST NOT redefine any symbol in this catalogue.

## B.1 Kernel instruction symbols

These symbols name the 13 minimal-MeTTa kernel instructions. Their semantics
are given by the small-step SOS in §06.

| Symbol           | Arity | Section | Short description                                |
|------------------|-------|---------|--------------------------------------------------|
| `eval`           | 1     | §06.4   | Evaluate an atom one step                        |
| `evalc`          | 2     | §06.5   | Evaluate in a specified space                    |
| `chain`          | 3     | §06.6   | Sequence: evaluate, bind, substitute             |
| `unify`          | 4     | §06.7   | Match-and-branch                                 |
| `cons-atom`      | 2     | §06.8   | Prepend head to tail                             |
| `decons-atom`    | 1     | §06.9   | Split non-empty expression into head, tail       |
| `function`       | 1     | §06.10  | Enter function context; evaluate to `return`     |
| `return`         | 1     | §06.10  | Exit nearest enclosing `function`                |
| `collapse-bind`  | 1     | §06.11  | Collect all alternatives with their bindings     |
| `superpose-bind` | 1     | §06.12  | Expand a collapsed result back into alternatives |
| `metta`          | 3     | §06.13  | Invoke Rust-implemented interpreter              |
| `call-native`    | ≥ 2   | §06.14  | Call a Rust function from within a plan          |
| `context-space`  | 0     | §06.15  | Reify the currently-evaluating space             |

## B.2 Type-level symbols

These symbols appear in type declarations and type-checking rules. See §08.

| Symbol                 | Role                                                 | Section         |
|------------------------|------------------------------------------------------|-----------------|
| `:`                    | Type-assertion constructor `(: atom type)`           | §02.5, §08      |
| `:<`                   | Subtype declaration `(:< sub super)`                 | §08.4           |
| `=`                    | Equality / function-body declaration `(= head body)` | §02.6, §07, §10 |
| `->`                   | Function type constructor `(-> A₁ … Aₙ R)`           | §08.3           |
| `(->)`                 | Unit type — one-child expression of the arrow symbol | §8.1c           |
| `%Undefined%`          | Default/top type                                     | §08.5           |
| `Type`                 | Kind of types                                        | §08.1a          |
| `Atom`                 | Meta-type: all atoms                                 | §08.6           |
| `Symbol`               | Meta-type: symbol atoms only                         | §08.6           |
| `Variable`             | Meta-type: variable atoms only                       | §08.6           |
| `Expression`           | Meta-type: expression atoms only                     | §08.6           |
| `Grounded`             | Meta-type: grounded atoms only                       | §08.6           |
| `Number`               | Type of numeric literals (integer and float)         | §13             |
| `Bool`                 | Type of Boolean values (`True`, `False`)             | §11.4           |
| `String`               | Type of default string grounded atoms                | §16             |
| `SpaceType`            | Type of atomspaces                                   | §05.4           |
| `DistributedSpace`     | Sub-type of `SpaceType`; eventually-consistent       | §5.4.1, §21.3.1 |
| `ErrorType`            | Type associated with `Error` expressions             | §08.8, §C       |
| `ErrorDescription`     | Codomain of `BadType`/`BadArgType`/... constructors  | §08.8, §C.10    |
| `StateMonad`           | Parametric type constructor `(-> Type Type)`         | §14.5, §8.1b    |
| `RandomGenerator`      | Type of RNG grounded atoms                           | §17.1, §8.1b    |
| `FileHandle`           | Type of open-file grounded atoms                     | §17.2, §8.1b    |
| `ThreadHandle`         | Parametric type constructor `(-> Type Type)` for thread handles (sub-profile MT) | §21.13.1, §8.1b |
| `DocDescription`       | Documentation DSL — description wrapper              | §15.6.1         |
| `DocParameters`        | Documentation DSL — parameters list wrapper          | §15.6.1         |
| `DocParameter`         | Documentation DSL — one parameter wrapper            | §15.6.1         |
| `DocParameterInformal` | Documentation DSL — string-only parameter            | §15.6.1         |
| `DocReturn`            | Documentation DSL — return wrapper                   | §15.6.1         |
| `DocReturnInformal`    | Documentation DSL — string-only return               | §15.6.1         |
| `DocType`              | Documentation DSL — type wrapper                     | §15.6.1         |
| `DocItem`              | Documentation DSL — item wrapper                     | §15.6.1         |
| `DocFormal`            | Documentation DSL — top-level formal doc             | §15.6.1         |
| `DocInformal`          | Documentation DSL — top-level informal doc           | §15.6.1         |
| `DocKindFunction`      | Documentation DSL — "function" kind marker           | §15.6.1         |
| `DocKindAtom`          | Documentation DSL — "atom" kind marker               | §15.6.1         |

## B.3 Special result and error symbols

| Symbol                       | Section | Meaning                                                            |
|------------------------------|---------|--------------------------------------------------------------------|
| `Empty`                      | §06.2   | This branch has no result; the interpreter drops it                |
| `NotReducible`               | §06.2   | Atom cannot be reduced; returned as-is                             |
| `()`                         | §03.5, §8.1c | Unit atom (empty expression)                                  |
| `Error`                      | §C      | Error expression constructor                                       |
| `BadType`                    | §C      | Error code: type cast failed                                       |
| `BadArgType`                 | §C      | Error code: argument type mismatch at a specific position          |
| `IncorrectNumberOfArguments` | §C      | Error code: arity mismatch                                         |
| `StackOverflow`              | §C      | Error code: interpreter stack depth exceeded                       |
| `NoReturn`                   | §C      | Error code: `function` body evaluated past a non-`return` terminal |
| `SubProfileManifestConflict` | §C.7h   | Error code: `(pragma! sub-profile <v>)` disagrees with manifest    |
| `CircularImport`             | §C.7i   | Error code: `import!` would form a dependency cycle                |
| `NetworkUnreachable`         | §C.7j   | Error code: DAS replica unreachable within timeout (spec-3.0)      |
| `BadDasParam`                | §C.7k   | Error code: unknown DAS parameter key (spec-3.0.5)                 |
| `True`                       | §11.4   | Boolean true                                                       |
| `False`                      | §11.4   | Boolean false                                                      |

## B.4 Top-level directive symbols

These operate at the MeTTa runner level (§10), not inside the kernel.

| Symbol             | Section | Short description                           |
|--------------------|---------|---------------------------------------------|
| `!` (prefix)       | §10.2   | Evaluate the following atom                 |
| `=` (top-level)    | §10.3   | Add an equation to the current space        |
| `:` (top-level)    | §10.3   | Add a type declaration to the current space |
| `import!`          | §9.6    | Load a module by name                       |
| `include`          | §9.7    | Include a MeTTa source file inline          |
| `pragma!`          | §9.8    | Set a runner pragma                         |
| `bind!`            | §9.9    | Bind a name to a value (destructive)        |
| `register-module!` | §9.12   | Register a module at runtime                |
| `git-module!`      | §9.13   | Register a module from a Git URL            |
| `mod-space!`       | §9.14   | Access a module's space                     |
| `print-mods!`      | §9.15   | Print loaded-module summary (debug aid)     |

## B.5 Standard library operation symbols

**Control flow (§11).**
`if`, `switch`, `case`, `let`, `let*`, `quote`, `unquote`, `sealed`, `nop`,
`id`, `noeval`, `if-error`, `return-on-error`, `if-decons-expr`,
`is-function`, `type-cast`, `superpose`, `collapse`, `capture`.

**Atom manipulation (§12).**
`car-atom`, `cdr-atom`, `cons-atom`* (also kernel, §06.8),
`decons-atom`* (also kernel, §06.9), `size-atom`, `index-atom`,
`unique-atom`, `union-atom`, `intersection-atom`, `subtraction-atom`,
`max-atom`, `min-atom`, `atom-subst`, `map-atom`, `filter-atom`,
`foldl-atom`, `first-from-pair`, `get-metatype`, `get-type`,
`get-type-space`, `match-types`, `match-type-or`.

**Atom manipulation (§12.11) — non-deterministic wrappers.**
`unique`, `union`, `intersection`, `subtraction`. These are MeTTa-defined
wrappers over the corresponding `*-atom` operations that collapse a
non-deterministic argument, perform the set-like operation, and re-expose
the result via `superpose`. See §12.11.

**Internal helpers used in stdlib elaborations [I].**
`switch-internal`, `switch-minimal` (used in §11.3 `switch` / `case`
elaborations), `_minimal-foldl-atom` (used in §12.7 `foldl-atom`
elaboration; registered as a tokenizer entry in HE
`lib/src/metta/runner/stdlib/atom.rs`),
`_collapse-add-next-atom-from-collapse-bind-result` (used in §11.9
`collapse` elaboration). These names are reserved: implementations MUST
NOT redefine them. They are not part of the user-facing API surface and
have no separate per-op specification — their behaviour follows from the
elaboration text in §11 and §12 in which they appear.

### B.5.1 Informative catalogue of underscore-prefixed helpers [I]

The following underscore-prefixed helpers are used by HE 0.2.10 as
part of its stdlib implementation. **This catalogue is informative
and non-normative** (see §11.0.1). Implementations MAY use different
internal helpers; user programs MUST NOT rely on these specific
names being present.

Pre-convention helpers (no `_` prefix but treated as internal):
`switch-internal`, `switch-minimal` (§11.3).

Underscore-prefixed helpers:

- `_minimal-foldl-atom` — used in §12.7 `foldl-atom` elaboration.
- `_new-state` — used in §14.5 `new-state` elaboration.
- `_match-types` — used in §12.10 `match-types` elaboration.
- `_first-from-pair` — helper for pair-returning forms.
- `_assert-results-are-equal`, `_assert-results-are-alpha-equal`,
  `_assert-results-are-equal-msg`,
  `_assert-results-are-alpha-equal-msg` — used in §15.5 assertion
  elaborations.
- `_collapse-add-next-atom-from-collapse-bind-result` — used in
  §11.9 `collapse` elaboration.

See §11.0.1 for the normative naming convention.

**Arithmetic (§13).**
`+`, `-`, `*`, `/`, `%`, `<`, `>`, `<=`, `>=`, `==`,
`and`, `or`, `not`, `xor`,
`pow-math`, `sqrt-math`, `abs-math`, `log-math`, `trunc-math`, `ceil-math`,
`floor-math`, `round-math`, `sin-math`, `cos-math`, `tan-math`,
`asin-math`, `acos-math`, `atan-math`, `isnan-math`, `isinf-math`,
`PI`, `EXP`.

**Space operations (§14).**
`new-space`, `add-atom`, `remove-atom`, `match`, `get-atoms`, `&self`,
`add-reduct`, `add-reducts`, `add-atoms`, `new-state`, `change-state!`,
`get-state`, `_new-state`, `module-space-no-deps`.

**Debug and assertion (§15).**
`trace!`, `println!`, `print-alternatives!`, `=alpha`,
`assert`, `assertEqual`, `assertEqualMsg`, `assertEqualToResult`,
`assertEqualToResultMsg`, `assertAlphaEqual`, `assertAlphaEqualMsg`,
`assertAlphaEqualToResult`, `assertAlphaEqualToResultMsg`,
`assertIncludes`,
`_assert-results-are-equal`, `_assert-results-are-alpha-equal`,
`_assert-results-are-equal-msg`, `_assert-results-are-alpha-equal-msg`,
`@doc`, `@doc-formal`, `@desc`, `@param`, `@params`, `@return`,
`@item`, `@type`, `@kind`,
`get-doc`, `get-doc-single-atom`, `get-doc-function`, `get-doc-atom`,
`get-doc-params`, `undefined-doc-function-type`,
`help!`, `help-internal!`, `help-space!`, `help-param!`,
`for-each-in-atom`, `noreduce-eq`.

**String operations (§16).**
`format-args`, `sort-strings`, (string literal default constructor).

## B.6 Builtin module symbols

**Random module (§17.1).**
`random-int`, `random-float`, `set-random-seed`, `new-random-generator`,
`reset-random-generator`, `flip`, `&rng`.

**FileIO module (§17.2).**
`file-open!`, `file-read-to-string!`, `file-write!`, `file-seek!`,
`file-read-exact!`, `file-get-size!`.

**JSON module (§17.3).**
`json-encode`, `json-decode`, `dict-space`, `get-keys`, `get-value`.

**DAS module (§17.4) [I, not required for Core].**
`new-das!`, `das-join-network!`, `das-services!`, `das-service-status!`,
`das-set-param!`, `das-get-params!`, `das-create-context!`,
`das-evolution!`, `das-link-creation!`, `das-helpers!`,
`das-barrier!` (§21.13.5, spec-3.0).

**Catalog module (§17.5) [I, not required for Core].**
`catalog-list!`, `catalog-update!`, `catalog-clear!`.

**Concurrency primitives (§21.13) [N, sub-profile MT only].**
`spawn!`, `await!`, `await-barrier!`, `compare-and-swap-state!`.
These symbols are conditionally required: implementations declaring
sub-profile MT-Shared or MT-Partitioned MUST register them; ST
implementations MAY omit them entirely.

## B.7 Reserved-but-unused symbols [I]

The following symbols appear in the HE constants table
(`lib/src/metta/mod.rs`) but have no observable effect on program execution
in the current (`0.2.10`) version. Implementations MAY treat them as ordinary
symbols.

- `SUB_TYPE_SYMBOL` (`:<`) — declared but no runtime checking logic
  references it for subtype decisions. The type-match judgment in §08.4
  specifies how `:<` interacts when/if implementations honour it; HE
  currently treats `(: sub super)` and `(:< sub super)` identically.

## B.8 Index — symbol to defining section

This is the normative master index. Every reserved symbol in the spec is
listed here with a single section where its semantics are defined.

| Symbol                        | Definition                 |
|-------------------------------|----------------------------|
| `!`                           | §10.2                      |
| `"` (in string literals)      | §01.4.2                    |
| `$`                           | §01.4.3                    |
| `'`                           | §01.4.2 (escape in string) |
| `(`, `)`                      | §01.4.1                    |
| `*`                           | §13.2                      |
| `+`                           | §13.2                      |
| `,` (inside query)            | §14.7                      |
| `-`                           | §13.2                      |
| `->`                          | §08.3                      |
| `/`                           | §13.2                      |
| `:`                           | §02.5, §10.3               |
| `:<`                          | §08.4                      |
| `;`                           | §01.3                      |
| `<`                           | §13.3                      |
| `<=`                          | §13.3                      |
| `=`                           | §02.6, §10.3               |
| `==`                          | §11.6                      |
| `=alpha`                      | §15.4                      |
| `>`                           | §13.3                      |
| `>=`                          | §13.3                      |
| `@desc`                       | §15.6                      |
| `@doc`                        | §15.6                      |
| `@doc-formal`                 | §15.6                      |
| `@item`                       | §15.6                      |
| `@kind`                       | §15.6                      |
| `@param`                      | §15.6                      |
| `@params`                     | §15.6                      |
| `@return`                     | §15.6                      |
| `@type`                       | §15.6                      |
| `%`                           | §13.2                      |
| `%Undefined%`                 | §08.5                      |
| `&rng`                        | §17.1                      |
| `&self`                       | §14.6                      |
| `@` (see @-prefixed)          | §15.6                      |
| `acos-math`                   | §13.5                      |
| `add-atom`                    | §14.2                      |
| `add-atoms`                   | §14.5                      |
| `add-reduct`                  | §14.5                      |
| `add-reducts`                 | §14.5                      |
| `and`                         | §13.4                      |
| `asin-math`                   | §13.5                      |
| `assert`                      | §15.5                      |
| `assertAlphaEqual`            | §15.5                      |
| `assertAlphaEqualMsg`         | §15.5                      |
| `assertAlphaEqualToResult`    | §15.5                      |
| `assertAlphaEqualToResultMsg` | §15.5                      |
| `assertEqual`                 | §15.5                      |
| `assertEqualMsg`              | §15.5                      |
| `assertEqualToResult`         | §15.5                      |
| `assertEqualToResultMsg`      | §15.5                      |
| `assertIncludes`              | §15.5                      |
| `Atom` (type)                 | §08.6                      |
| `atan-math`                   | §13.5                      |
| `await!`                      | §21.13.2 (sub-profile MT)  |
| `await-barrier!`              | §21.13.3 (sub-profile MT)  |
| `atom-subst`                  | §12.9                      |
| `BadArgType`                  | §C.3                       |
| `BadType`                     | §C.2                       |
| `bind!`                       | §9.9                       |
| `Bool`                        | §11.4                      |
| `call-native`                 | §06.14                     |
| `capture`                     | §11.9                      |
| `car-atom`                    | §12.2                      |
| `case`                        | §11.3                      |
| `catalog-clear!`              | §17.5                      |
| `catalog-list!`               | §17.5                      |
| `catalog-update!`             | §17.5                      |
| `cdr-atom`                    | §12.2                      |
| `ceil-math`                   | §13.5                      |
| `chain`                       | §06.6                      |
| `change-state!`               | §14.5                      |
| `CircularImport`              | §C.7i                      |
| `_collapse-add-next-atom-from-collapse-bind-result` | §11.9 (internal helper) |
| `collapse`                    | §11.9                      |
| `compare-and-swap-state!`     | §21.13.4 (sub-profile MT)  |
| `collapse-bind`               | §06.11                     |
| `cons-atom`                   | §06.8 / §12.3              |
| `context-space`               | §06.15                     |
| `cos-math`                    | §13.5                      |
| `das-*` (all except barrier)  | §17.4                      |
| `das-barrier!`                | §21.13.5 (spec-3.0)        |
| `decons-atom`                 | §06.9 / §12.3              |
| `dict-space`                  | §17.3                      |
| `DistributedSpace`            | §5.4.1, §21.3.1            |
| `DivisionByZero`              | §C.7a                      |
| `empty`                       | §11.10                     |
| `Empty`                       | §06.2                      |
| `Error`                       | §C.1                       |
| `ErrorDescription`            | §C.10                      |
| `ErrorType`                   | §C.10                      |
| `eval`                        | §06.4                      |
| `evalc`                       | §06.5                      |
| `EXP`                         | §13.5                      |
| `Expression` (type)           | §08.6                      |
| `False`                       | §11.4                      |
| `file-*` (all)                | §17.2                      |
| `filter-atom`                 | §12.6                      |
| `first-from-pair`             | §12.9a                     |
| `flip`                        | §17.1                      |
| `floor-math`                  | §13.5                      |
| `foldl-atom`                  | §12.7                      |
| `for-each-in-atom`            | §15.7                      |
| `format-args`                 | §16.2                      |
| `function`                    | §06.10                     |
| `get-atoms`                   | §14.4                      |
| `get-doc`                     | §15.7                      |
| `get-doc-atom`                | §15.7                      |
| `get-doc-function`            | §15.7                      |
| `get-doc-params`              | §15.7                      |
| `get-doc-single-atom`         | §15.7                      |
| `get-keys`                    | §17.3                      |
| `get-metatype`                | §12.10                     |
| `get-state`                   | §14.5                      |
| `get-type`                    | §12.10                     |
| `get-type-space`              | §12.10                     |
| `get-value`                   | §17.3                      |
| `git-module!`                 | §9.13                      |
| `Grounded` (type)             | §08.6                      |
| `help!`                       | §15.7                      |
| `help-internal!`              | §15.7                      |
| `help-param!`                 | §15.7                      |
| `help-space!`                 | §15.7                      |
| `id`                          | §11.8                      |
| `if`                          | §11.2                      |
| `if-decons-expr`              | §11.7                      |
| `if-equal`                    | §11.7                      |
| `if-error`                    | §11.7                      |
| `import!`                     | §9.6                       |
| `include`                     | §9.7                       |
| `IncorrectArgument`           | §C.7d                      |
| `IncorrectNumberOfArguments`  | §C.4                       |
| `index-atom`                  | §12.4                      |
| `intersection`                | §12.11                     |
| `intersection-atom`           | §12.5                      |
| `is-function`                 | §11.8                      |
| `isinf-math`                  | §13.5                      |
| `isnan-math`                  | §13.5                      |
| `json-decode`                 | §17.3                      |
| `json-encode`                 | §17.3                      |
| `let`                         | §11.3                      |
| `let*`                        | §11.3                      |
| `log-math`                    | §13.5                      |
| `map-atom`                    | §12.6                      |
| `match`                       | §14.3                      |
| `match-types`                 | §12.10                     |
| `match-type-or`               | §12.10                     |
| `max-atom`                    | §12.8                      |
| `metta`                       | §06.13                     |
| `_minimal-foldl-atom`         | §12.7 (internal helper)    |
| `min-atom`                    | §12.8                      |
| `mod-space!`                  | §9.14                      |
| `module-space-no-deps`        | §9.5.1                     |
| `NetworkUnreachable`          | §C.7j (spec-3.0)           |
| `new-das!`                    | §17.4                      |
| `new-random-generator`        | §17.1                      |
| `new-space`                   | §14.1                      |
| `new-state`                   | §14.5                      |
| `no-op`                       | §11.8                      |
| `noeval`                      | §11.8                      |
| `nop`                         | §11.8                      |
| `noreduce-eq`                 | §15.7                      |
| `NoReturn`                    | §C.6                       |
| `not`                         | §13.4                      |
| `NotReducible`                | §06.2                      |
| `Number`                      | §13                        |
| `or`                          | §13.4                      |
| `PI`                          | §13.5                      |
| `pow-math`                    | §13.5                      |
| `pragma!`                     | §9.8                       |
| `print-alternatives!`         | §15.3                      |
| `print-mods!`                 | §9.15                      |
| `println!`                    | §15.3                      |
| `quote`                       | §11.5                      |
| `random-float`                | §17.1                      |
| `random-int`                  | §17.1                      |
| `RangeIsEmpty`                | §C.7c                      |
| `register-module!`            | §9.12                      |
| `remove-atom`                 | §14.2                      |
| `reset-random-generator`      | §17.1                      |
| `return`                      | §06.10                     |
| `return-on-error`             | §11.7                      |
| `round-math`                  | §13.5                      |
| `sealed`                      | §11.5                      |
| `ServiceNotAvailable`         | §C.7e                      |
| `ServiceNotRegistered`        | §C.7f                      |
| `set-random-seed`             | §17.1                      |
| `sin-math`                    | §13.5                      |
| `size-atom`                   | §12.4                      |
| `sort-strings`                | §16.3                      |
| `SpaceType`                   | §05.4                      |
| `spawn!`                      | §21.13.1 (sub-profile MT)  |
| `sqrt-math`                   | §13.5                      |
| `StackOverflow`               | §C.5                       |
| `StateMonad`                  | §14.5                      |
| `String`                      | §16                        |
| `SubProfileManifestConflict`  | §C.7h                      |
| `sub-profile` (pragma key)    | §9.8.1, §21.14 Q1          |
| `subtraction`                 | §12.11                     |
| `subtraction-atom`            | §12.5                      |
| `superpose`                   | §11.9                      |
| `superpose-bind`              | §06.12                     |
| `switch`                      | §11.3                      |
| `switch-internal`             | §11.3 (internal helper)    |
| `switch-minimal`              | §11.3 (internal helper)    |
| `Symbol` (type)               | §08.6                      |
| `tan-math`                    | §13.5                      |
| `ThreadHandle`                | §21.13.1 (sub-profile MT)  |
| `trace!`                      | §15.2                      |
| `True`                        | §11.4                      |
| `trunc-math`                  | §13.5                      |
| `Type`                        | §08                        |
| `type-cast`                   | §11.8                      |
| `undefined-doc-function-type` | §15.7                      |
| `unify`                       | §06.7                      |
| `union`                       | §12.11                     |
| `union-atom`                  | §12.5                      |
| `unique`                      | §12.11                     |
| `unique-atom`                 | §12.5                      |
| `UnsignedIntegerIsExpected`   | §C.7b                      |
| `unquote`                     | §11.5                      |
| `Variable` (type)             | §08.6                      |
| `xor`                         | §13.4                      |
| `%Undefined%`                 | §08.5                      |
| `()`                          | §03.5, §8.1c               |
| `(->)`                        | §8.1c                      |
