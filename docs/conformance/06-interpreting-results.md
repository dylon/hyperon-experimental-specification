# 06 — Interpreting Results

The harness reports four statuses per test: `pass`, `fail`,
`skip`, `expected_failure`. This file explains when each is
emitted, how to read failure reasons, and how to distinguish
flaky tests from genuine bugs.

---

## 6.1 The four statuses

```
   ┌─────────────────────────────────────────────────────────┐
   │                                                         │
   │    pass                                                 │
   │      ─ Observation matches expected.                    │
   │      ─ Counts toward "passed" total.                    │
   │      ─ No diagnostic emitted.                           │
   │                                                         │
   │    fail                                                 │
   │      ─ Observation differs from expected.               │
   │      ─ Counts toward "failed" total.                    │
   │      ─ Diagnostic includes reason.                      │
   │                                                         │
   │    skip                                                 │
   │      ─ Test not attempted (profile / sub-profile /      │
   │        feature gate filter).                            │
   │      ─ Counts toward "skipped" total.                   │
   │      ─ Skip reason recorded.                            │
   │                                                         │
   │    expected_failure                                     │
   │      ─ Test failed AND test_id is in the manifest's     │
   │        expected_failures list.                          │
   │      ─ Counts toward "expected_failures" total.         │
   │      ─ Treated as benign; no exit-on-fail trigger.      │
   │                                                         │
   └─────────────────────────────────────────────────────────┘
```

The harness's `run_test` function decides classification:

```
run_test(test, target_cmd, expected_failures, target_features):
    test_id = "TNN-topic/NNN-name"

    # 1. Feature-gate skip
    if test.features and target_features:
        missing = test.features - target_features
        if missing: return TestResult(skip, reason)

    # 2. DAS-mid-flight skip
    if test.das_replica_state == "mid-flight" and "das" not in target_features:
        return TestResult(skip, reason)

    # 3. Run target
    run_res = run_target(target_cmd, test.test_file, timeout_sec=30)
    if run_res.timed_out:
        return TestResult(fail or expected_failure, reason="timeout")

    # 4. Compare
    directives = parse_per_directive_stdout(run_res.stdout)
    passed, reason = compare_results(test.expected, directives, run_res.stderr)

    if passed:
        return TestResult(pass)
    else:
        if test_id in expected_failures:
            return TestResult(expected_failure, reason)
        else:
            return TestResult(fail, reason)
```

---

## 6.2 Reading a failure report

A `fail` outcome includes a `reason` string. The harness
emits these reasons (from `harness.py:compare_results`):

### 6.2.1 `result-count mismatch: expected N1 directives, got N2`

The expected and actual disagree on the number of `!`
directives observed. Common causes:

- The runtime did not separate directives with blank lines
  (the §20.3 contract requires it). Inspect
  `stdout_actual` in the JSON report to see the raw output.
- The runtime added extra banner / debug output, mis-aligning
  directives.
- The test's `.expected.yaml` is stale (a directive was
  added or removed in the source but not the YAML).

### 6.2.2 `directive i atoms mismatch: expected [...], got [...]`

The actual atoms for directive `i` (zero-indexed) do not
multiset-match the expected atoms. Most common cause:

- A genuine semantic divergence — the runtime computes a
  different result.
- An α-equivalence misunderstanding (variable IDs differ but
  the harness's α-canonicalisation should handle this; if it
  does not, suspect an atom-encoding issue).
- A parser issue — the runtime's stdout format does not
  match `parse_per_directive_stdout`'s expectations.

The fix order: first inspect raw stdout in the JSON report;
verify it parses correctly; verify the comparison runs
correctly (use `compare.py` standalone for isolated
debugging).

### 6.2.3 `parse failure in directive i: <error>`

The harness's atom parser failed to read either the expected
atoms (YAML side) or the actual atoms (stdout side). Common
causes:

- Malformed atom in `.expected.yaml`.
- Runtime emits non-atom output (banner, debug info).
- Custom grounded atom whose `Display` rendering uses
  characters the parser does not handle.

The parser at
`verification/conformance_harness/parser.py` is minimal; it
handles standard atoms but not arbitrary grounded-atom text.
Custom grounded atoms whose text rendering is unusual may
need parser enhancement (file an issue) or a test
restructuring.

### 6.2.4 `timeout`

The subprocess exceeded 30 seconds. Causes:

- Genuine non-termination (program hangs).
- Pathological complexity (large search space).
- Runtime bug causing infinite loop on a particular input.

