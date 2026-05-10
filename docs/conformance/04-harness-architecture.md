# 04 — Harness Architecture

The conformance harness at
`../../verification/conformance_harness/` is a Python package
that drives a target MeTTa implementation through the test
corpus and compares its observations against
`.expected.yaml`. This file walks the architecture file by
file: the four-layer pipeline, the responsibilities of each
layer, and the standalone `compare.py` that lives outside the
package.

---

## 4.1 Four-layer pipeline

```
   ┌────────────────────────────────────────────────────────────┐
   │                                                            │
   │  1. CLI       — verification/run-conformance.py            │
   │     • argparse                                             │
   │     • profile, sub-profile, features, manifest             │
   │                                                            │
   │  ↓                                                         │
   │                                                            │
   │  2. Orchestrator — conformance_harness/harness.py          │
   │     • discover_tests, load_expected_failures               │
   │     • run_test, run_profile                                │
   │     • compare_results                                      │
   │     • format_report_text, format_report_json               │
   │                                                            │
   │  ↓                                                         │
   │                                                            │
   │  3. Subprocess  — conformance_harness/runner.py            │
   │     • run_target  (subprocess.run with timeout)            │
   │     • parse_per_directive_stdout                           │
   │                                                            │
   │  ↓                                                         │
   │                                                            │
   │  4. Comparator  — conformance_harness/parser.py + alpha.py │
   │     • parse_atom (minimal MeTTa atom parser)               │
   │     • canonicalize, alpha_eq, multiset_eq                  │
   │                                                            │
   └────────────────────────────────────────────────────────────┘
```

Data flows top-to-bottom (from CLI args to comparator
output). The CLI returns an exit code based on the report;
the report is written to stdout (text) and optionally to a
JSON file.

---

## 4.2 Layer 1 — `verification/run-conformance.py`

The CLI. ~130 lines. Responsibilities:

- Parse command-line arguments via `argparse`.
- Resolve the conformance directory (default
  `<script-dir>/../conformance`).
- Construct the target command (`<target> [<target-args>]`).
- Load the manifest (if `--manifest` is provided).
- Parse the `--features` set.
- Call `run_profile` to do the work.
- Format the report (text always; JSON if `--json-report`).
- Return exit code (0 unless `--exit-on-fail` and there are
  failures).

The CLI itself is a thin wrapper. Most of the logic is in the
orchestrator.

---

## 4.3 Layer 2 — `conformance_harness/harness.py`

The orchestrator. ~285 lines. Defines the data classes:

- `TestCase` — one test (`.metta` + `.expected.yaml` pair).
- `TestResult` — outcome of running one test (`pass | fail
  | skip | expected_failure`).
- `ProfileReport` — aggregate counts + per-test results.

And the orchestration functions:

- `discover_tests(conf_dir, profile)` — globs
  `<TNN-topic>/<NNN>.metta` for the directories that the
  profile requires (per `PROFILE_DIRS` constant). Loads each
  paired YAML; constructs a `TestCase`.
- `load_expected_failures(manifest_path)` — reads a manifest
  YAML, returns the set of test IDs marked
  expected-failure.
- `compare_results(expected, actual_directives,
  actual_stderr)` — the comparison logic (see §4.7 below).
- `run_test(test, target_cmd, …)` — runs one test:
  feature-gating, DAS-mid-flight gating, subprocess, parse,
  compare, classify outcome.
- `run_profile(conf_dir, profile, target_cmd, …)` —
  iterates over discovered tests, calls `run_test`,
  aggregates into `ProfileReport`.
- `format_report_text` / `format_report_json` —
  serialisation.

The `PROFILE_DIRS` constant is the source of truth for which
directories run under which profile:

```python
PROFILE_DIRS = {
    "Kernel": ["T01-lexical", "T02-parsing",
               "T03-matching", "T04-kernel"],
    "Core":   PROFILE_DIRS["Kernel"] + ["T05-typing",
                                          "T06-stdlib"],
    "Full":   PROFILE_DIRS["Core"] + ["T07-integration",
                                        "T08-concurrency"],
}
```

---

## 4.4 Layer 3 — `conformance_harness/runner.py`

The subprocess driver. ~150 lines. Two functions:

### 4.4.1 `run_target(target_cmd, test_file, *, timeout_sec=30)`

Invokes the target as `<target_cmd> <test_file>`. Uses
`subprocess.run` with `capture_output=True`,
`text=True`, `timeout=30`. Returns a `RunResult`:

```python
@dataclass
class RunResult:
    stdout: str
    stderr: str
    exit_code: int
    timed_out: bool
```

Handles `TimeoutExpired` by returning a `RunResult` with
`timed_out=True` and partial output.

### 4.4.2 `parse_per_directive_stdout(stdout)`

Parses the target's stdout into per-directive result lists.
The format expected from a conforming target is:

```
[atom1, atom2, atom3]      # directive 1's results

[atom4, atom5]             # directive 2's results

[atom6]                    # directive 3's results
```

