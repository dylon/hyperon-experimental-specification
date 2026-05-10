# 07 — Authoring Tests

Adding a conformance test is a 5-step process. This file
expands each step with worked examples, calls out the
authoring rules from `spec/20-conformance.md §20.2.1`, and
notes the most common authoring mistakes.

If you have not yet read
[`03-test-format.md`](03-test-format.md), do so first; this
file assumes the schema is familiar.

---

## 7.1 The 5-step process

Per `conformance/README.md`:

1. Pick the appropriate `TNN-topic/` directory.
2. Use the next available test number.
3. Write the `.metta` source.
4. Write the `.expected.yaml` YAML.
5. Reference the spec section the test exercises in a
   top-of-file comment.

Each step expanded below.

---

## 7.2 Step 1 — Pick a directory

Use the directory matching the spec section the test
exercises:

| Directory       | Tests for                                                     |
|-----------------|---------------------------------------------------------------|
| T01-lexical     | §01 — tokens, comments, whitespace, strings, escape sequences |
| T02-parsing     | §02 — parse trees, directives, declarations                   |
| T03-matching    | §04 — matching judgment, bindings, BindingsSet                |
| T04-kernel      | §06, §07 — kernel SOS, top-level interpreter                  |
| T05-typing      | §08 — bidirectional typing, subtyping                         |
| T06-stdlib      | §11–§16 — stdlib operations                                   |
| T07-integration | §09, §10, §17, §18 — modules, runner, builtin modules, FFI    |
| T08-concurrency | §21 — concurrency sub-profiles                                |

If a test exercises *multiple* sections, place it in the
**deepest** directory (the one matching the most-specific
section). A test using `if` from §11 to test type-cast
behaviour from §08 belongs in T05-typing.

If the test exercises behaviour outside the spec body
(e.g., a CLI behaviour), it does not belong in conformance.
Conformance tests are language-level only.

---

## 7.3 Step 2 — Pick a number

Look at existing files in the chosen directory:

```bash
ls /path/to/conformance/T03-matching/ | sort
```

Use the next available number. The numbers are
*per-directory*; numbers are not unique across directories.

If you are adding several related tests, group them into a
contiguous numeric range (e.g., 080–083 for occurs-check
variants). Future readers will appreciate the locality.

---

## 7.4 Step 3 — Write the source

The source is a normal MeTTa program. Goals:

- **Minimum reproducibility.** Smallest program that
  exhibits the behaviour.
- **No internal helpers.** Underscore-prefixed names are
  not part of the spec's surface (`spec/B-reserved-symbols.md
  §B.7` reserves them as helpers).
- **Determinism.** Avoid RNG and Float-precision-sensitive
  operations unless the test is specifically about them
  (and tagged accordingly).

A typical T03-matching test source:

```
; §04.3 M-EXPR-EXPR with shared variable, occurs-check
(= (pair $x $x) ok)
(= (pair $x $y) distinct)
!(pair Foo Foo)
!(pair Foo Bar)
```

Three useful conventions:

- **Top-of-file comment** giving the spec section. This is
  required (step 5).
- **Equations / declarations first**, then `!`-directives.
  The harness compares per-directive output, and a test
  with declarations interleaved with directives is harder
  to read.
- **Deterministic numeric literals.** Use `1`, `2`, `42`
  rather than `(* 1.7 100)` unless the test is about
  arithmetic.

---

## 7.5 Step 4 — Write the expected YAML

Capture the expected observation tuple. The schema is at
[`03-test-format.md §3.3`](03-test-format.md#33-the-expectedyaml-schema).

A common authoring trick: **run the source against HE to
capture actual output**, then use that as the starting
point for `.expected.yaml`. Edit if there is a
divergence between HE and the spec (then file an §E.9
entry).

```bash
metta-repl /path/to/your-test.metta > /tmp/output.txt
# inspect /tmp/output.txt; structure the YAML accordingly.
```

A typical YAML for the source above:

```yaml
# §04.3 M-EXPR-EXPR with shared variable, occurs-check
results:
  - atoms: []                    # equation 1: no result
  - atoms: []                    # equation 2: no result
  - atoms: ["ok", "distinct"]    # !(pair Foo Foo) — both match
  - atoms: ["distinct"]          # !(pair Foo Bar) — only second matches
