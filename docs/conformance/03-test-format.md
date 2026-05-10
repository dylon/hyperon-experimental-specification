# 03 — Test Format

Every conformance test is a **pair** of files:

- `NNN-name.metta` — the MeTTa program to run.
- `NNN-name.expected.yaml` — the expected observation tuple,
  in YAML.

This file documents the schema of `.expected.yaml` field by
field, with an annotated example showing every field used.

---

## 3.1 The pair convention

The harness discovers tests by globbing
`<TNN-topic>/<NNN-name>.metta` and looking for a matching
`<NNN-name>.expected.yaml` in the same directory. Every
`.metta` must have a paired `.expected.yaml`; orphans are
silently ignored (good practice: never check in an orphan).

The `NNN-` prefix is a 3-digit number; numbering is
per-directory, not per-suite. Tests need not be sequentially
numbered, but they should be unique within a directory and
ascending where possible (eases code review).

The file stem (`NNN-name`) is also the test ID for harness
reporting. A failure in
`conformance/T03-matching/032-occurs-check.metta` reports as
`T03-matching/032-occurs-check`.

---

## 3.2 The `.metta` source

The source is a normal MeTTa program. By convention:

- Top-of-file comment naming the spec section the test
  exercises (e.g., `; §04.3 M-SYM-SYM-EQ`).
- Add-atom directives first; then `!`-eval directives.
- Aim for **minimum reproducibility**: the smallest program
  that exhibits the behaviour under test.
- Avoid internal `_helper` symbols (per
  `spec/B-reserved-symbols.md` convention,
  underscore-prefixed names are internal helpers and
  excluded from conformance).

A typical T03 test:

```
; §04.3 M-EXPR-EXPR with shared variable
(= (pair $x $x) ok)
!(pair Foo Foo)
!(pair Foo Bar)
```

Three atoms: an equation defining `pair` for matched-arg
case, then two queries. The first should match the equation
and reduce to `ok`; the second should not match (different
args) and reduce to itself.

---

## 3.3 The `.expected.yaml` schema

The full schema is documented in `spec/20-conformance.md
§20.2`. An annotated maximal example:

```yaml
# Top-of-file comment naming the spec section.

# Per-directive results. Each list element is one `!` directive
# in the source (in order). `add-atom` directives produce
# atoms: [] (empty list).
results:
  - atoms: ["3"]
    order_significant: false      # default false; per-directive flag
    bindings_modulo_alpha: true   # default true; per-directive flag
  - atoms: ["(foo 1)", "(bar 2)"]
    # No flags: defaults apply.

# Verbatim stdout content (everything written to stdout by
# `println!`, `print-alternatives!`, etc.).
stdout: ""

# Verbatim stderr content (`trace!` output, debug traces).
stderr: ""

# Multiset of error atoms. Always order-insensitive.
errors:
  - "(Error (foo bar) BadType)"

# Whether the program is expected to terminate. False means the
# harness should detect non-termination (currently via timeout).
terminates: true

# Minimum profile required to run the test. Tests with profile
# Core or Full are skipped under Kernel.
profile: "Kernel"          # one of Kernel | Core | Full

# Required concurrency sub-profile. Omit for sub-profile-agnostic
# tests. Tests labelled MT-Shared are skipped under ST.
sub_profile: "ST"          # one of ST | MT-Shared | MT-Snapshot | MT-Partitioned

# Required feature gates. Tests requiring features absent from
# the target are skipped.
features:
  - "fileio"
  - "json"

# DAS-test metadata (spec-3.0; tests in T08-concurrency only).
das_replica_state: "converged"   # converged | mid-flight

# Optional tags for categorisation and filtering.
tags:
  - "platform-dependent"
  - "uses-rng"

# Optional ULP-tolerance for Float comparisons. 0 means
# bit-exact; >0 means within N ULPs.
precision_ulp: 0
```

**Defaults when omitted:**

| Field                   | Default                                   |
|-------------------------|-------------------------------------------|
| `results`               | `[]` (no `!` directives expected)         |
| `stdout`, `stderr`      | `""`                                      |
| `errors`                | `[]`                                      |
| `terminates`            | `true`                                    |
| `profile`               | the directory's default (T01-T04 Kernel, T05-T06 Core, T07-T08 Full) |
| `order_significant`     | `false` (per-directive)                   |
| `bindings_modulo_alpha` | `true` (per-directive)                    |
| `sub_profile`           | omitted; test runs under any sub-profile  |
| `features`              | `[]` (no feature gates required)          |
| `das_replica_state`     | omitted (not a DAS test)                  |
| `tags`                  | `[]`                                      |
| `precision_ulp`         | `0` (bit-exact Float)                     |