That is: each `!` directive's results are emitted as a
single line in HE's `Vec` debug format (`[…]`), with
**blank lines** separating directives. Add-atom directives
that do not return a result are emitted as a blank line.

The parser handles:

- Bracket-stripped atom lists.
- Comma separation respecting parenthesis nesting.
- Quoted strings (commas inside string literals are not
  separators).
- Backslash escapes within strings.

A helper `_split_top_level_commas` does the parenthesis-
respecting split.

The harness's CLI contract for the target is normatively
defined in `spec/20-conformance.md §20.3`. A target that does
not produce per-directive output in this format cannot be
tested — the parser in §4.4.2 fails to align directives.

---

## 4.5 Layer 4 — `conformance_harness/parser.py`

A minimal MeTTa atom parser. ~185 lines. Reads atoms from
**YAML strings** and **stdout text**, producing a tagged-tuple
representation.

### 4.5.1 Atom representation

```python
("sym", name)                  # symbol atom
("var", name, vid)             # variable atom (name, integer id)
("expr", (child, child, ...))  # expression atom
("gnd", display)               # grounded atom (Display rendering)
```

Tagged tuples are hashable, which lets the multiset
comparison use Python's `Counter`.

### 4.5.2 What it parses

- Bare words: `Foo`, `bar` → `("sym", "Foo")`,
  `("sym", "bar")`.
- Numbers: `42`, `3.14` → `("gnd", "42")`,
  `("gnd", "3.14")`. Detected by Python's
  `float(s)`-succeeds heuristic.
- Booleans: `True`, `False` → grounded.
- Variables: `$x`, `$x#42` →
  `("var", "x", 0)`, `("var", "x", 42)`.
- Strings: `"hello"` → `("gnd", '"hello"')` (preserves
  quotes).
- Expressions: `(foo bar)` → `("expr", (..., ...))`.

### 4.5.3 What it does NOT parse

- Full MeTTa syntax (no `!` directive, no `=` declaration).
- Comments inside atoms (only at start of file).
- Custom grounded atom syntax beyond standard scalars.

This is intentional: the comparator only needs to compare
already-rendered atoms from stdout / YAML. Full MeTTa parsing
is the target's job.

---

## 4.6 Layer 4 — `conformance_harness/alpha.py`

α-canonicalisation and multiset comparison. ~110 lines.

### 4.6.1 `canonicalize(atom)` — α-canonicalisation

Walks the atom in left-to-right traversal order, renaming
each variable's `(name, id)` to `("_", k)` where `k` is the
positional index of that variable's first occurrence.

Pedagogical pseudocode:

```
canonicalize(atom):
    rename_map = {}    # (name, id) → canonical_id
    return _canonicalize(atom, rename_map)

_canonicalize(atom, rename_map):
    if atom = ("sym", _) or ("gnd", _):
        return atom
    if atom = ("var", name, id):
        key = (name, id)
        if key not in rename_map:
            rename_map[key] = len(rename_map)
        return ("var", "_", rename_map[key])
    if atom = ("expr", children):
        return ("expr", tuple(
            _canonicalize(c, rename_map) for c in children
        ))
```

Two atoms are α-equivalent iff their canonical forms are
deep-equal:

```
alpha_eq(a, b)  ⇔  canonicalize(a) = canonicalize(b)
```

### 4.6.2 `multiset_eq(xs, ys, *, order_significant=False)`

Compares two atom lists as multisets:

```
multiset_eq(xs, ys):
    if order_significant:
        return all(alpha_eq(x, y) for x, y in zip(xs, ys))
                                                and len(xs) == len(ys)
    else:
        cx = Counter(canonicalize(x) for x in xs)
        cy = Counter(canonicalize(y) for y in ys)
        return cx == cy
```

The `Counter`-based implementation runs in O(n) time and
O(n) space — important for tests with multi-result
directives.

### 4.6.3 `error_multiset_eq(xs, ys)`

Always order-insensitive (per `spec/19-bisimilarity.md
§19.1.2`). Same as `multiset_eq` with `order_significant=False`.

---

## 4.7 The comparison logic

`compare_results(expected, actual_directives, actual_stderr)`
in `harness.py` is the function that decides pass / fail. The
algorithm:

```
compare_results(expected, actual_directives, actual_stderr):
    expected_results = expected["results"]

    # 1. Directive-count check.
    if len(actual_directives) ≠ len(expected_results):
        return False, "result-count mismatch: expected
                       N1 directives, got N2"

    # 2. Per-directive multiset match.
    for i, (exp_dir, act_dir) in enumerate(zip(expected, actual)):
        order_sig = exp_dir.get("order_significant", False)
        exp_atoms = parse_atoms(exp_dir["atoms"])
        act_atoms = parse_atoms(act_dir)
        if not multiset_eq(exp_atoms, act_atoms,
                           order_significant=order_sig):
            return False, "directive i atoms mismatch"

    # 3. (TODO) stdout/stderr/errors/termination.
    return True, ""
```