profile: Kernel
```

### 7.5.1 Common YAML pitfalls

- **Forgetting empty atom-lists for non-`!` directives.**
  The harness compares one expected entry per `!` directive.
  Add-atom directives also produce an entry (with
  `atoms: []`). Miscount → result-count mismatch.
- **Order_significant on multi-result directives.** The
  default is `false` (multiset); only set `true` when order
  is genuinely observable. Tests for `print-alternatives!`
  and similar are the typical case.
- **Stale profile field.** If you set `profile: Full` in a
  T03 test, the harness will skip it under Kernel. T03 is
  Kernel-default; do not override unless the test genuinely
  requires Core or Full.
- **Missing required `concurrency:` block in T08.** T08
  tests must have one; the schema is in
  [`08-concurrency-tests.md`](08-concurrency-tests.md).

---

## 7.6 Step 5 — Spec-section reference comment

Top-of-file comment in the `.metta` source:

```
; §04.3 M-EXPR-EXPR with shared variable, occurs-check
```

The reference is informative for code reviewers and
documentation generators. A reviewer can see at a glance
which spec section the test claims to exercise.

For tests covering multiple sections, list the most-specific:

```
; §06.6 Step_Chain_Cont chained-evaluation order
```

If the test is reproducing a known regression, include the
issue / commit reference:

```
; §06.6 Step_Chain_Cont — regression for issue #042
```

---

## 7.7 Worked example: authoring a T03 test from scratch

Goal: a test that exercises rule **M-VAR-VAR-DISTINCT**
(`spec/04-matching.md §4.3.1`):

> When matching two distinct variable atoms `x` and `y`,
> the bindings produce the union-find equality `{ x ∼ y }`.

### 7.7.1 Source

```
; §04.3.1 M-VAR-VAR-DISTINCT — two distinct variables match
;                              with a union-find equality
!(unify $x $y matched failed)
```

`unify(a, b, then, else)` is the kernel op (`spec/06-kernel-semantics.md
§6.7`); when matching succeeds it reduces to `then`. Here,
`$x ≈ $y` succeeds via M-VAR-VAR-DISTINCT (the bindings
say `$x ∼ $y`), so the result is `matched`.

### 7.7.2 Expected YAML

```yaml
# §04.3.1 M-VAR-VAR-DISTINCT
results:
  - atoms: ["matched"]
profile: Kernel
```

### 7.7.3 Verifying against HE

```bash
echo '!(unify $x $y matched failed)' > /tmp/test.metta
metta-repl /tmp/test.metta
# expected: [matched]
```

If HE produces `[matched]`, the test is correct. If HE
produces something else, either:

- The spec is wrong about M-VAR-VAR-DISTINCT (unlikely).
- HE is wrong (file as §E.9 entry; mark test as
  `expected_failure` for HE).
- Your hand-derivation is wrong (re-read §4.3.1).

### 7.7.4 Place in the corpus

Place at
`conformance/T03-matching/NNN-var-var-distinct.metta` and
`conformance/T03-matching/NNN-var-var-distinct.expected.yaml`,
where `NNN` is the next available number.

---

## 7.8 Worked example: authoring a T06 test for a stdlib op

Goal: a test for `cdr-atom` (`spec/12-stdlib-atoms.md §12.2`):

> `cdr-atom` returns the tail of an expression atom.

### 7.8.1 Source

```
; §12.2 cdr-atom — returns the tail of an expression
!(cdr-atom (a b c))
!(cdr-atom (a))
```

Two cases:

- `(cdr-atom (a b c))` → `(b c)`.
- `(cdr-atom (a))` → `()` (empty expression).

### 7.8.2 Expected YAML

```yaml
# §12.2 cdr-atom
results:
  - atoms: ["(b c)"]
  - atoms: ["()"]
profile: Core
```

Note `profile: Core` — `cdr-atom` is in §12, which is part
of Core. Tests in T06-stdlib default to Core profile, but
it is good practice to be explicit.

### 7.8.3 An error-case companion test

Add a paired test `NNN+1-cdr-atom-error.metta`:

```
; §12.2 cdr-atom — error on non-expression
!(cdr-atom Foo)
```

Expected:

```yaml
# §12.2 cdr-atom — error on non-expression
results:
  - atoms: ["(Error (cdr-atom Foo) BadType)"]
