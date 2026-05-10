# 05 — Running the Harness

This file walks every CLI flag of
`verification/run-conformance.py` with worked invocations.
After reading, you should be able to drive the harness
against any MeTTa implementation that satisfies the §20.3
CLI contract.

---

## 5.1 Prerequisites

- **Python 3.8+** (the harness uses `dataclasses`, `pathlib`,
  type hints).
- **PyYAML** (`pip install pyyaml`, or use the
  `verification/requirements.txt`).
- **A target binary** satisfying the §20.3 CLI contract.
  HE's `metta-repl` works out of the box.

The harness is at
`verification/run-conformance.py`. It depends on the
`conformance_harness` package alongside.

---

## 5.2 The simplest invocation

Run the Kernel suite against HE's `metta-repl` (assumed in
PATH):

```bash
cd /path/to/metta-specification
python3 verification/run-conformance.py \
    --target metta-repl \
    --profile Kernel
```

Output ends with:

```
============================================================
Conformance Test Report
  Profile:      Kernel
  Sub-profile:  ST
  Target:       metta-repl
============================================================
  Passed:              239
  Failed:                0
  Expected-failures:     0
  Skipped:               0
```

The exit code is 0. (Without `--exit-on-fail`, the harness
always exits 0; use `--exit-on-fail` if you want CI to fail
on failures.)

---

## 5.3 Every flag

```
python3 run-conformance.py \
    --target <BINARY-OR-COMMAND>      # required
    --profile {Kernel,Core,Full}      # default: Kernel
    --sub-profile {ST,MT-Shared,MT-Snapshot,MT-Partitioned}
                                      # default: inferred ST
    --conformance-dir <PATH>          # default: ../conformance
    --manifest <PATH>                 # optional profile.yaml
    --json-report <PATH>              # optional JSON output
    --exit-on-fail                    # exit 1 if any test fails
    --target-args "<extra args>"      # extra args to target
    --features "<comma list>"         # e.g. "random,json,fileio"
```

Field by field:

### 5.3.1 `--target` (required)

The binary or command to invoke. Can be:

- A binary in PATH: `metta-repl`.
- An absolute path: `/path/to/your-runtime`.
- A wrapper script: `/path/to/wrapper.sh`.

The harness adds the test file path as the last argument; if
your runtime needs more flags, use `--target-args`.

### 5.3.2 `--profile` (default Kernel)

One of `Kernel`, `Core`, `Full`. Determines which test
directories run (per `PROFILE_DIRS` in `harness.py`):

- `Kernel` → T01 + T02 + T03 + T04
- `Core`   → Kernel + T05 + T06
- `Full`   → Core + T07 + T08

### 5.3.3 `--sub-profile` (default inferred → ST)

One of `ST`, `MT-Shared`, `MT-Snapshot`, `MT-Partitioned`.
Used to filter T08 tests; tests labelled with a stronger
sub-profile than yours are skipped.

If omitted, ST is assumed (the safest default).

### 5.3.4 `--conformance-dir` (default `../conformance`)

The directory containing T01–T08. Default is the
`conformance/` directory next to `verification/`. Override if
you have moved the corpus or are using a custom subset.

### 5.3.5 `--manifest` (optional)