The current implementation focuses on result-set comparison;
stdout, stderr, errors, termination, and Float ULP-tolerance
are documented in
[`06-interpreting-results.md`](06-interpreting-results.md)
under "Future work" / "what the harness does today".

---

## 4.8 The standalone `compare.py`

`verification/compare.py` is **not** part of the package.
It is a standalone script that takes two YAML files (a
hand-crafted expected and a harness-captured actual) and
compares them outside the harness flow.

Use it when:

- You want to debug a single test's comparison outside the
  harness.
- You have two `.expected.yaml`-shaped files (e.g., one
  authored, one captured) and want to diff them.

It is not used in the standard harness flow (`run-profile`
goes directly through `compare_results`).

---

## 4.9 The CLI contract for the target binary

Per `spec/20-conformance.md §20.3`, the target must satisfy:

- **Invocation.** `<target-binary> <metta-file>`. The harness
  calls this with the test's absolute path.
- **Stdout.** Per-directive result lists, one block per
  `!` directive in source order, separated by blank lines.
  Each block is either:
  - A single line in `[atom1, atom2, ...]` format (HE's
    `Vec` debug rendering); or
  - A blank line for add-atom directives that produce no
    result.
- **Stderr.** Trace output (`println!`, `trace!`,
  `print-alternatives!`). Compared verbatim.
- **Exit code.** 0 for successful execution. Non-zero only
  for runner-level crashes; producing `Error` atoms in
  results does *not* exit non-zero.
- **Timeout.** The harness imposes 30 seconds. A target that
  hangs is reported as `timed_out`.

Targets that do not satisfy this contract cannot be tested
end-to-end. Most MeTTa runtimes built for the spec satisfy
it; if your runtime has a different CLI, write a shim
script.

---

## 4.10 What is NOT in the harness

A few notable omissions, intended for future work:

- **stdout / stderr comparison.** The current
  `compare_results` skips these (per the `# TODO` comment
  in `harness.py:148`). For the spec-3.0 minimum viable
  harness, only result-set comparison is performed.
- **Termination check.** `terminates: false` tests are not
  yet exercised; the timeout machinery is in place but the
  comparison does not inspect it.
- **Float ULP-tolerance.** The `precision_ulp` field is
  reserved but currently unused.

These omissions are documented in
`spec/20-conformance.md §20.5` and tracked for spec-3.1.
Vendors should not depend on the harness reporting failures
for stdout/stderr divergences yet.

---

## 4.11 Diagram — pipeline data flow

The same pipeline rendered as a flow diagram:

```
   .metta file                .expected.yaml
        │                            │
        ▼                            ▼
   ┌────────────────────────────────────────┐
   │  TestCase                              │
   │  • test_file: Path                     │
   │  • expected: dict                      │
   │  • profile, sub_profile, features, ... │
   └─────────────┬──────────────────────────┘
                 │
                 ▼
   ┌─────────────────────────┐
   │  run_target(target_cmd, │       ┌──────────────┐
   │              test_file) │ ────► │ subprocess   │
   └─────────────┬───────────┘       │ (timeout 30) │
                 │                   └──────┬───────┘
                 ▼                          │
   ┌────────────────────────────┐           │
   │  RunResult                 │ ◄─────────┘
   │  • stdout, stderr          │
   │  • exit_code, timed_out    │
   └─────────────┬──────────────┘
                 │
                 ▼
   ┌────────────────────────────────────────┐
   │  parse_per_directive_stdout(stdout)    │
   │  → List[List[str]]   (per-directive    │
   │                       atom text lists) │
   └─────────────┬──────────────────────────┘
                 │
                 ▼
   ┌────────────────────────────────────────┐
   │  parse_atoms                           │
   │  → List[Atom]   (tagged tuples)        │
   └─────────────┬──────────────────────────┘
                 │
                 ▼
   ┌────────────────────────────────────────┐
   │  multiset_eq(expected, actual)         │
   │    1. canonicalize each atom           │
   │    2. compare Counter(canonical)       │
   │  → bool                                │
   └─────────────┬──────────────────────────┘
                 │
                 ▼
   ┌────────────────────────────────────────┐
   │  TestResult                            │
   │  • status: pass | fail | skip |        │
   │            expected_failure            │
   │  • reason: str                         │
   └────────────────────────────────────────┘
```

Also in
[`diagrams/harness-pipeline.txt`](diagrams/harness-pipeline.txt)
and
[`diagrams/compare-flow.txt`](diagrams/compare-flow.txt).

---

## 4.12 What to read next

- **Run the harness.** Go to
  [`05-running-the-harness.md`](05-running-the-harness.md).
- **Interpret a failure report.** Go to
  [`06-interpreting-results.md`](06-interpreting-results.md).
- **Author a test that exercises the format.** Go to
  [`07-authoring-tests.md`](07-authoring-tests.md).