profile: Core
```

Per `spec/C-errors.md §C.2`, `BadType` is the error pattern
for type-mismatch; the shape is `(Error <atom> BadType)`.

### 7.8.4 Why pair positive and negative tests

Per the corpus's coverage philosophy
([`02-test-corpus-tour.md §2.1.1`](02-test-corpus-tour.md)):
each stdlib op should have at least one positive (correct
use) and one negative (error-emitting use) test. Both
together demonstrate that the runtime correctly handles the
op's *domain* and its *boundary*.

---

## 7.9 Authoring rules from §20.2.1

The spec's rules (paraphrased; see `spec/20-conformance.md
§20.2.1` for normative text):

1. **No underscore-prefixed names.** Test sources must not
   use `_helper` style names.
2. **No internal IDs.** Tests must not depend on specific
   variable IDs. The harness canonicalises; use ordinary
   names.
3. **No host-specific paths or environment.** Tests must
   not depend on `$HOME`, `/tmp`, env vars, etc., except
   for fileio tests where the path is explicitly part of
   the test (and feature-gated by `fileio`).
4. **Minimum size.** Smallest program exhibiting the
   behaviour.
5. **Spec-section reference.** Top-of-file comment naming
   the section.

---

## 7.10 Common authoring mistakes

### 7.10.1 Over-constraining order

The default is `order_significant: false`. Use `true`
**only** when order is genuinely observable (e.g., for
`print-alternatives!` output). Setting `true` when the
order is incidental will fail conformance against
implementations that produce equivalent multisets in
different orders.

### 7.10.2 Testing message text

Error atoms have **structure**, not text. The shape is
`(Error <atom> <Pattern>)` where `<Pattern>` is one of
Appendix C's symbols. Testing for a specific human-readable
message string is non-portable.

### 7.10.3 Counting wrong directives

Each `!` directive in the source adds one entry to
`results`. Each *non-`!`* top-level directive (an equation,
a type declaration, an `import!`) **also** adds one entry
(with `atoms: []`). A test with three equations and one
`!`-directive has four entries in `results`.

### 7.10.4 Using internal helpers

Lines like `(= (_my-impl $x) ...)` are not part of the
spec's surface; they may not work portably. Refactor to use
public names.

### 7.10.5 Adding tests in T08 without `concurrency:` block

T08's harness gating depends on the `concurrency:` block.
Tests without one will run on every sub-profile, likely
producing inconsistent results.

### 7.10.6 Adding tests with feature gates without `features:`

If your test uses `random!`, set
`features: ["random"]` so non-RNG runtimes skip rather
than fail.

---

## 7.11 Adding tests that exercise feature gates

Feature gates are declared in the YAML's `features:` field:

```yaml
features:
  - "fileio"
```

Tests with `features: [fileio]` will:

- **Run** on targets that pass `--features fileio`.
- **Skip** on targets that do not.

Multiple features can be required:

```yaml
features:
  - "fileio"
  - "json"
```

Tests requiring features absent from the target are skipped
as a *set*: missing any required feature causes the skip.

---

## 7.12 The `informative` tag

If your test is a documentation example — say, demonstrating
how a particular MeTTa construct *would* work in a future
spec version — but is not a conformance check, tag it:

```yaml
tags:
  - "informative"
```

The harness treats `informative` tests as `pass`
unconditionally. Use this sparingly; conformance tests
should generally check actual conformance.

---

## 7.13 What to read next

- **Submit your test.** Open a PR against
  `metta-specification`. Reviewers will check that
  `xref-check.sh` and `symbol-coverage.sh` still pass.
- **Author a T08 test specifically.** Go to
  [`08-concurrency-tests.md`](08-concurrency-tests.md).
- **Verify your test runs against HE.** Go to
  [`05-running-the-harness.md`](05-running-the-harness.md).
- **Understand the spec versioning impact.** Adding tests
  is a MINOR-bump-qualifying change. See
  [`../specification/11-versioning-and-extension.md`](../specification/11-versioning-and-extension.md).