---

## 3.4 Field-by-field reference

### 3.4.1 `results:` — per-directive multisets

The most-used field. A list of directive entries; each entry
is the expected multiset of result atoms for one `!`
directive in the source, in order. Add-atom directives
produce `atoms: []`.

#### Example 1 — Two directives

Source:

```
(= (twice $x) (* 2 $x))
!(twice 5)
```

Expected:

```yaml
results:
  - atoms: []          # the (= …) directive: no result
  - atoms: ["10"]      # the !(twice 5): result is 10
```

#### Example 2 — Multi-result directive

Source:

```
!(superpose 1 2 3)
```

Expected:

```yaml
results:
  - atoms: ["1", "2", "3"]   # multiset of 3 values
```

By default, `order_significant: false` so `["1", "3", "2"]`
is also a valid output.

#### `order_significant: true`

For directives whose result *order* is observable (rare;
mostly for `print-alternatives!` and similar):

```yaml
results:
  - atoms: ["a", "b", "c"]
    order_significant: true
```

Now `["a", "c", "b"]` would be a failure.

#### `bindings_modulo_alpha: true`

The default. Variable IDs are canonicalised before
comparison. A result `($_0 $_1)` is α-equivalent to
`($x42 $y17)`. When set to false (rarely), atoms are
compared with variable IDs intact — only useful for tests
verifying ID-assignment behaviour itself.

### 3.4.2 `stdout:`, `stderr:` — string content

Verbatim. A program that writes "hello\n" to stdout has
expected `stdout: "hello\n"`. Newlines, whitespace, all
preserved.

The harness compares strings with bit-exact equality. This is
strict; flaky stdout output fails tests deterministically.

### 3.4.3 `errors:` — error atom multiset

A multiset (always order-insensitive per `spec/19-bisimilarity.md
§19.1.2`). Each element is the canonical text form of an
expected error atom. The shape must match an entry in
`spec/C-errors.md`:

```yaml
errors:
  - "(Error (foo bar) BadType)"
  - "(Error 5 NotReducible)"
```

A common authoring mistake: emitting custom error
strings. The error atom has a fixed shape; use it.

### 3.4.4 `terminates:` — termination flag

Default `true`: the program should run to completion. Set to
`false` for tests verifying non-termination (rare; the
harness uses a 30-second timeout to detect).

### 3.4.5 `profile:` — minimum profile

The minimum profile under which the test must run. The
harness skips tests whose `profile` is higher than the
requested run profile.

### 3.4.6 `sub_profile:` — concurrency sub-profile gating

If set, the test runs only under the listed sub-profile (or
stronger, in the lattice ST < MT-Shared < MT-Snapshot,
MT-Partitioned).

### 3.4.7 `features:` — feature gate list

A list of feature names. Tests requiring features absent
from the target's declared feature set are skipped.

### 3.4.8 `das_replica_state:` — DAS-test metadata

Used only by T08 DAS tests (300-series). Values:

- `converged` — the DAS replicas are in sync; cross-replica
  bisimilarity is required.
- `mid-flight` — replicas are mid-replication; only
  single-replica behaviour is checked. Skipped on non-DAS
  targets.

### 3.4.9 `tags:` — informational categorisation

A list of strings. Used for filtering and reporting. Common
tags:

- `"platform-dependent"` — test depends on host environment.
- `"uses-rng"` — test depends on RNG; skipped or rerun on
  RNG-dependent hosts.
- `"informative"` — test is non-normative (placeholder /
  documentation). The harness treats these as `pass`
  unconditionally.
- `"concurrency"`, `"sub-profile-mt"` — used by T08.

### 3.4.10 `precision_ulp:` — Float comparison tolerance

Default `0` (bit-exact). For tests where Float arithmetic
may produce slightly different results across hosts:

```yaml
results:
  - atoms: ["3.141592653589793"]
    # ... but two hosts might compute slightly different last digits.
precision_ulp: 1     # accept up to 1 ULP difference
```

The harness's Float comparison uses ULP units (units in the
last place). A ULP of 1 accepts the next floating-point
neighbour in either direction.

### 3.4.11 The `concurrency:` block — T08 only

Tests in `T08-concurrency/` add a `concurrency:` block with
sub-profile-specific schema. Documented in
[`08-concurrency-tests.md`](08-concurrency-tests.md).

---

## 3.5 Atom canonical text form

Atoms in `.expected.yaml` are written as **strings** in
canonical text form:

| Atom                 | Canonical text         |
|----------------------|------------------------|
| Symbol `Foo`         | `"Foo"`                |
| Variable `$x` (id 0) | `"$x"` or `"$_0"`      |
| Expression `(a b)`   | `"(a b)"`              |
| Number 42 (Int)      | `"42"`                 |
| Number 3.14 (Float)  | `"3.14"`               |
| String "hello"       | `"\"hello\""`          |
| Unit `()`            | `"()"`                 |

The harness's parser at
`verification/conformance_harness/parser.py` reads these and
compares against the target's stdout output (also parsed as
canonical text).

The α-canonicalisation step (`alpha.py`) means variable
*names* (`$x` vs. `$_0`) are interchangeable; positional
identity is what matters.

For grounded atoms beyond the standard scalar types, the
canonical text form is the host's `Display` rendering (per
`spec/03-atoms.md §3.10`); test authors should run the
program once against HE to capture the exact string.

---

## 3.6 Authoring requirements (§20.2.1)

Per `spec/20-conformance.md §20.2.1`:

- **No internal helpers.** Tests must not use
  underscore-prefixed names (e.g., `_my-helper`); these are
  internal helpers per Appendix B and not part of the
  spec's surface.
- **No internal IDs.** Tests must not depend on specific
  variable IDs. Use α-canonical names (`$_0`, `$_1`) or
  ordinary names (`$x`, `$y`); the harness canonicalises.
- **Minimum reproducibility.** Smallest possible program
  exhibiting the behaviour.
- **Spec-section reference.** Top-of-file comment naming
  the spec section the test exercises.

Authoring a new test: see
[`07-authoring-tests.md`](07-authoring-tests.md).

---

## 3.7 The `informative` tag

Tests tagged `informative` are *non-normative*: placeholders
or documentation stubs. The harness treats them as `pass`
unconditionally. Use this tag when:

- The test is a documentation example (e.g., showing what
  output to *expect* in a tutorial), not a conformance
  check.
- The test is a placeholder for future expansion.

A test should not be tagged `informative` to "make it pass";
that defeats the purpose. If a test is genuinely a
conformance check, leave the tag off and accept the failure
until the runtime is correct or the test is wrong.

---

## 3.8 Defaults summary by directory

The harness applies different default `profile` values per
directory. From `verification/conformance_harness/harness.py`:

| Directory       | Default `profile` | Default `sub_profile` |
|-----------------|-------------------|------------------------|
| T01-lexical     | Kernel            | omitted                |
| T02-parsing     | Kernel            | omitted                |
| T03-matching    | Kernel            | omitted                |
| T04-kernel      | Kernel            | omitted                |
| T05-typing      | Core              | omitted                |
| T06-stdlib      | Core              | omitted                |
| T07-integration | Full              | omitted                |
| T08-concurrency | Full              | per-test (required)    |

Tests in T08 must explicitly set `sub_profile`.

---

## 3.9 A complete walked example

Source `T03-matching/045-shared-var-ok.metta`:

```
; §04.4.3 — shared-variable merge succeeds when sub-results agree
(= (pair $x $x) shared)
(= (pair $x $y) distinct)
!(pair Foo Foo)
!(pair Foo Bar)
```

Expected `T03-matching/045-shared-var-ok.expected.yaml`:

```yaml
# §04.4.3 — shared-variable merge succeeds when sub-results agree
results:
  - atoms: []                  # equation directive 1
  - atoms: []                  # equation directive 2
  - atoms: ["shared", "distinct"]
                               # !(pair Foo Foo) — both equations match;
                               # multiset has both alternatives
  - atoms: ["distinct"]        # !(pair Foo Bar) — only second matches
profile: Kernel
```

Reading:

- Two `(= …)` directives → two empty atom lists.
- `!(pair Foo Foo)` matches both equations; `equation 1`
  succeeds via shared-variable merge (M-EXPR-EXPR with
  $x ↦ Foo); `equation 2` succeeds via distinct-variables
  (M-EXPR-EXPR with $x ↦ Foo, $y ↦ Foo). Result is a
  multiset of two values.
- `!(pair Foo Bar)` matches only the second equation
  (the first fails the shared-var occurs check). Result is
  `["distinct"]`.

A runtime that returns only `["shared"]` for the first
`!(pair …)` is missing one of the two alternatives — likely
a BindingsSet bug.

---

## 3.10 What to read next

- **Run a test.** Go to
  [`05-running-the-harness.md`](05-running-the-harness.md).
- **Read the harness internals.** Go to
  [`04-harness-architecture.md`](04-harness-architecture.md).
- **Author a new test.** Go to
  [`07-authoring-tests.md`](07-authoring-tests.md).
- **Read about T08 concurrency tests.** Go to
  [`08-concurrency-tests.md`](08-concurrency-tests.md).
