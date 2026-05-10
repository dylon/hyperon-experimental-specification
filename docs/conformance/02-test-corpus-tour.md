# 02 — Test Corpus Tour

The conformance corpus at `../../conformance/` is organised
into 8 directories. Each holds tests targeting a specific
spec area. This file walks every directory: spec coverage,
profile gating, test count, walked examples, and common
patterns.

---

## 2.1 Layout

```
conformance/
├── README.md
├── T01-lexical/         (38 tests; Kernel; spec §01)
├── T02-parsing/         (42 tests; Kernel; spec §02)
├── T03-matching/        (74 tests; Kernel; spec §04)
├── T04-kernel/          (85 tests; Kernel; spec §06, §07)
├── T05-typing/          (56 tests; Core;   spec §08)
├── T06-stdlib/          (120 tests; Core;  spec §11–§16)
├── T07-integration/     (30 tests; Full;   spec §09, §10, §17, §18)
└── T08-concurrency/     (18 tests; Full + sub-profile MT; spec §21)
```

Total: 463 tests as of spec-3.0.4. The number is informative;
PATCH releases may shift it slightly, MINOR releases may add
substantially.

Profile gating (per `verification/conformance_harness/harness.py`'s
`PROFILE_DIRS` constant):

| Profile | Directories run                                                                          |
|---------|------------------------------------------------------------------------------------------|
| Kernel  | T01 + T02 + T03 + T04                                                                    |
| Core    | T01 + T02 + T03 + T04 + T05 + T06                                                        |
| Full    | T01 + T02 + T03 + T04 + T05 + T06 + T07 + T08 (T08 further filtered by sub-profile)      |

T08 is loaded under Full but per-test `sub_profile:` filtering
ensures only sub-profile-applicable tests run. ST runtimes
declaring Full will see T08 tests skip as appropriate.

---

## 2.2 T01 — Lexical (§01) — 38 tests

**What it tests.** The lexical layer: tokenisation,
whitespace, comments, string atoms, escape sequences, variable
syntax, special characters.

**Why it exists.** A tokeniser bug is invisible at higher
layers — programs simply fail to parse, often with cryptic
errors. T01 catches such bugs deterministically with minimal
inputs.

**Walked example: `001-empty-program.metta`**

```
; Empty program — no directives.
```

`.expected.yaml`:

```yaml
# §01 — empty program produces no results
results: []
stdout: ""
stderr: ""
errors: []
terminates: true
profile: Kernel
```

The whole test: an empty (modulo a comment) source file.
Expected: no directive results, no stdout, no stderr, no
errors, terminates. A runtime that *produces output* on an
empty program has a fundamental problem.

**Common patterns.**

- `001-empty-program`, `002-single-comment`,
  `003-whitespace-only` — minimum-input tests catching
  tokeniser misbehaviour.
- `006-string-basic` through `011-string-unicode` —
  string-atom tokenisation including escape sequences and
  Unicode code points.
- `012-variable-simple` through `015-word-with-quote-inside` —
  variable and word atom syntax edge cases.

---

## 2.3 T02 — Parsing (§02) — 42 tests

**What it tests.** The parser: parse-tree construction, `!`
directive marker, `=` and `:` declarations, nested expressions,
quoted atoms.

**Why it exists.** Parsing is the second deterministic layer.
T02 catches divergence between an implementation's parser
and the spec's BNF.

**Walked example: `001-bare-symbol.metta`**

```
!foo
```

`.expected.yaml`:

```yaml
# §02.1 — a bare symbol (no equations defined) produces itself
results:
  - atoms: ["foo"]
profile: Kernel
```

`!foo` is an `eval` directive on the bare symbol `foo`. With
no equations defined, `foo` reduces to itself. Result:
`["foo"]`. A runtime that produces `[(foo)]` (extra wrapping)
has misparsed the directive.

**Common patterns.**

- Single-atom directives.
- Nested expressions: `(foo (bar baz))`.
- Multiple directives in one file.
- Mixed top-level: equations + `!`-directives interleaved.
- Directives with type annotations: `(: x Int)` followed by
  `!x`.

---

## 2.4 T03 — Matching (§04) — 74 tests

**What it tests.** Every rule of §04: symbol-symbol equality,
variable binding, expression-expression unification, occurs
check, custom matchers, kind mismatch.

**Why it exists.** Matching is the load-bearing core of
MeTTa. T03's 74 tests systematically exercise the 16-pair
table from §4.3.2 plus the BindingsSet semantics.

**Walked example: `001-sym-sym-eq.metta`**

```
!(unify A A then else)
```

`.expected.yaml`:

```yaml
# §04.3 M-SYM-SYM-EQ
results:
  - atoms: ["then"]
profile: Kernel
```

`unify` is the kernel op `unify(a, b, then, else)`: matches
`a` against `b`, returning `then` if matched (else `else`).
Here `A ≈ A` succeeds via M-SYM-SYM-EQ, so the result is
`then`. A runtime whose matcher gets symbol-symbol equality
wrong fails this test immediately.

**Common patterns.**

- One test per named rule (`M-SYM-SYM-EQ`,
  `M-SYM-SYM-NEQ`, `M-VAR-VAR-SAME`,
  `M-VAR-VAR-DISTINCT`, `M-VAR-ATOM`, `M-ATOM-VAR`,
  `M-EXPR-EXPR`, `M-EXPR-EXPR-LEN-DIFF`,
  `M-KIND-MISMATCH`).
- Occurs-check tests
  (`($x $x) ≈ (Foo Bar)` should fail, `($x $x) ≈ (Foo Foo)`
  should succeed).
- Custom-matcher dispatch tests.
- Multi-result tests (custom matcher with multiple
  alternatives).

---

## 2.5 T04 — Kernel (§06, §07) — 85 tests

**What it tests.** The 13 kernel instructions individually
and in composition: `eval`, `evalc`, `chain`, `unify`,
`cons-atom`, `decons-atom`, `function`, `return`,
`collapse-bind`, `superpose-bind`, `metta`, `context-space`,
`call-native`. Plus the §07 top-level interpreter rules.

**Walked example: `001-eval-symbol.metta`**

```
(= foo Bar)
!(eval foo)
```

`.expected.yaml`:

```yaml
# §06.4.4 — eval queries space for equations
results:
  - atoms: []
  - atoms: ["Bar"]
profile: Kernel
```

Two directives: an `add-atom` directive `(= foo Bar)` adding
the equation to the space (no result, hence `atoms: []`),
then an `!(eval foo)` directive. `eval` queries the space for
equations matching `foo`, finds `(= foo Bar)`, returns `Bar`.
Result: `[Bar]` for the second directive.

**Common patterns.**

- Per-instruction tests: each kernel op has its own subset
  of T04.
- Multi-step tests: programs requiring several reductions
  to terminate.
- Tail-call tests: programs that should not stack-overflow.
- Type-driven dispatch tests (overlapping with T05).

---

## 2.6 T05 — Typing (§08) — 56 tests

**What it tests.** Bidirectional typing: synthesis (`⇒`),
checking (`⇐`), subtyping (`<:`), the `Type` kind, function
arrow types, `%Undefined%`, type-cast behaviour.

**Walked example: `001-type-decl.metta`**

```
(: x Int)
!(get-type x)
```

`.expected.yaml`:

```yaml
results:
  - atoms: []
  - atoms: ["Int"]
profile: Core
```

A type declaration `(: x Int)` (no result), followed by a
query `!(get-type x)` returning `Int`. T05 systematically
covers the §08 judgments.

**Common patterns.**

- Type-decl + get-type tests.
- Function-arrow type tests.
- Subtyping tests (specifically the `<:` derivations).
- `%Undefined%` propagation tests.
- Negative tests: `(get-type undeclared-symbol)` produces
  `(Error … BadType)` (or similar).

---

## 2.7 T06 — Stdlib (§11–§16) — 120 tests

**What it tests.** The standard library: control flow (§11),
atom manipulation (§12), arithmetic (§13), space ops (§14),
debug (§15), strings (§16). Each operation has at least one
positive test.

**Walked example: `001-add-int.metta`**

```
!(+ 1 2)
```

`.expected.yaml`:

```yaml
results:
  - atoms: ["3"]
profile: Core
```

`(+ 1 2)` is the arithmetic addition; result is `3`.
Trivial, but verifies that arithmetic dispatch works
end-to-end (parse, type-check, kernel reduction, grounded
op execution).

**Common patterns.**

- Per-op positive tests.
- Per-op error tests (e.g., `(/ 1 0)` →
  `(Error (/ 1 0) DivisionByZero)`).
- Composite tests using `let`, `if`, `match` together.
- ULP-tolerant Float tests (`precision_ulp:` field set).

---

## 2.8 T07 — Integration (§09, §10, §17, §18) — 30 tests

**What it tests.** Multi-feature programs: modules + stdlib
+ FFI + I/O. Each test combines several spec areas to catch
interactions that per-area tests would miss.

**Walked example: `001-peano-add.metta`**