Path to a `profile.yaml` file with `expected_failures`,
`exemptions`, etc. The full schema is at
[`../specification/06-conformance-profiles.md §6.3`](../specification/06-conformance-profiles.md#63-the-profile-manifest-profileyaml).

### 5.3.6 `--json-report` (optional)

Path to write a JSON-formatted report. Useful for CI; the
JSON includes per-test results.

Schema (informal):

```json
{
  "profile": "Full",
  "sub_profile": "ST",
  "target": "metta-repl",
  "passed": 415,
  "failed": 12,
  "skipped": 8,
  "expected_failures": 4,
  "results": [
    {
      "test_id": "T01-lexical/001-empty-program",
      "status": "pass",
      "reason": "",
      "stdout_actual": "",
      "stderr_actual": ""
    },
    ...
  ]
}
```

### 5.3.7 `--exit-on-fail`

If set, the harness exits 1 when there are any failures.
Useful in CI.

Without this flag, the harness exits 0 regardless of
failures (the report still records them).

### 5.3.8 `--target-args` (optional)

Extra command-line arguments to pass to the target binary.
Space-separated; quoted as a single shell argument.

```bash
--target-args "--quiet --no-color"
```

The target is then invoked as:

```
<target> --quiet --no-color <test-file>
```

### 5.3.9 `--features` (optional)

Comma-separated feature gates the target provides:

```bash
--features "random,json,fileio"
```

Tests whose `.expected.yaml` has a `features:` field listing
features absent from this set are skipped (not failed). If
omitted, **all features are assumed available** (legacy
behaviour); pass an explicit list when running against a
runtime that does not provide every feature.

---

## 5.4 Worked invocations

### 5.4.1 HE 0.2.10 baseline

```bash
python3 verification/run-conformance.py \
    --target metta-repl \
    --profile Full \
    --sub-profile ST \
    --features "random,json,fileio"
```

Should pass every test (the corpus was authored against this
exact baseline).

### 5.4.2 An ST runtime, Kernel profile only

```bash
python3 verification/run-conformance.py \
    --target /path/to/your-runtime \
    --profile Kernel \
    --json-report /tmp/your-runtime-kernel.json
```

Note no `--features` (Kernel does not require any).

### 5.4.3 A Full / MT-Shared runtime with a manifest

```bash
python3 verification/run-conformance.py \
    --target /path/to/your-runtime \
    --profile Full \
    --sub-profile MT-Shared \
    --features "random,json,fileio,das" \
    --manifest /path/to/profile.yaml \
    --json-report /tmp/your-runtime-full.json \
    --exit-on-fail
```

This is the production-grade invocation: all profiles, MT,
all features, declared expected_failures, JSON report,
non-zero exit on real failures.

### 5.4.4 Running a single directory

The harness has no first-class single-directory flag, but
you can override `--conformance-dir`:

```bash
python3 verification/run-conformance.py \
    --target metta-repl \
    --profile Kernel \
    --conformance-dir /path/to/just-T03
```

(Where `/path/to/just-T03` is a directory containing only
the `T03-matching/` subdirectory.) Useful for iterating on a
specific area while developing.

### 5.4.5 Running a wrapper script

If your runtime is invoked as a Python module:

```bash
# wrapper.sh
#!/usr/bin/env bash
exec python3 -m my_metta_runtime "$@"

# invocation:
python3 verification/run-conformance.py \
    --target ./wrapper.sh \
    --profile Kernel
```

Make sure the wrapper exits with the runtime's exit code and
forwards stdout/stderr.

---

## 5.5 The 30-second timeout

Each individual test has a 30-second timeout (hardcoded in
`runner.py`'s `run_target(timeout_sec=30)`). A test that
exceeds the timeout is reported as a failure with reason
`timeout`.

If your runtime is slow at startup, this can cause false
positives. Workarounds:

- Pre-warm the runtime once before the harness invocation
  (the harness invokes the runtime fresh per test; this is
  intentional for isolation).
- Use a lightweight wrapper that keeps a daemon running and
  sends each test through a fast IPC. (Requires that the
  wrapper output match the §20.3 CLI contract.)

The hardcoded 30s is a balance between catching genuine
hangs and tolerating slow startup; it has not yet been
configurable (potential future flag).

---

## 5.6 Common operational mistakes

### 5.6.1 Forgetting `--features`

Without `--features`, all features are assumed available.
Tests for features your runtime does not provide will *fail*
rather than *skip*. Always pass `--features` for a non-Full
runtime.

### 5.6.2 Wrong sub-profile

Declaring `--sub-profile MT-Shared` when your runtime is ST
causes T08 tests to run that you cannot pass. Default to ST
unless the runtime is truly multi-threaded.

### 5.6.3 Stale manifest

A manifest with stale `expected_failures` produces
"unexpected pass" warnings (a test in the list passed; the
manifest is stale). Re-curate the manifest.

### 5.6.4 Target writes to stdout/stderr unexpectedly

If your runtime emits banner text, version strings, or
debug info to stdout, the harness's
`parse_per_directive_stdout` will mis-align directives.
Suppress banner output with `--quiet` or similar runtime
flag.

### 5.6.5 Exit codes other than 0

The harness only inspects exit code on subprocess crashes.
Conformance is judged by stdout content, not exit code. But
some hosts treat non-zero exits as crashes; using
`--target-args` to pass a "force-exit-zero" flag may be
needed.

---

## 5.7 Performance note

Running the full Full + MT-Shared suite (~445+ tests) takes
~5–10 minutes against `metta-repl`. Each test invokes the
target as a fresh subprocess; startup overhead dominates.

If you need faster iteration, run a single directory or a
single test:

```bash
# single directory
python3 verification/run-conformance.py \
    --target metta-repl \
    --profile Kernel \
    --conformance-dir /path/to/just-T03

# single test (use compare.py directly)
python3 verification/compare.py \
    /path/to/T03-matching/032-foo.expected.yaml \
    /path/to/captured-actual.yaml
```

The harness has no built-in single-test flag (potential
future feature).

---

## 5.8 Reporting format example

The text report (§5.4.1's invocation against HE):

```
============================================================
Conformance Test Report
  Profile:      Full
  Sub-profile:  ST
  Target:       metta-repl
============================================================
  Passed:              445
  Failed:                0
  Expected-failures:     0
  Skipped:              18
```

The 18 skipped are T08 tests whose `sub_profile` is stronger
than ST.

The text report (a runtime with 12 failures):

```
============================================================
Conformance Test Report
  Profile:      Full
  Sub-profile:  ST
  Target:       /path/to/your-runtime
============================================================
  Passed:              429
  Failed:               12
  Expected-failures:     4
  Skipped:              18

Failures:
  FAIL T03-matching/032-occurs-check
       directive 0 atoms mismatch: expected ['ok'], got ['fail']
  FAIL T04-kernel/049-superpose
       timeout
  FAIL T06-stdlib/074-format-args
       parse failure in directive 1: ...
  ...
```

Reading failures: see
[`06-interpreting-results.md`](06-interpreting-results.md).

---

## 5.9 What to read next

- **Interpret the failure list.** Go to
  [`06-interpreting-results.md`](06-interpreting-results.md).
- **Build a manifest with expected_failures.** Go to
  [`09-vendor-baseline-reports.md`](09-vendor-baseline-reports.md).
- **Run the orchestrator (verify-all.sh) instead of just
  conformance.** Go to
  [`11-orchestrator-and-mechanization-check.md`](11-orchestrator-and-mechanization-check.md).