If you expect non-termination for a `terminates: false`
test, the harness will still report `timeout` as a failure
(the termination-flag handling is currently a TODO; see
[`04-harness-architecture.md §4.10`](04-harness-architecture.md#410-what-is-not-in-the-harness)).

---

## 6.3 The "unexpected pass" diagnostic

If a test in `expected_failures` actually passes, the
harness reports it as `pass` (not `expected_failure`). The
manifest is then **stale**: either the runtime has been
fixed, or the entry was wrong to begin with.

Currently the harness does not emit a specific "unexpected
pass" diagnostic — it just shifts the count. To detect
staleness, compare the JSON report's per-test entries
against the manifest after each run; any test in the
manifest that reports `pass` should be removed from the
manifest.

(A future harness version may emit a dedicated diagnostic.)

---

## 6.4 Distinguishing flake from real failure

A **flake** is a test that fails non-deterministically. It
should never happen for spec-conforming runtimes; the
conformance corpus is intentionally deterministic. But in
practice, three sources of flakiness exist:

### 6.4.1 RNG-dependent tests

Tests using `random!` (gated on `random` feature). These
are tagged `"uses-rng"` and have either:

- Deterministic seed via `random-seed!` at the top of the
  source, OR
- An expected-output that captures *every* possible RNG
  outcome and uses `expected_outcome: any-of` (T08 only).

If you see a flake in a non-RNG test, that is almost
certainly a runtime bug, not a flake.

### 6.4.2 Float precision

Float arithmetic across hosts (different libm
implementations, different rounding modes) can produce
slightly different results. The `precision_ulp:` field
(currently unused in the harness; see §4.10) is reserved for
this. For now, flaky Float tests should be tagged
`"uses-fp"` and inspected.

### 6.4.3 Concurrency tests

T08 tests with `expected_outcome: any-of` accept multiple
admissible outcomes. If your runtime sometimes produces
outcome A and sometimes outcome B (both in the `any-of`
list), this is not a flake — it is by design. If your
runtime produces an outcome NOT in the `any-of` list, that
*is* a flake (or a bug).

---

## 6.5 The JSON report structure

Use `--json-report /path/to/report.json` to get
machine-readable output:

```json
{
  "profile": "Full",
  "sub_profile": "ST",
  "target": "metta-repl",
  "passed": 445,
  "failed": 0,
  "skipped": 18,
  "expected_failures": 0,
  "results": [
    {
      "test_id": "T01-lexical/001-empty-program",
      "status": "pass",
      "reason": "",
      "stdout_actual": "",
      "stderr_actual": ""
    },
    {
      "test_id": "T03-matching/032-occurs-check",
      "status": "fail",
      "reason": "directive 0 atoms mismatch: expected [...], got [...]",
      "stdout_actual": "...",
      "stderr_actual": "..."
    },
    ...
  ]
}
```

The `stdout_actual` and `stderr_actual` fields preserve the
target's raw output, which is invaluable for triage. A
typical workflow:

```bash
python3 verification/run-conformance.py \
    --target /path/to/runtime \
    --profile Full \
    --json-report /tmp/report.json

# inspect a specific failure
jq '.results[] | select(.test_id == "T03-matching/032-occurs-check")' /tmp/report.json
```

---

## 6.6 A worked triage

You ran the harness and got 12 failures. Here is the
recommended triage order:

1. **Group by failure reason.** If most failures are
   `parse failure in directive`, the problem is likely an
   output-format mismatch (your runtime is emitting
   something other than `[atoms]` per directive). Fix that
   first; many failures will resolve.
2. **Group by test directory.** If all 12 failures are in
   T05-typing, the type system has divergence; investigate
   §08 implementation.
3. **Pick the simplest failing test.** Inspect raw
   `stdout_actual` and walk the directives by hand. If the
   target is producing the correct atoms but the harness
   does not see them, you have a parsing issue.
4. **Compare to HE.** Run the same test against
   `metta-repl` and compare stdout to your runtime's stdout.
   This isolates "my runtime is wrong" vs. "HE is wrong"
   vs. "the test is wrong".
5. **For each remaining failure:**
   - If it is a runtime bug — fix and rerun.
   - If it is HE divergence the spec sides with HE on —
     fix the runtime to match HE.
   - If it is HE divergence the spec sides with the spec —
     declare `expected_failure` in the manifest with reason
     pointing at §E.9.
   - If it is a test bug — file an issue against
     `metta-specification`.

The spec / HE divergence question is covered in
[`../specification/10-conformance-checker-workflow.md §10.7`](../specification/10-conformance-checker-workflow.md#107-handling-he-divergences).

---

## 6.7 What to read next

- **Build the manifest with the expected_failures from
  triage.** Go to
  [`09-vendor-baseline-reports.md`](09-vendor-baseline-reports.md).
- **Author additional tests for your specific runtime.** Go
  to [`07-authoring-tests.md`](07-authoring-tests.md).
- **Run the cross-reference tooling alongside.** Go to
  [`10-cross-reference-tooling.md`](10-cross-reference-tooling.md).