```
; Peano arithmetic: define Z and S, then addition
(: Z Nat)
(: S (-> Nat Nat))
(= (add Z $n) $n)
(= (add (S $m) $n) (S (add $m $n)))
!(add (S (S Z)) (S Z))
```

`.expected.yaml`:

```yaml
results:
  - atoms: []
  - atoms: []
  - atoms: []
  - atoms: []
  - atoms: ["(S (S (S Z)))"]
profile: Core
```

Five directives: two type declarations, two equations, then
the actual evaluation. Result: `(S (S (S Z)))`, encoding
`3` in Peano arithmetic. Tests typing, equation matching,
and recursive reduction together.

**Common patterns.**

- Programs using multiple stdlib categories.
- Programs spanning several modules.
- Programs that exercise grounded-FFI types alongside
  MeTTa-level types.
- Programs reproducing past bugs to prevent regression.

---

## 2.9 T08 — Concurrency (§21) — 18 tests

**What it tests.** Concurrency sub-profile behaviour:
linearizability (§21.3), state-atom atomicity (§21.5),
spawn / await happens-before (§21.13), DAS replication
(§17.4 + §21.3.1).

T08 has **deeper schema** than the other directories — each
test's `.expected.yaml` adds a `concurrency:` block. The full
schema is in
[`08-concurrency-tests.md`](08-concurrency-tests.md); a
preview here.

**Walked example fragment: `001-space-linearizable-add-query.expected.yaml`**

```yaml
concurrency:
  sub_profile: MT-Shared
  threads: 2
  scheduler: arbitrary
  expected_outcome: any-of
results:
  - directives:
      - atoms: ["()"]
      - atoms: ["4"]   # both threads see {X, Y}
  - directives:
      - atoms: ["()"]
      - atoms: ["3"]   # one thread sees both, other sees one
  ...
profile: Full
tags: ["concurrency", "sub-profile-mt"]
```

The `expected_outcome: any-of` means *any* of the listed
result lists is admissible (multiple linearizations are
allowed). The harness considers the test passed if the
target's actual output matches *any one* of the listed
outcomes.

**ST-skipping.** Tests in T08 with `sub_profile: MT-Shared`
or stronger are skipped by ST implementations (the harness
filters).

**Common patterns.**

- Linearizability tests (`001-…-018-`).
- State-atom CAS tests (`021-`, `086-`).
- Spawn / await happens-before (`071-`).
- DAS-specific tests (`300-`, `301-`, `302-`).
- Sub-profile pragma tests (`111-`, `112-`).

---

## 2.10 Profile-aware reading order

If you are reading the corpus for the first time, the
recommended order is:

1. Browse a handful of T01 / T02 tests to see the smallest
   possible test format.
2. Read all of T03 (matching) — it covers the densest spec
   chapter and the tests are short.
3. Read T04 (kernel) selectively — one test per kernel op.
4. Spot-check T05 / T06 to see how the typing and stdlib
   tests compose.
5. Read T07's integration tests — they are most
   representative of "real" MeTTa programs.
6. Read T08's `README.md` (in `conformance/T08-concurrency/`)
   before any T08 test; the schema is non-trivial.

---

## 2.11 Summary table

| Directory       | Count | Spec sections                  | Profile          | Sub-profile gating | Notable                                  |
|-----------------|-------|--------------------------------|------------------|--------------------|------------------------------------------|
| T01-lexical     | 38    | §01                            | Kernel           | none               | Tokeniser, comments, strings.            |
| T02-parsing     | 42    | §02                            | Kernel           | none               | Parser, directives, declarations.        |
| T03-matching    | 74    | §04                            | Kernel           | none               | 16-pair coverage; merge; occurs check.   |
| T04-kernel      | 85    | §06, §07                       | Kernel           | none               | One test per kernel op, plus composites. |
| T05-typing      | 56    | §08                            | Core             | none               | Synthesis / checking / subtyping.        |
| T06-stdlib      | 120   | §11–§16                        | Core             | none               | Per-op positive + error tests.           |
| T07-integration | 30    | §09, §10, §17, §18             | Full             | none               | Multi-feature programs.                  |
| T08-concurrency | 18    | §21                            | Full             | per-test           | Linearization, atomic state, DAS.        |

---

## 2.12 What to read next

- **Read the test format in detail.** Go to
  [`03-test-format.md`](03-test-format.md).
- **Run a test.** Go to
  [`05-running-the-harness.md`](05-running-the-harness.md).
- **Author a test.** Go to
  [`07-authoring-tests.md`](07-authoring-tests.md).
- **Concurrency tests specifically.** Go to
  [`08-concurrency-tests.md`](08-concurrency-tests.md).
